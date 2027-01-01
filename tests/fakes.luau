-- Stand-ins for the parts of Roblox the library uses, with a clock that only
-- moves when a test tells it to.

local env = require("../src/internal/env")

local fakes = { errors = {} }

local now = 0
local timers = {}

local function resume(work, ...)
	local thread = if type(work) == "thread" then work else coroutine.create(work)
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		error(err, 0)
	end
	return thread
end

function fakes.signal()
	local signal = { handlers = {} }
	function signal:Connect(handler)
		local connection = { Connected = true }
		function connection:Disconnect()
			connection.Connected = false
			signal.handlers[connection] = nil
		end
		signal.handlers[connection] = handler
		return connection
	end
	function signal:Fire(...)
		for _, handler in table.clone(signal.handlers) do
			handler(...)
		end
	end
	function signal:Count()
		local count = 0
		for _ in signal.handlers do
			count += 1
		end
		return count
	end
	return signal
end

-- An object whose properties announce changes made through `object:Change`.
function fakes.object(properties)
	local object = table.clone(properties)
	local signals = {}
	local attributes = {}
	local children = {}
	object.Destroying = fakes.signal()
	function object:GetPropertyChangedSignal(name)
		signals[name] = signals[name] or fakes.signal()
		return signals[name]
	end
	function object:GetAttribute(name)
		return attributes[name]
	end
	function object:SetAttribute(name, value)
		if attributes[name] ~= value then
			attributes[name] = value
			object:GetAttributeChangedSignal(name):Fire()
		end
	end
	function object:GetAttributeChangedSignal(name)
		return object:GetPropertyChangedSignal(`@{name}`)
	end
	function object:FindFirstChildOfClass(className)
		for _, child in children do
			if child.ClassName == className then
				return child
			end
		end
		return nil
	end
	function object:IsDescendantOf(other)
		local parent = object.Parent
		while parent do
			if parent == other then
				return true
			end
			parent = parent.Parent
		end
		return false
	end
	function object:IsA(className)
		return object.ClassName == className
	end
	function object:Add(child)
		child.Parent = object
		table.insert(children, child)
		return child
	end
	function object:GetChildren()
		return table.clone(children)
	end
	function object:FindFirstChild(name)
		for _, child in children do
			if child.Name == name then
				return child
			end
		end
		return nil
	end
	function object:WaitForChild(name)
		return object:FindFirstChild(name)
	end
	function object:Destroy()
		object.Destroyed = true
		object.Destroying:Fire()
	end
	function object:Change(name, value)
		object[name] = value
		object:GetPropertyChangedSignal(name):Fire()
	end
	return object
end

-- A remote that passes messages straight to the other side.
local function remote(className)
	local object = fakes.object({ ClassName = className })
	object.OnServerEvent = fakes.signal()
	object.OnClientEvent = fakes.signal()
	object.Sent = {}
	function object:FireServer(...)
		object.OnServerEvent:Fire(fakes.player, ...)
	end
	function object:FireClient(player, ...)
		table.insert(object.Sent, player)
		object.OnClientEvent:Fire(...)
	end
	function object:FireAllClients(...)
		object.OnClientEvent:Fire(...)
	end
	function object:InvokeServer(...)
		return object.OnServerInvoke(fakes.player, ...)
	end
	return object
end

function fakes.create(className, name, parent)
	local object = if string.find(className, "Remote")
		then remote(className)
		else fakes.object({ ClassName = className })
	object.Name = name
	if parent then
		parent:Add(object)
	end
	return object
end

-- Gives a player a character, as if they spawned.
function fakes.spawnCharacter(player)
	local character =
		fakes.object({ ClassName = "Model", Name = player.Name, Scale = 1, Parent = {} })
	function character:GetScale()
		return character.Scale
	end
	function character:ScaleTo(scale)
		character.Scale = scale
	end
	local humanoid =
		fakes.object({ ClassName = "Humanoid", Name = "Humanoid", Health = 100, WalkSpeed = 16 })
	function humanoid:TakeDamage(amount)
		humanoid.Health -= amount
	end
	humanoid.Unequipped = {}
	function humanoid:UnequipTools()
		table.insert(humanoid.Unequipped, character.Scale)
	end
	character:Add(humanoid)
	character:Add(
		fakes.object({ ClassName = "Part", Name = "HumanoidRootPart", Position = player.Name })
	)
	player.Character = character
	player.CharacterAdded:Fire(character)
	return character
end

function fakes.addPlayer(players, name)
	local player = fakes.object({ ClassName = "Player", Name = name, Playing = true })
	player.CharacterAdded = fakes.signal()
	table.insert(players.List, player)
	return player
end

