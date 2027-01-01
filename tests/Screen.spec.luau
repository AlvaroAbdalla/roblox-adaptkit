local fakes = require("./fakes")
local Screen = require("../src/Screen")

return function(test, expect)
	test("pick follows the screen size", function(services)
		services.GuiService.ViewportDisplaySize = { Name = "Small" }
		expect.equal(Screen.pick({ small = 1, default = 3 }), 1)
		services.GuiService.ViewportDisplaySize = { Name = "Large" }
		expect.equal(Screen.pick({ small = 1, default = 3 }), 3)
		expect.throws(function()
			Screen.pick({ small = 1 })
		end, '"large" or "default"')
	end)

	test("scaleFor fits the tighter side", function()
		expect.near(Screen.scaleFor({ X = 1920, Y = 1080 }), 1)
		expect.near(Screen.scaleFor({ X = 1920, Y = 810 }), 0.75)
		expect.near(
			Screen.scaleFor({ X = 400, Y = 400 }, { reference = { X = 800, Y = 400 } }),
			0.5
		)
	end)

	test("scaleFor stays within its limits", function()
		expect.equal(Screen.scaleFor({ X = 1, Y = 1 }), 0.5)
		expect.equal(Screen.scaleFor({ X = 9999, Y = 9999 }, { max = 1.5 }), 1.5)
	end)

	test("scaleFor rejects impossible options", function()
		expect.throws(function()
			Screen.scaleFor({ X = 1, Y = 1 }, { reference = { X = 0, Y = 1 } })
		end, "larger than zero")
		expect.throws(function()
			Screen.scaleFor({ X = 1, Y = 1 }, { min = 2, max = 1 })
		end, "must not be larger")
	end)

	test("scaleFor moves a default limit that the other one passes", function()
		expect.equal(Screen.scaleFor({ X = 1920, Y = 1080 }, { max = 0.4 }), 0.4)
		expect.equal(Screen.scaleFor({ X = 1920, Y = 1080 }, { min = 3 }), 3)
	end)

	test("bindScale rejects bad options before connecting anything", function(services)
		local camera = services.Workspace.CurrentCamera
		for _, current in { camera, false } do
			services.Workspace.CurrentCamera = current or nil
			expect.throws(function()
				Screen.bindScale(fakes.object({ Scale = 1 }), { min = 2, max = 1 })
			end, "must not be larger")
		end
		expect.equal(camera:GetPropertyChangedSignal("ViewportSize"):Count(), 0)
	end)

	test("bindScale follows resizing and a replaced camera", function(services)
		local uiScale = fakes.object({ Scale = 1 })
		local oldCamera = services.Workspace.CurrentCamera
		Screen.bindScale(uiScale)
		oldCamera:Change("ViewportSize", { X = 1440, Y = 1080 })
		expect.near(uiScale.Scale, 0.75)

		local newCamera = fakes.object({ ViewportSize = { X = 1152, Y = 1080 } })
		services.Workspace:Change("CurrentCamera", newCamera)
		expect.near(uiScale.Scale, 0.6)
		oldCamera:Change("ViewportSize", { X = 1920, Y = 1080 })
		expect.near(uiScale.Scale, 0.6)
	end)

	test("bindScale copes with a missing camera", function(services)
		local uiScale = fakes.object({ Scale = 1 })
		services.Workspace.CurrentCamera = nil
		Screen.bindScale(uiScale)
		services.Workspace:Change(
			"CurrentCamera",
			fakes.object({ ViewportSize = { X = 1440, Y = 1080 } })
		)
		expect.near(uiScale.Scale, 0.75)
	end)

	test("bindScale leaves nothing connected once the UIScale is destroyed", function(services)
		local uiScale = fakes.object({ Scale = 1 })
		local camera = services.Workspace.CurrentCamera
		Screen.bindScale(uiScale)
		uiScale.Destroying:Fire()
		expect.equal(camera:GetPropertyChangedSignal("ViewportSize"):Count(), 0)
		expect.equal(services.Workspace:GetPropertyChangedSignal("CurrentCamera"):Count(), 0)
		expect.equal(uiScale.Destroying:Count(), 0)
	end)
end
