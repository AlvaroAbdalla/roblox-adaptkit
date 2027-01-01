local fakes = require("./fakes")
local Input = require("../src/Input")

return function(test, expect)
	test("current names every Roblox input type", function(services)
		local names = {
			KeyboardAndMouse = "keyboard",
			Gamepad = "gamepad",
			Touch = "touch",
			MicroGamepad = "remote",
			SomethingNew = "keyboard",
		}
		for engineName, kind in names do
			services.UserInputService.PreferredInput = { Name = engineName }
			expect.equal(Input.current(), kind)
		end
	end)

	test("pick returns the matching choice, even when it is false", function(services)
		services.UserInputService.PreferredInput = { Name = "Touch" }
		expect.equal(Input.pick({ touch = false, default = true }), false)
		expect.equal(Input.pick({ keyboard = "E", default = "Tap" }), "Tap")
	end)

	test("pick treats a remote as a gamepad unless told otherwise", function(services)
		services.UserInputService.PreferredInput = { Name = "MicroGamepad" }
		expect.equal(Input.pick({ gamepad = "A", default = "E" }), "A")
		expect.equal(Input.pick({ remote = "OK", gamepad = "A" }), "OK")
		expect.equal(Input.pick({ remote = false, gamepad = true }), false)
	end)

	test("pick explains what is missing", function()
		expect.throws(function()
			Input.pick({ touch = "Tap" })
		end, '"keyboard" or "default"')
	end)

	test("observe returns its stop function even if the callback fails or waits", function(services)
		local env = require("../src/internal/env")
		local input = services.UserInputService
		local stopFailing = Input.observe(function()
			error("broken callback")
		end)
		local stopWaiting
		fakes.run(function()
			stopWaiting = Input.observe(function()
				env.wait(5)
			end)
		end)
		expect.equal(#fakes.errors, 1)
		stopFailing()
		stopWaiting()
		expect.equal(input:GetPropertyChangedSignal("PreferredInput"):Count(), 0)
	end)

	test("observe reports now, then only real changes, until stopped", function(services)
		local input = services.UserInputService
		local seen = {}
		local stop = Input.observe(function(kind)
			table.insert(seen, kind)
		end)
		input:Change("PreferredInput", { Name = "Touch" })
		input:Change("PreferredInput", { Name = "Touch" })
		input:Change("PreferredInput", { Name = "Gamepad" })
		stop()
		stop()
		input:Change("PreferredInput", { Name = "Touch" })
		expect.list(seen, { "keyboard", "touch", "gamepad" })
		expect.equal(input:GetPropertyChangedSignal("PreferredInput"):Count(), 0)
	end)
end
