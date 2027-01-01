local fakes = require("./fakes")
local Routes = require("../src/Routes")

return function(test, expect)
	-- The fake remotes join both sides, so one test can play server and client.
	local function on(side, callback)
		local before = fakes.side
		fakes.side = side
		callback()
		fakes.side = before
	end

	local function make(definitions)
		local server = Routes.new("Shop", definitions)
		local client
		on("client", function()
			client = Routes.new("Shop", definitions)
		end)
		return server, client
	end

	test("messages reach the handler with the player first", function()
		local server, client = make({ buy = { from = "client", args = { "string", "number?" } } })
		local seen = {}
		server.buy:handle(function(player, item, count)
			table.insert(seen, { player.Name, item, count })
		end)
		on("client", function()
			client.buy:send("Sword", 2)
			client.buy:send("Hat")
		end)
		expect.list(seen[1], { "Ana", "Sword", 2 })
		expect.list(seen[2], { "Ana", "Hat" })
	end)

	test("the sender hears about its own mistakes", function()
		local _, client = make({ buy = { from = "client", args = { "string", "number" } } })
		on("client", function()
			expect.throws(function()
				client.buy:send("Sword", "2")
			end, "Shop.buy: argument 2 should be number, got string")
			expect.throws(function()
				client.buy:send("Sword")
			end, "argument 2 should be number, but it is missing")
			expect.throws(function()
				client.buy:send("Sword", 1, true)
			end, "expected at most 2 arguments, got 3")
		end)
	end)

	test("the server drops bad messages that skip the client check", function(services)
		local server =
			make({ buy = { from = "client", args = { "string", Routes.between(1, 10) } } })
		local count = 0
		server.buy:handle(function()
			count += 1
		end)
		local remote = services.ReplicatedStorage
			:FindFirstChild("AdaptKitRoutes")
			:FindFirstChild("Shop")
			:FindFirstChild("buy")
		for _, bad in { 0, 11, 0 / 0, math.huge, -math.huge, "1", {}, false } do
			remote:FireServer("Sword", bad)
		end
		remote:FireServer()
		remote:FireServer("Sword", 1, "extra")
		expect.equal(count, 0)
		expect.equal(#fakes.warnings, 10)
		remote:FireServer("Sword", 10)
		expect.equal(count, 1)
	end)

	test("plain number arguments refuse values that are not numbers", function(services)
		local server = make({ aim = { from = "client", args = { "number" } } })
		local count = 0
		server.aim:handle(function()
			count += 1
		end)
		local remote = services.ReplicatedStorage
			:FindFirstChild("AdaptKitRoutes")
			:FindFirstChild("Shop")
			:FindFirstChild("aim")
		remote:FireServer(0 / 0)
		remote:FireServer(math.huge)
		remote:FireServer(-math.huge)
		expect.equal(count, 0)
	end)

	test("vectors with an infinite part are refused too", function(services)
		local server = make({ aim = { from = "client", args = { "any" } } })
		local count = 0
		server.aim:handle(function()
			count += 1
		end)
		local remote = services.ReplicatedStorage
			:FindFirstChild("AdaptKitRoutes")
			:FindFirstChild("Shop")
			:FindFirstChild("aim")
		remote:FireServer(vector.create(0 / 0, 0, 0))
		remote:FireServer(vector.create(0, math.huge, 0))
		remote:FireServer({ Position = vector.create(0, 0, -math.huge), ClassName = "CFrame" })
		-- Like a CFrame with a broken rotation, this is not even equal to itself.
		remote:FireServer(setmetatable({}, {
			__eq = function()
				return false
			end,
		}))
		expect.equal(count, 0)
		remote:FireServer(vector.create(1, 2, 3))
		expect.equal(count, 1)
	end)

	test("a check that errors refuses the message", function()
		local server, client = make({
			buy = {
				from = "client",
				args = {
					function(value)
						return value.price > 1
					end,
				},
			},
		})
		server.buy:handle(print)
		on("client", function()
			expect.throws(function()
				client.buy:send(5)
			end, "refused by its check")
		end)
	end)

	test("ready-made checks accept and refuse the right values", function()
		expect.equal(Routes.text(3)("abc"), true)
		expect.equal(Routes.text(3)("abcd"), false)
		expect.equal(Routes.text(3)(1), false)
		expect.equal(Routes.oneOf({ "red", "blue" })("blue"), true)
		expect.equal(Routes.oneOf({ "red", "blue" })("green"), false)
	end)

	test("every limits each player separately and forgets those who leave", function(services)
		local server = make({ jump = { from = "client", every = 1 } })
		local seen = {}
		server.jump:handle(function(player)
			table.insert(seen, player.Name)
		end)
		local remote = services.ReplicatedStorage
			:FindFirstChild("AdaptKitRoutes")
			:FindFirstChild("Shop")
			:FindFirstChild("jump")
		local ana = fakes.player
		local ben = fakes.object({ ClassName = "Player", Name = "Ben" })
		local function fire(player)
			fakes.player = player
			remote:FireServer()
		end
		fire(ana)
		fire(ana)
		fire(ben)
		fakes.advance(1)
		fire(ana)
		expect.list(seen, { "Ana", "Ben", "Ana" })
		services.Players.PlayerRemoving:Fire(ana)
		fire(ana)
		expect.equal(#seen, 4)
	end)

	test("ask returns the answer like pcall", function()
		local server, client = make({
			price = { from = "client", args = { "string" }, answers = true, every = 1 },
		})
		server.price:handle(function(_, item)
			if item == "Broken" then
				error("database password is 1234")
			end
			return 50, nil, item
		end)
		on("client", function()
			local results = table.pack(client.price:ask("Hat"))
			expect.list(results, { true, 50, nil, "Hat" }, 4)
			expect.list({ client.price:ask("Hat") }, { false, "too many requests" })
			fakes.advance(1)
			expect.list({ client.price:ask("Broken") }, { false, "server error" })
		end)
		expect.equal(#fakes.warnings, 1)
	end)

	test("ask returns false if the remote never appears", function()
		on("client", function()
			local client = Routes.new("Nowhere", { price = { from = "client", answers = true } })
			local ok, reason = client.price:ask()
			expect.equal(ok, false)
			expect.equal(
				reason,
				"Nowhere.price does not exist. Does the server require the same routes?"
			)
		end)
	end)

	test("the server can send to one player or to all", function(services)
		local server, client = make({ sold = { from = "server", args = { "string" } } })
		local seen = {}
		local stop
		on("client", function()
			stop = client.sold:listen(function(item)
				table.insert(seen, item)
			end)
		end)
		server.sold:send(fakes.player, "Hat")
		server.sold:sendAll("Sword")
		stop()
		server.sold:sendAll("Late")
		expect.list(seen, { "Hat", "Sword" })
		expect.throws(function()
			server.sold:send("Hat")
		end, "needs the player first")
		expect.throws(function()
			server.sold:send(fakes.player, 5)
		end, "should be string, got number")
		expect.throws(function()
			server.sold:sendAll(5)
		end, "should be string, got number")
		local remote = services.ReplicatedStorage
			:FindFirstChild("AdaptKitRoutes")
			:FindFirstChild("Shop")
			:FindFirstChild("sold")
		expect.equal(remote.ClassName, "RemoteEvent")
	end)

	test("using a route the wrong way explains itself", function()
		local server, client = make({
			buy = { from = "client" },
			sold = { from = "server" },
			price = { from = "client", answers = true },
			aim = { from = "client", unreliable = true },
		})
		expect.throws(function()
			server.buy:send(fakes.player)
		end, "Shop.buy is sent by the client")
		expect.throws(function()
			server.sold:listen(print)
		end, "only works on the client")
		server.buy:handle(print)
		expect.throws(function()
			server.buy:handle(print)
		end, "already has a handler")
		expect.throws(function()
			return server.by
		end, 'no route called "by" in Shop')
		on("client", function()
			expect.throws(function()
				client.price:send()
			end, "use ask()")
			expect.throws(function()
				client.buy:ask()
			end, "has no answer")
			expect.throws(function()
				client.buy:handle(print)
			end, "only works on the server")
		end)
	end)

	test("definitions that cannot work are refused", function()
		for index, definition in
			{
				{},
				{ from = "server", answers = true },
				{ from = "client", answers = true, unreliable = true },
				{ from = "server", every = 1 },
			}
		do
			expect.throws(function()
				Routes.new(`Group{index}`, { bad = definition })
			end, ".bad ")
		end
		Routes.new("Twice", {})
		expect.throws(function()
			Routes.new("Twice", {})
		end, "already a group")
	end)
end
