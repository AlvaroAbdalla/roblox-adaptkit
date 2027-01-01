local fakes = require("./fakes")
local App = require("../src/App")
local Routes = require("../src/Routes")

return function(test, expect)
	local function folder(...)
		local object = fakes.object({ ClassName = "Folder", Name = "Modules" })
		for _, child in { ... } do
			object:Add(child)
		end
		return object
	end

	local function module(name, value)
		return fakes.object({
			ClassName = "ModuleScript",
			Name = name,
			Load = function()
				return value
			end,
		})
	end

	test("order puts modules after what they need, then by name", function()
		local order = App.order({
			{ name = "Shop", after = { "PlayerData", "Coins" } },
			{ name = "PlayerData" },
			{ name = "Coins", after = { "PlayerData" } },
			{ name = "Audio" },
		})
		expect.list(order, { "Audio", "PlayerData", "Coins", "Shop" })
	end)

	test("order explains a circle", function()
		expect.throws(function()
			App.order({
				{ name = "A", after = { "B" } },
				{ name = "B", after = { "C" } },
				{ name = "C", after = { "B" } },
			})
		end, "waiting for each other: B -> C -> B")
	end)

	test("order leaves modules out of the circle that are not in it", function()
		expect.throws(function()
			App.order({
				{ name = "A", after = { "B", "C" } },
				{ name = "B" },
				{ name = "C", after = { "A" } },
			})
		end, "waiting for each other: A -> C -> A")
	end)

	test("start takes a module that throws for names it does not know", function()
		local container = fakes.object({ ClassName = "Folder", Name = "Modules" })
		container:Add(fakes.object({
			ClassName = "ModuleScript",
			Name = "ShopRoutes",
			Load = function()
				return Routes.new("Shop", { buy = { from = "client" } })
			end,
		}))
		expect.equal(App.start(container).describe(), "1. ShopRoutes")
	end)

	test("order explains a missing name and a double one", function()
		expect.throws(function()
			App.order({ { name = "Shop", after = { "PlayerDta" } }, { name = "PlayerData" } })
		end, 'Shop is after "PlayerDta", but there is no such module. There is: PlayerData, Shop')
		expect.throws(function()
			App.order({ { name = "Shop" }, { name = "Shop" } })
		end, 'Two modules are called "Shop"')
	end)

	test("start runs every init in order before any start", function()
		local log = {}
		local function logging(name, after)
			local self = { after = after }
			function self.init(passed)
				table.insert(log, `{name}.init`)
				expect.equal(passed, self)
			end
			function self.start()
				table.insert(log, `{name}.start`)
			end
			return module(name, self)
		end
		local nested = folder(logging("Coins"))
		local running =
			App.start(folder(logging("Bank", { "Coins" }), nested, module("Helper", print)))
		expect.list(log, { "Coins.init", "Bank.init", "Coins.start", "Bank.start" })
		expect.list(running.order, { "Coins", "Bank", "Helper" })
		expect.equal(running.describe(), "1. Coins\n2. Bank (after Coins)\n3. Helper")
		expect.equal(running.get("Helper"), print)
		expect.throws(function()
			running.get("Nope")
		end, 'no module called "Nope"')
	end)

	test("start waits for an init that yields, and warns when it is slow", function()
		local env = require("../src/internal/env")
		local started = false
		fakes.run(function()
			App.start(folder(
				module("A", {
					init = function()
						env.wait(8)
					end,
				}),
				module("B", {
					init = function()
						started = true
					end,
				})
			))
		end)
		fakes.advance(7)
		expect.equal(started, false)
		expect.equal(#fakes.warnings, 1)
		expect.equal(string.find(fakes.warnings[1], "A.init", 1, true), 1)
		fakes.advance(20)
		expect.equal(started, true)
		expect.equal(#fakes.warnings, 1)
	end)

	test("start names the module that failed", function()
		expect.throws(function()
			App.start(folder(module("Shop", {
				init = function()
					error("no money")
				end,
			})))
		end, "Shop.init failed")
		local broken = module("Broken")
		broken.Load = function()
			error("syntax")
		end
		expect.throws(function()
			App.start(folder(broken))
		end, "Loading Broken failed")
	end)

	test("one failing start does not stop the others", function()
		local ran = false
		App.start(folder(
			module("A", {
				start = function()
					error("oops")
				end,
			}),
			module("B", {
				start = function()
					ran = true
				end,
			})
		))
		expect.equal(ran, true)
		expect.equal(#fakes.errors, 1)
	end)
end