function fakes.players()
	local players = fakes.object({ ClassName = "Players" })
	players.PlayerAdded = fakes.signal()
	players.PlayerRemoving = fakes.signal()
	players.List = {}
	fakes.player = fakes.addPlayer(players, "Ana")
	function players:GetPlayers()
		return table.clone(players.List)
	end
	return players
end

-- Resets the clock and every service. Call at the start of each test.
function fakes.reset()
	now = 0
	timers = {}

	local services = {
		UserInputService = fakes.object({ PreferredInput = { Name = "KeyboardAndMouse" } }),
		GuiService = fakes.object({
			ViewportDisplaySize = { Name = "Medium" },
			ReducedMotionEnabled = false,
			PreferredTransparency = 1,
		}),
		Workspace = fakes.object({
			CurrentCamera = fakes.object({ ViewportSize = { X = 1920, Y = 1080 } }),
		}),
		RunService = { PreRender = fakes.signal() },
		ReplicatedStorage = fakes.object({ Name = "ReplicatedStorage" }),
		Players = fakes.players(),
	}

	env.clock = function()
		return now
	end
	fakes.errors = {}
	-- Like task.spawn, an error is reported but does not reach the caller. Errors
	-- in a resumed thread are passed on, because that thread is the test itself.
	env.spawn = function(work, ...)
		if type(work) == "thread" then
			return resume(work, ...)
		end
		local thread = coroutine.create(work)
		local ok, err = coroutine.resume(thread, ...)
		if not ok then
			table.insert(fakes.errors, err)
		end
		return thread
	end
	env.delay = function(seconds, callback)
		local timer = { at = now + seconds, run = callback }
		table.insert(timers, timer)
		return timer
	end
	env.cancel = function(timer)
		if type(timer) == "thread" then
			for index = #timers, 1, -1 do
				if timers[index].run == timer then
					table.remove(timers, index)
				end
			end
			coroutine.close(timer)
			return
		end
		local position = table.find(timers, timer)
		if position then
			table.remove(timers, position)
		elseif timer.thread and coroutine.status(timer.thread) == "suspended" then
			-- Like task.cancel, this also kills a callback that is yielding.
			coroutine.close(timer.thread)
		end
	end
	env.wait = function(seconds)
		env.delay(seconds or 1 / 60, coroutine.running())
		return coroutine.yield()
	end
	env.service = function(name)
		return services[name] or error(`no fake for {name}`)
	end
	env.camera = function()
		return services.Workspace.CurrentCamera
	end
	fakes.warnings = {}
	fakes.side = "server"
	env.warn = function(message)
		table.insert(fakes.warnings, message)
	end
	env.typeof = function(value)
		if type(value) == "table" and value.ClassName then
			return if value.ClassName == "CFrame" then "CFrame" else "Instance"
		end
		return type(value)
	end
	env.isServer = function()
		return fakes.side == "server"
	end
	env.isStudio = function()
		return true
	end
	env.require = function(module)
		return module.Load()
	end
	env.random = function()
		return {
			NextInteger = function(_, low)
				return low
			end,
		}
	end
	fakes.randomNumber = 0.5
	env.randomNumber = function()
		return fakes.randomNumber
	end
	env.create = fakes.create
	env.isPlaying = function(player)
		return player.Playing
	end
	env.groundNear = function(position)
		return position
	end
	env.spawnPoint = function()
		return "spawn"
	end
	env.isNear = function()
		return fakes.near
	end
	fakes.near = true
	fakes.events = fakes.object({ ClassName = "Folder", Name = "events" })
	env.chaosEvents = function()
		return fakes.events
	end
	env.instantTween = function()
		return { Time = 0 }
	end

	return services
end

function fakes.now()
	return now
end

-- Uses up time without letting anything else run, like a slow calculation.
function fakes.burn(seconds)
	now += seconds
end

-- Moves the clock on, running everything that comes due in order.
function fakes.advance(seconds)
	local target = now + seconds
	while true do
		local nextTimer = nil
		for _, timer in timers do
			if timer.at <= target and (nextTimer == nil or timer.at < nextTimer.at) then
				nextTimer = timer
			end
		end
		if not nextTimer then
			break
		end
		table.remove(timers, table.find(timers, nextTimer))
		now = math.max(now, nextTimer.at)
		local work = nextTimer.run
		if type(work) ~= "thread" or coroutine.status(work) == "suspended" then
			nextTimer.thread = if type(work) == "thread" then work else coroutine.create(work)
			resume(nextTimer.thread)
		end
	end
	now = target
end

-- Runs a function that yields. The returned table gets `done` and `results`.
function fakes.run(callback)
	local state = { done = false, results = nil }
	resume(function()
		state.results = table.pack(callback())
		state.done = true
	end)
	return state
end

return fakes
