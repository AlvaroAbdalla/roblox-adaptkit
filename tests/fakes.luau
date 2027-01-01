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
	object.Destroying = fakes.signal()
	function object:GetPropertyChangedSignal(name)
		signals[name] = signals[name] or fakes.signal()
		return signals[name]
	end
	function object:Change(name, value)
		object[name] = value
		object:GetPropertyChangedSignal(name):Fire()
	end
	return object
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
