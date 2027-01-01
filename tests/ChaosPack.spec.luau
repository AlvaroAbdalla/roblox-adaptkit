local fakes = require("./fakes")
local ChaosPack = require("../src/ChaosPack")
local env = require("../src/internal/env")

return function(test, expect)
	-- Adds an event that lasts ten seconds.
	local function addEvent(name, run, extra, folder)
		local event = { title = name, hint = "Have fun", seconds = 10, run = run or function() end }
		for key, value in extra or {} do
			event[key] = value
		end
		local container = folder or fakes.events
		container:Add(fakes.object({
			ClassName = "ModuleScript",
			Name = name,
			Load = function()
				return event
			end,
		}))
	end

	-- Runs an event from start to end and returns what `run` returned.
	local function play(run, options, during)
		addEvent("Test", run)
		local chaos = ChaosPack.new(options)
		local state = fakes.run(function()
			return chaos:run("Test")
		end)
		if during then
			during(chaos)
		end
		fakes.advance(11)
		expect.equal(state.done, true)
		return table.unpack(state.results, 1, state.results.n)
	end

	test("run waits until the event is over", function()
		addEvent("Test")
		local chaos = ChaosPack.new()
		local state = fakes.run(function()
			return chaos:run("Test")
		end)
		fakes.advance(9)
		expect.equal(state.done, false)
		expect.list({ chaos:run("Test") }, { false, "another event is running" })
		fakes.advance(2)
		expect.equal(state.done, true)
		expect.equal(state.results[1], true)
	end)

	test("the next event can run even if the caller was cancelled", function()
		addEvent("Test")
		local chaos = ChaosPack.new()
		local caller = coroutine.create(function()
			chaos:run("Test")
		end)
		coroutine.resume(caller)
		coroutine.close(caller)
		fakes.advance(11)
		local state = fakes.run(function()
			return chaos:run("Test")
		end)
		fakes.advance(11)
		expect.equal(state.results[1], true)
	end)

	test("set is undone, back to the very first value", function(services)
		services.Workspace.Gravity = 196
		play(
			function(round)
				round:set(services.Workspace, "Gravity", 50)
				round:set(services.Workspace, "Gravity", 20)
			end,
			nil,
			function()
				expect.equal(services.Workspace.Gravity, 20)
			end
		)
		expect.equal(services.Workspace.Gravity, 196)
	end)

	test("set leaves a value alone that the game changed since", function(services)
		services.Workspace.Gravity = 196
		play(
			function(round)
				round:set(services.Workspace, "Gravity", 50)
			end,
			nil,
			function()
				services.Workspace.Gravity = 100
			end
		)
		expect.equal(services.Workspace.Gravity, 100)
	end)

	test("an event that fails is undone and reported", function(services)
		services.Workspace.Gravity = 196
		local ok, reason = play(
			function(round)
				round:set(services.Workspace, "Gravity", 50)
				error("oops")
			end,
			nil,
			function()
				-- At once, not when its time would have been up.
				expect.equal(services.Workspace.Gravity, 196)
			end
		)
		expect.equal(ok, false)
		expect.equal(string.find(reason, "oops", 1, true) ~= nil, true)
		expect.equal(services.Workspace.Gravity, 196)
		expect.equal(#fakes.warnings, 1)
	end)

	test("tell reaches one player, or everyone", function(services)
		fakes.spawnCharacter(fakes.player)
		local heard = {}
		local told
		play(function(round)
			told = services.ReplicatedStorage
				:FindFirstChild("AdaptKitRoutes")
				:FindFirstChild("ChaosPack")
				:FindFirstChild("told")
			told.OnClientEvent:Connect(function(text)
				table.insert(heard, text)
			end)
			round:tell("Blue!")
			round:tell("You have the bomb!", round:living()[1])
			round:finish()
			round:tell("Too late")
		end)
		expect.list(heard, { "Blue!", "You have the bomb!" })
		-- Only the second one was for a single player.
		expect.list(told.Sent, { fakes.player })
	end)

	test("run says how many players an event needs", function()
		addEvent("Tag", nil, { players = 3 })
		expect.list({ ChaosPack.new():run("Tag") }, { false, "it needs 3 players" })
	end)

	test("the last thing done is undone first", function()
		local log = {}
		play(function(round)
			for index = 1, 3 do
				round:onEnd(function()
					table.insert(log, index)
				end)
			end
		end)
		expect.list(log, { 3, 2, 1 })
	end)

	test("one thing that cannot be undone does not stop the rest", function(services)
		services.Workspace.Gravity = 196
		play(function(round)
			round:set(services.Workspace, "Gravity", 50)
			round:onEnd(function()
				error("stuck")
			end)
		end)
		expect.equal(services.Workspace.Gravity, 196)
		expect.equal(#fakes.warnings, 1)
	end)

	test("every, after and waiting threads stop with the event", function()
		local ticks, late, looped = 0, 0, 0
		play(function(round)
			round:every(1, function()
				ticks += 1
			end)
			round:after(5, function()
				late += 1
			end)
			round:after(10.5, function()
				late += 100
			end)
			while true do
				looped += 1
				env.wait(1)
			end
		end)
		local ticksAtEnd, loopsAtEnd = ticks, looped
		fakes.advance(20)
		expect.equal(ticks, ticksAtEnd)
		expect.equal(looped, loopsAtEnd)
		expect.equal(ticks >= 10 and ticks <= 11, true)
		expect.equal(late, 1)
	end)

	test("things that were added are destroyed, also when added too late", function()
		local held, worn, late
		local elsewhere = fakes.object({ Name = "Elsewhere" })
		play(function(round)
			held = round:add(fakes.object({ Name = "Held" }))
			worn = round:add(fakes.object({ Name = "Worn" }), elsewhere)
			expect.equal(held.Parent, round.folder)
			expect.equal(worn.Parent, elsewhere)
			env.delay(10.5, function()
				late = round:add(fakes.object({ Name = "Late" }))
			end)
			round:onEnd(function()
				held = round.folder
			end)
		end)
		expect.equal(held.Destroyed, true)
		expect.equal(worn.Destroyed, true)
		expect.equal(late.Destroyed, true)
	end)

	test("everyone finds players now, later and after a respawn", function(services)
		local met = {}
		fakes.spawnCharacter(fakes.player)
		local ben = fakes.addPlayer(services.Players, "Ben")
		ben.Playing = false
		play(
			function(round)
				round:everyone(function(body)
					table.insert(met, body.player.Name)
					round:resize(body, 2)
				end)
			end,
			nil,
			function()
				expect.list(met, { "Ana" })
				fakes.spawnCharacter(ben)
				fakes.advance(1)
				expect.list(met, { "Ana" })
				-- Ben's ad has ended.
				ben.Playing = true
				fakes.advance(1)
				expect.list(met, { "Ana", "Ben" })
				fakes.spawnCharacter(fakes.player)
				expect.list(met, { "Ana", "Ben", "Ana" })
				local cleo = fakes.addPlayer(services.Players, "Cleo")
				services.Players.PlayerAdded:Fire(cleo)
				fakes.spawnCharacter(cleo)
				expect.list(met, { "Ana", "Ben", "Ana", "Cleo" })
				expect.equal(ben.Character.Scale, 2)
			end
		)
		expect.equal(ben.Character.Scale, 1)
		fakes.spawnCharacter(ben)
		expect.equal(#met, 4)
		expect.equal(fakes.player.CharacterAdded:Count(), 0)
	end)

	test("touched calls once per pause for each living player", function()
		local character = fakes.spawnCharacter(fakes.player)
		local part = fakes.object({ Touched = fakes.signal() })
		local hits = 0
		play(
			function(round)
				round:touched(part, 2, function(body)
					hits += 1
					round:points(body, 5)
				end)
			end,
			nil,
			function()
				local foot = character:Add(fakes.object({ Name = "Foot" }))
				part.Touched:Fire(foot)
				part.Touched:Fire(foot)
				part.Touched:Fire(fakes.object({ Name = "Rock" }))
				expect.equal(hits, 1)
				fakes.advance(2)
				part.Touched:Fire(foot)
				expect.equal(hits, 2)
				character:FindFirstChild("Humanoid").Health = 0
				fakes.advance(2)
				part.Touched:Fire(foot)
				expect.equal(hits, 2)
			end
		)
		expect.equal(part.Touched:Count(), 0)
	end)

	test("touched ignores a touch from too far away", function()
		local character = fakes.spawnCharacter(fakes.player)
		local part = fakes.object({ Touched = fakes.signal() })
		local hits = 0
		play(
			function(round)
				round:touched(part, 0, function()
					hits += 1
				end)
			end,
			nil,
			function()
				fakes.near = false
				part.Touched:Fire(character:FindFirstChild("HumanoidRootPart"))
				expect.equal(hits, 0)
			end
		)
	end)

	test("tools are put away before a character changes size", function()
		local humanoid = fakes.spawnCharacter(fakes.player):FindFirstChild("Humanoid")
		play(function(round)
			round:resize(round:living()[1], 2)
		end)
		-- Once at the normal size and once at the double size.
		expect.list(humanoid.Unequipped, { 1, 2 })
	end)

	test("spot works before anyone is alive", function()
		local spots = {}
		play(function(round)
			table.insert(spots, round:spot())
		end)
		expect.list(spots, { "spawn" })
	end)

	test("the next event can run right after one that is slow to undo", function()
		addEvent("Slow", function(round)
			round:onEnd(function()
				env.wait(1)
			end)
		end)
		addEvent("Next")
		local chaos = ChaosPack.new()
		local state = fakes.run(function()
			chaos:run("Slow")
			return chaos:run("Next")
		end)
		fakes.advance(40)
		expect.list(state.results, { true })
	end)

	test("that also works if the slow one ends itself at once", function()
		addEvent("Slow", function(round)
			round:onEnd(function()
				env.wait(1)
			end)
			round:finish()
		end)
		addEvent("Next")
		local chaos = ChaosPack.new()
		local state = fakes.run(function()
			chaos:run("Slow")
			return chaos:run("Next")
		end)
		fakes.advance(40)
		expect.list(state.results, { true })
	end)

	test("a loop that ends its own round stops with it", function()
		fakes.spawnCharacter(fakes.player)
		local ticks = 0
		play(function(round)
			while true do
				ticks += 1
				if ticks == 3 then
					round:finish()
				end
				env.wait(1)
			end
		end)
		fakes.advance(50)
		expect.equal(ticks, 3)
	end)

	test("a loop that ends its round at once stops too", function()
		local ticks = 0
		play(function(round)
			while true do
				ticks += 1
				round:finish()
				env.wait(1)
			end
		end)
		fakes.advance(50)
		expect.equal(ticks, 1)
	end)

	test("someone who joins during an event can see what is going on", function()
		addEvent("Test")
		local chaos = ChaosPack.new()
		fakes.run(function()
			chaos:run("Test")
		end)
		fakes.advance(4)
		expect.list({ chaos:now() }, { "Test", "Have fun", 6 })
		fakes.advance(7)
		expect.list({ chaos:now() }, {})
	end)

	test("points and damage reach the game", function()
		local humanoid = fakes.spawnCharacter(fakes.player):FindFirstChild("Humanoid")
		local scored = {}
		play(function(round)
			local body = round:living()[1]
			round:hurt(body, 20)
			round:points(body, 3)
		end, {
			damage = 0.5,
			onPoints = function(player, amount)
				table.insert(scored, { player.Name, amount })
			end,
		})
		expect.equal(humanoid.Health, 90)
		expect.list(scored[1], { "Ana", 3 })
	end)

	test("start runs events one after another and stop ends them", function()
		local log = {}
		for _, name in { "A", "B" } do
			addEvent(name, function()
				table.insert(log, name)
			end)
		end
		local chaos = ChaosPack.new({ every = 5 })
		chaos:start()
		chaos:start()
		expect.list(log, {})
		fakes.advance(5)
		expect.list(log, { "A" })
		fakes.advance(16)
		expect.list(log, { "A", "B" })
		chaos:stop()
		local state = fakes.run(function()
			env.wait(0.1)
			return chaos:run("A")
		end)
		fakes.advance(60)
		expect.list(log, { "A", "B", "A" })
		expect.equal(state.results[1], true)
	end)

	test("start repeats an event if it is the only one", function()
		local count = 0
		addEvent("Only", function()
			count += 1
		end)
		ChaosPack.new({ every = 5 }):start()
		fakes.advance(40)
		expect.equal(count, 3)
	end)

	test("start waits while nobody is playing, and for enough players", function(services)
		local log = {}
		addEvent("Duel", function()
			table.insert(log, "Duel")
		end, { players = 2 })
		addEvent("Solo", function()
			table.insert(log, "Solo")
		end)
		fakes.player.Playing = false
		local chaos = ChaosPack.new({ every = 5 })
		chaos:start()
		fakes.advance(20)
		expect.list(log, {})
		fakes.player.Playing = true
		fakes.advance(5)
		expect.list(log, { "Solo" })
		fakes.addPlayer(services.Players, "Ben")
		fakes.advance(16)
		expect.list(log, { "Solo", "Duel" })
	end)

	test("the event with the most votes runs", function(services)
		local log = {}
		for _, name in { "A", "B", "C", "D" } do
			addEvent(name, function()
				table.insert(log, name)
			end)
		end
		local ana, ben = fakes.player, fakes.addPlayer(services.Players, "Ben")
		local chaos = ChaosPack.new({ every = 5, vote = 10 })
		local choose = services.ReplicatedStorage
			:FindFirstChild("AdaptKitRoutes")
			:FindFirstChild("ChaosPack")
			:FindFirstChild("choose")
		local function vote(player, choice)
			fakes.player = player
			choose:FireServer(choice)
			fakes.advance(1)
		end
		vote(ana, 1)
		chaos:start()
		fakes.advance(5)
		vote(ana, 1)
		vote(ben, 2)
		vote(ana, 3)
		vote(ben, 3)
		vote(ben, 99)
		vote(ben, 0 / 0)
		expect.list(log, {})
		fakes.advance(5)
		expect.list(log, { "C" })
	end)

	test("a vote can be changed quickly, and survives a stop and a start", function(services)
		local log = {}
		for _, name in { "A", "B", "C", "D" } do
			addEvent(name, function()
				table.insert(log, name)
			end)
		end
		local chaos = ChaosPack.new({ every = 5, vote = 10 })
		local choose = services.ReplicatedStorage
			:FindFirstChild("AdaptKitRoutes")
			:FindFirstChild("ChaosPack")
			:FindFirstChild("choose")
		chaos:start()
		fakes.advance(6)
		-- The first vote would have run from 5 to 15, and this one from 11 to 21.
		chaos:stop()
		chaos:start()
		fakes.advance(10)
		choose:FireServer(1)
		choose:FireServer(3)
		fakes.advance(6)
		expect.list(log, { "C" })
	end)

	test("an event that was run by hand goes first, and no vote is lost", function(services)
		local log = {}
		for _, name in { "A", "B", "C", "D" } do
			addEvent(name, function()
				table.insert(log, name)
			end)
		end
		local chaos = ChaosPack.new({ every = 5, vote = 10 })
		local votes = 0
		services.ReplicatedStorage
			:FindFirstChild("AdaptKitRoutes")
			:FindFirstChild("ChaosPack")
			:FindFirstChild("voting").OnClientEvent
			:Connect(function()
				votes += 1
			end)
		local function runByHand(name)
			fakes.run(function()
				chaos:run(name)
			end)
		end
		chaos:start()
		fakes.advance(4)
		runByHand("D")
		fakes.advance(9)
		expect.equal(votes, 0)
		fakes.advance(3)
		expect.equal(votes, 1)
		-- Halfway through the vote.
		runByHand("B")
		fakes.advance(20)
		expect.list(log, { "D", "B", "A" })
	end)

	test("options choose which events there are", function()
		for _, name in { "A", "B", "C" } do
			addEvent(name)
		end
		local own = fakes.object({ ClassName = "Folder", Name = "Own" })
		addEvent("Mine", nil, { title = "My own" }, own)
		local chaos = ChaosPack.new({ without = { "B" }, extra = own })
		expect.list(chaos:names(), { "A", "C", "Mine" })
		expect.list({ chaos:describe("Mine") }, { "My own", "Have fun" })
		expect.throws(function()
			chaos:run("B")
		end, 'no event called "B". There is: A, C, Mine')
	end)

	test("only leaves out everything else, and explains a wrong name", function()
		addEvent("A")
		addEvent("B")
		expect.throws(function()
			ChaosPack.new({ only = { "Bee" } })
		end, 'no event called "Bee"')
		expect.list(ChaosPack.new({ only = { "B" } }):names(), { "B" })
	end)

	test("an event that cannot work is explained", function()
		for _, case in
			{
				{ { title = "" }, "needs a title" },
				{ { title = string.rep("x", 25) }, "has a title over 24" },
				{ { hint = 5 }, "needs a hint" },
				{ { seconds = 0 }, "needs seconds from 5 to 60" },
				{ { run = "no" }, "needs a run function" },
				{ { players = 0 }, "has players" },
			}
		do
			fakes.reset()
			addEvent("Broken", nil, case[1])
			expect.throws(function()
				ChaosPack.new()
			end, `The event Broken {case[2]}`)
		end
	end)

	test("each side explains that it is the wrong one", function()
		expect.throws(function()
			ChaosPack.show()
		end, "only works on the client")
		fakes.side = "client"
		expect.throws(function()
			ChaosPack.new()
		end, "only works on the server")
	end)
end
