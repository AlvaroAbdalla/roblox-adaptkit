local fakes = require("./fakes")
local Calls = require("../src/Calls")

return function(test, expect)
	test("retry returns every result of a call that works", function()
		local run = fakes.run(function()
			return Calls.retry(function()
				return 1, nil, 3
			end)
		end)
		expect.list(run.results, { true, 1, nil, 3 }, 4)
	end)

	test("retry waits longer after each failure, up to maxDelay", function()
		local times = {}
		fakes.run(function()
			Calls.retry(function()
				table.insert(times, fakes.now())
				error("down")
			end, { attempts = 5, delay = 1, backoff = 2, maxDelay = 3 })
		end)
		fakes.advance(60)
		expect.list(times, { 0, 1, 3, 6, 9 })
	end)

	test("retry gives back the last error when every attempt fails", function()
		local count = 0
		local run = fakes.run(function()
			return Calls.retry(function()
				count += 1
				error({ code = count })
			end, { attempts = 2 })
		end)
		fakes.advance(60)
		expect.equal(run.results[1], false)
		expect.equal(run.results[2].code, 2)
	end)

	test("retry stops as soon as it succeeds", function()
		local count = 0
		local run = fakes.run(function()
			return Calls.retry(function()
				count += 1
				if count < 2 then
					error("down")
				end
				return "ok"
			end)
		end)
		fakes.advance(60)
		expect.list(run.results, { true, "ok" })
		expect.equal(count, 2)
	end)

	test("retry gives up at once when shouldRetry says so", function()
		local count = 0
		local run = fakes.run(function()
			return Calls.retry(function()
				count += 1
				error("bad key", 0)
			end, {
				shouldRetry = function(err)
					return err ~= "bad key"
				end,
			})
		end)
		expect.equal(run.done, true)
		expect.list(run.results, { false, "bad key" })
		expect.equal(count, 1)
	end)

	test("retry keeps going when shouldRetry returns nothing", function()
		local count = 0
		fakes.run(function()
			Calls.retry(function()
				count += 1
				error("down")
			end, { shouldRetry = function() end })
		end)
		fakes.advance(60)
		expect.equal(count, 3)
	end)

	test("retry rejects zero attempts", function()
		expect.throws(function()
			Calls.retry(print, { attempts = 0 })
		end, "at least one attempt")
	end)

	test("retry with jitter waits the shortest time for the lowest random value", function()
		local times = {}
		fakes.randomNumber = 0
		fakes.run(function()
			Calls.retry(function()
				table.insert(times, fakes.now())
				error("down")
			end, { attempts = 2, delay = 2, jitter = 0.5 })
		end)
		fakes.advance(30)
		expect.list(times, { 0, 1 })
	end)

	test("retry with jitter waits the longest time for the highest random value", function()
		local times = {}
		fakes.randomNumber = 1
		fakes.run(function()
			Calls.retry(function()
				table.insert(times, fakes.now())
				error("down")
			end, { attempts = 2, delay = 2, jitter = 0.5 })
		end)
		fakes.advance(30)
		expect.list(times, { 0, 3 })
	end)

	test("retry with jitter still stops at maxDelay", function()
		local times = {}
		fakes.randomNumber = 1
		fakes.run(function()
			Calls.retry(function()
				table.insert(times, fakes.now())
				error("down")
			end, { attempts = 3, delay = 2, backoff = 2, maxDelay = 2.5, jitter = 0.5 })
		end)
		fakes.advance(30)
		expect.list(times, { 0, 2.5, 5 })
	end)

	test("retry rejects jitter outside zero to one", function()
		expect.throws(function()
			Calls.retry(print, { jitter = 1.5 })
		end, "between 0 and 1")
		expect.throws(function()
			Calls.retry(print, { jitter = -0.1 })
		end, "between 0 and 1")
	end)

	test("timeout returns the results of work that does not wait", function()
		local run = fakes.run(function()
			return Calls.timeout(1, function()
				return "a", nil
			end)
		end)
		expect.equal(run.done, true)
		expect.equal(run.results.n, 3)
		expect.equal(run.results[2], "a")
	end)

	test("timeout returns as soon as slow work finishes", function()
		local finished
		fakes.run(function()
			local env = require("../src/internal/env")
			local ok, value = Calls.timeout(5, function()
				env.wait(2)
				return "late"
			end)
			finished = { ok, value, fakes.now() }
		end)
		fakes.advance(20)
		expect.list(finished, { true, "late", 2 })
	end)

	test("timeout gives up once and ignores the late result", function()
		local returns = 0
		local result
		fakes.run(function()
			local env = require("../src/internal/env")
			local ok, err = Calls.timeout(1, function()
				env.wait(3)
				return "too late"
			end)
			returns += 1
			result = { ok, err, fakes.now() }
		end)
		fakes.advance(20)
		expect.equal(returns, 1)
		expect.list(result, { false, "timed out", 1 })
	end)

	test("timeout leaves a caller that was cancelled alone", function()
		local env = require("../src/internal/env")
		for _, seconds in { 1, 5 } do
			local caller
			fakes.run(function()
				caller = coroutine.running()
				Calls.timeout(seconds, function()
					env.wait(2)
				end)
			end)
			coroutine.close(caller)
			fakes.advance(10)
		end
	end)

	test("timeout reports errors", function()
		local run = fakes.run(function()
			return Calls.timeout(1, function()
				error("broken", 0)
			end)
		end)
		expect.list(run.results, { false, "broken" })
	end)

	test("throttle drops calls until the time has passed", function()
		local seen = {}
		local call = Calls.throttle(1, function(value)
			table.insert(seen, value)
		end)
		expect.equal(call("a"), true)
		fakes.advance(0.9)
		expect.equal(call("b"), false)
		fakes.advance(0.1)
		expect.equal(call("c"), true)
		expect.list(seen, { "a", "c" })
	end)

	test("throttlePer gives each key its own limit", function()
		local seen = {}
		local call = Calls.throttlePer(1, function(player, value)
			table.insert(seen, `{player}:{value}`)
		end)
		expect.equal(call("Ana", "a"), true)
		expect.equal(call("Bob", "b"), true)
		fakes.advance(0.9)
		expect.equal(call("Ana", "c"), false)
		expect.equal(call("Bob", "d"), false)
		expect.equal(call("Cid", "e"), true)
		expect.list(seen, { "Ana:a", "Bob:b", "Cid:e" })
	end)

	test("throttlePer forgets a key once its time has passed", function()
		local seen = {}
		local call = Calls.throttlePer(1, function(player)
			table.insert(seen, player)
		end)
		expect.equal(call("Ana"), true)
		expect.equal(call("Ana"), false)
		fakes.advance(1)
		expect.equal(call("Bob"), true)
		expect.equal(call("Ana"), true)
		expect.equal(call("Bob"), false)
		expect.list(seen, { "Ana", "Bob", "Ana" })
	end)

	test("debounce runs once with the last arguments", function()
		local seen = {}
		local call = Calls.debounce(1, function(value, extra)
			table.insert(seen, { value, extra, fakes.now() })
		end)
		call("a", 1)
		fakes.advance(0.5)
		call("b", 2)
		fakes.advance(5)
		expect.equal(#seen, 1)
		expect.list(seen[1], { "b", 2, 1.5 })
	end)

	test("debounce can be cancelled and used again", function()
		local count = 0
		local call, cancel = Calls.debounce(1, function()
			count += 1
		end)
		call()
		cancel()
		cancel()
		fakes.advance(5)
		expect.equal(count, 0)
		call()
		fakes.advance(5)
		expect.equal(count, 1)
	end)

	test("debounce lets a callback that is still running finish", function()
		local env = require("../src/internal/env")
		local finished = 0
		local call = Calls.debounce(1, function()
			env.wait(2)
			finished += 1
		end)
		call()
		fakes.advance(1.5)
		call()
		fakes.advance(10)
		expect.equal(finished, 2)
	end)

	test("fallback uses the first function that works", function()
		local call = Calls.fallback(function()
			error("not available")
		end, function(a, b)
			return a + b, nil
		end, function()
			return "unused"
		end)
		local results = table.pack(call(2, 3))
		expect.equal(results[1], 5)
		expect.equal(results.n, 2)
	end)

	test("fallback passes on the last error", function()
		local call = Calls.fallback(function()
			error("first", 0)
		end, function()
			error("second", 0)
		end)
		expect.throws(call, "second")
	end)
end
