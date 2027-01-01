-- Runs the Chaos Pack: a vote every so often, and any event a player asks for.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ChaosPack = require(ReplicatedStorage.AdaptKit.ChaosPack)
local DemoRoutes = require(ReplicatedStorage.DemoRoutes)
local Points = require(script.Parent.Points)

-- The events need ground to happen on, and somewhere to put the points.
local Party = { after = { "Arena", "Points" } }

function Party.start()
	local chaos = ChaosPack.new({
		every = 30,
		vote = 10,
		onPoints = Points.add,
		-- Every ModuleScript in here is an event too, and gets a button in the menu.
		extra = ServerScriptService.YourEvents,
	})

	DemoRoutes.listEvents:handle(function()
		local events = {}
		for _, name in chaos:names() do
			local title, hint = chaos:describe(name)
			table.insert(events, { name = name, title = title, hint = hint })
		end
		return events
	end)

	DemoRoutes.playEvent:handle(function(player, name)
		if not table.find(chaos:names(), name) then
			return
		end
		-- Whoever picks an event wants to see it now, so it replaces the one that is
		-- running. The random events go on afterwards.
		chaos:stop()
		local ok, reason = chaos:run(name)
		chaos:start()
		-- Someone may have left while the event ran.
		if not ok and player.Parent then
			DemoRoutes.notPlayed:send(player, reason)
		end
	end)

	chaos:start()
end

return Party
