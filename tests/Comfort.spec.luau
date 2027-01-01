local fakes = require("./fakes")
local Comfort = require("../src/Comfort")

return function(test, expect)
	test("tweenInfo is only instant with reduced motion", function(services)
		local info = { Time = 2 }
		expect.equal(Comfort.tweenInfo(info), info)
		services.GuiService.ReducedMotionEnabled = true
		expect.equal(Comfort.tweenInfo(info).Time, 0)
	end)

	test("observeReducedMotion reports changes", function(services)
		local seen = {}
		Comfort.observeReducedMotion(function(reduced)
			table.insert(seen, reduced)
		end)
		services.GuiService:Change("ReducedMotionEnabled", true)
		expect.list(seen, { false, true })
	end)

	test("bindTransparency scales from the designed value each time", function(services)
		local frame = fakes.object({ BackgroundTransparency = 0.5 })
		local stop = Comfort.bindTransparency(frame)
		services.GuiService:Change("PreferredTransparency", 0.5)
		expect.near(frame.BackgroundTransparency, 0.25)
		services.GuiService:Change("PreferredTransparency", 0)
		expect.near(frame.BackgroundTransparency, 0)
		services.GuiService:Change("PreferredTransparency", 1)
		expect.near(frame.BackgroundTransparency, 0.5)
		services.GuiService:Change("PreferredTransparency", 0)
		stop()
		expect.near(frame.BackgroundTransparency, 0.5)
	end)

	test("bindTransparency leaves nothing connected once destroyed", function(services)
		local frame = fakes.object({ BackgroundTransparency = 0.5 })
		Comfort.bindTransparency(frame)
		frame.Destroying:Fire()
		local changed = services.GuiService:GetPropertyChangedSignal("PreferredTransparency")
		expect.equal(changed:Count(), 0)
		expect.equal(frame.Destroying:Count(), 0)
	end)
end
