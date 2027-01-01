--!strict
-- Wraps functions so they cope with failures, slow replies and repeated calls.

local env = require("./internal/env")

export type RetryOptions = {
	-- How many times to try in total. Default 3.
	attempts: number?,
	-- Seconds to wait after the first failure. Default 1.
	delay: number?,
	-- How much longer each wait is than the one before. Default 2.
	backoff: number?,
	-- The longest wait, in seconds. Default 30.
	maxDelay: number?,
	-- How much each wait varies, from 0 to 1. 0.2 is 20% either way. Default 0.
	jitter: number?,
	-- Return false to give up at once, for errors that will not go away.
	shouldRetry: ((err: any, attempt: number) -> ...boolean?)?,
}

local Calls = {}

-- Calls `callback` until it succeeds or runs out of attempts. Yields. Returns
-- the same as pcall: true and the results, or false and the last error.
--
-- A call that failed may still have taken effect, so only retry work that is
-- safe to repeat. Saving a value is; adding to it or granting a purchase is not.
--
-- Jitter changes each wait by up to that fraction either way, from 0 to 1, so
-- that many servers do not all retry at the same moment.
function Calls.retry(callback: () -> ...any, options: RetryOptions?): (boolean, ...any)
	local settings: RetryOptions = options or {}
	local attempts = settings.attempts or 3
	local backoff = settings.backoff or 2
	local maxDelay = settings.maxDelay or 30
	local delay = settings.delay or 1
	local jitter = settings.jitter or 0

	if attempts < 1 then
		error("Calls.retry needs at least one attempt", 2)
	end
	if jitter < 0 or jitter > 1 then
		error("Calls.retry jitter has to be between 0 and 1", 2)
	end

	local attempt = 1
	while true do
		local results = table.pack(pcall(callback))
		if results[1] then
			return table.unpack(results, 1, results.n)
		end

		local shouldRetry = settings.shouldRetry
		local giveUp = shouldRetry and shouldRetry(results[2], attempt) == false
		if attempt >= attempts or giveUp then
			return false, results[2]
		end

		local wait = delay
		if jitter > 0 then
			wait *= 1 + jitter * (2 * env.randomNumber() - 1)
		end
		env.wait(math.min(wait, maxDelay))
		delay *= backoff
		attempt += 1
	end
end

-- Calls `callback` and waits up to `seconds` for it. Yields. Returns the same
-- as pcall, with the error "timed out" if it took too long.
--
-- Work that timed out is not stopped, because cutting it off halfway could
-- leave things half done. Its results are ignored.
function Calls.timeout(seconds: number, callback: () -> ...any): (boolean, ...any)
	local caller = coroutine.running()
	local results: any = nil
	local waiting = false
	local timer: any = nil

	local function resume()
		-- The caller may have been cancelled while it waited.
		if coroutine.status(caller) == "suspended" then
			env.spawn(caller)
		end
	end

	env.spawn(function()
		local returned = table.pack(pcall(callback))
		if results then
			return
		end
		results = returned
		if waiting then
			env.cancel(timer)
			resume()
		end
	end)

	if not results then
		timer = env.delay(seconds, function()
			if not results then
				results = table.pack(false, "timed out")
				resume()
			end
		end)
		waiting = true
		coroutine.yield()
	end

	return table.unpack(results, 1, results.n)
end

-- Returns a function that runs `callback` at most once every `seconds` and
-- drops the calls in between. It returns whether the call went through.
--
-- The second half of the return type lets it be passed straight to `Connect`.
function Calls.throttle<A...>(
	seconds: number,
	callback: (A...) -> ()
): ((A...) -> boolean) & ((A...) -> ())
	local last = -math.huge

	local function call(...: A...): boolean
		local now = env.clock()
		if now - last < seconds then
			return false
		end
		last = now
		callback(...)
		return true
	end

	return call :: any
end

-- Returns a function that runs `callback` at most once every `seconds` for
-- each key, which is the first argument of the call, and drops the calls in
-- between. It returns whether the call went through.
--
-- A key is forgotten once its time has passed, so players who leave do not
-- stay in memory. The table is not weak, because Luau may drop an entry while
-- the player is still in the game.
function Calls.throttlePer<K, A...>(
	seconds: number,
	callback: (K, A...) -> ()
): ((K, A...) -> boolean) & ((K, A...) -> ())
	local last: { [K]: number } = {}

	local function call(key: K, ...: A...): boolean
		local now = env.clock()

		-- Drop the keys whose time has passed, including this one.
		for otherKey, otherTime in last do
			if now - otherTime >= seconds then
				last[otherKey] = nil
			end
		end

		if last[key] ~= nil then
			return false
		end

		last[key] = now
		callback(key, ...)
		return true
	end

	return call :: any
end

-- Returns a function that runs `callback` once calls have stopped for
-- `seconds`, with the arguments of the last call. Also returns a function that
-- cancels a run that is still waiting.
function Calls.debounce<A...>(seconds: number, callback: (A...) -> ()): ((A...) -> (), () -> ())
	local pending: any = nil

	local function cancel()
		if pending then
			env.cancel(pending)
			pending = nil
		end
	end

	local function call(...: A...)
		cancel()
		local arguments: any = (table.pack :: any)(...)
		pending = env.delay(seconds, function()
			-- Cleared first, so that a new call cannot cancel a callback that
			-- has already started and is yielding.
			pending = nil
			(callback :: any)(table.unpack(arguments, 1, arguments.n))
		end)
	end

	return call, cancel
end

-- Returns a function that tries each of the given functions in order with the
-- same arguments and returns the results of the first that does not error. Use
-- it to prefer a new engine feature and fall back to an older one.
-- Errors with the last error if all of them fail.
function Calls.fallback(...: (...any) -> ...any): (...any) -> ...any
	local options = { ... }
	if #options == 0 then
		error("Calls.fallback needs at least one function", 2)
	end

	return function(...)
		local results: any = nil
		for _, option in options do
			results = table.pack(pcall(option, ...))
			if results[1] then
				return table.unpack(results, 2, results.n)
			end
		end
		error(results[2], 0)
	end
end

return Calls
