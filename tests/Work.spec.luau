local fakes = require("./fakes")
local Work = require("../src/Work")

return function(test, expect)
	test("spread finishes light work without waiting", function()
		local seen = {}
		local run = fakes.run(function()
			return Work.spread({ "a", "b" }, function(item, index)
				seen[index] = item
			end)
		end)
		expect.equal(run.done, true)
		expect.equal(run.results[1], 2)
		expect.list(seen, { "a", "b" })
	end)

	test("spread waits a frame when the budget is used up", function()
		local perFrame = {}
		local run = fakes.run(function()
			return Work.spread({ 1, 2, 3, 4, 5 }, function()
				local frame = math.floor(fakes.now() * 60 + 0.001)
				perFrame[frame] = (perFrame[frame] or 0) + 1
				fakes.burn(0.001)
			end, 0.0019)
		end)
		expect.equal(run.done, false)
		fakes.advance(1)
		expect.equal(run.results[1], 5)
		local frames = 0
		for _, count in perFrame do
			expect.equal(count <= 2, true)
			frames += 1
		end
		expect.equal(frames, 3)
	end)

	test("spread still finishes with no budget", function()
		local run = fakes.run(function()
			return Work.spread({ 1, 2, 3 }, function() end, 0)
		end)
		fakes.advance(1)
		expect.equal(run.results[1], 3)
	end)

	test("spread stops early on false and accepts an empty list", function()
		local run = fakes.run(function()
			return Work.spread({ 1, 2, 3 }, function(item)
				return item ~= 2
			end),
				Work.spread({}, error)
		end)
		expect.list(run.results, { 2, 0 })
	end)

	test("spread runs every item even if the list changes while it waits", function()
		local items = { "a", "b", "c", "d" }
		local seen = {}
		fakes.run(function()
			Work.spread(items, function(item)
				table.insert(seen, item)
				table.remove(items, 1)
			end, 0)
		end)
		fakes.advance(1)
		expect.list(seen, { "a", "b", "c", "d" })
	end)

	test("interval rises evenly between near and far", function()
		local options = { near = 50, far = 250, slowest = 0.5 }
		expect.near(Work.interval(0, options), 0)
		expect.near(Work.interval(150, options), 0.25)
		expect.near(Work.interval(9999, options), 0.5)
		expect.throws(function()
			Work.interval(1, { near = 5, far = 5, slowest = 1 })
		end, "larger than near")
	end)
end
