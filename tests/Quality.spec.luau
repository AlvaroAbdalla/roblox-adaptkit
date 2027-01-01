local Quality = require("../src/Quality")

return function(test, expect)
	local function play(quality, framesPerSecond, seconds)
		for _ = 1, math.ceil(framesPerSecond * (seconds + 0.01)) do
			quality:step(1 / framesPerSecond)
		end
	end

	local function make(options)
		options = options or {}
		options.levels = options.levels or { "low", "medium", "high" }
		return Quality.new(options)
	end

	local function index(quality)
		return select(2, quality:get())
	end

	test("starts at the best level unless told otherwise", function()
		expect.list({ make():get() }, { "high", 3 })
		expect.list({ make({ start = 1 }):get() }, { "low", 1 })
	end)

	test("goes down while frames stay slow, and stops at the bottom", function()
		local quality = make()
		play(quality, 20, 1)
		expect.equal(index(quality), 3)
		play(quality, 20, 2)
		expect.equal(index(quality), 2)
		play(quality, 20, 30)
		expect.equal(index(quality), 1)
	end)

	test("goes up on an ordinary 60 frames per second screen", function()
		local quality = make({ start = 1 })
		play(quality, 60, 8)
		expect.equal(index(quality), 1)
		play(quality, 60, 4)
		expect.equal(index(quality), 2)
	end)

	test("holds still between the two limits", function()
		local quality = make({ start = 2 })
		play(quality, 48, 120)
		expect.equal(index(quality), 2)
	end)

	test("ignores hitches and nonsense frames", function()
		local quality = make()
		for _ = 1, 50 do
			quality:step(3)
			quality:step(0)
			quality:step(-1)
		end
		expect.equal(index(quality), 3)
	end)

	test("notices stutter that an average would hide", function()
		local quality = make()
		for _ = 1, 100 do
			for _ = 1, 8 do
				quality:step(1 / 120)
			end
			quality:step(1 / 15)
			quality:step(1 / 15)
		end
		expect.equal(index(quality) < 3, true)
	end)

	test("waits longer to go up after going up was too much", function()
		local quality = make({ levels = { "low", "high" } })
		local function secondsUntilRaised()
			local seconds = 0
			while index(quality) == 1 and seconds < 200 do
				play(quality, 60, 1)
				seconds += 1
			end
			return seconds
		end
		play(quality, 20, 3)
		local first = secondsUntilRaised()
		play(quality, 20, 3)
		local second = secondsUntilRaised()
		expect.equal(second >= first * 1.8, true)
	end)

	test("tells observers about the level now and on change, until stopped", function()
		local quality = make()
		local seen = {}
		local function callback(level, position)
			table.insert(seen, level .. position)
		end
		local stop = quality:observe(callback)
		quality:observe(callback)()
		quality:set(1)
		quality:set(1)
		stop()
		stop()
		quality:set(2)
		expect.list(seen, { "high3", "high3", "low1" })
	end)

	test("measures frames only between start and stop", function(services)
		local quality = make()
		local frames = services.RunService.PreRender
		quality:start()
		quality:start()
		expect.equal(frames:Count(), 1)
		for _ = 1, 100 do
			frames:Fire(1 / 20)
		end
		expect.equal(index(quality), 1)
		quality:stop()
		expect.equal(frames:Count(), 0)
	end)

	test("rejects options that cannot work", function()
		expect.throws(function()
			make({ levels = { 1 } })
		end, "at least two")
		expect.throws(function()
			make({ start = 4 })
		end, "from 1 to 3")
		expect.throws(function()
			make({ lowerBelow = 60 })
		end, "raiseAbove")
		expect.throws(function()
			make():set(9)
		end, "no level 9")
	end)
end
