-- Runs the Chaos Pack: a vote every so often, and any event a player asks for.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChaosPack = require(ReplicatedStorage.AdaptKit.ChaosPack)
local DemoRoutes = require(ReplicatedStorage.DemoRoutes)
local Points = require(script.Parent.Points)

-- The events need ground to happen on, and somewhere to put the points.
local Party = { after = { "Arena", "Points" } }

function Party.start()
	local chaos = ChaosPack.new({ every = 30, vote = 10, onPoints = Points.add })

	DemoRoutes.listEvents:handle(function()
		local events = {}
		for _, name in chaos:names() do
			local title, hint = chaos:describe(name)
			table.insert(events, { name = name, title = title, hint = hint })
		end
		return events
	end)

	DemoRoutes.playEvent:handle(function(_, name)
		if table.find(chaos:names(), name) then
			chaos:run(name)
		end
	end)

	chaos:start()
end

return Party
