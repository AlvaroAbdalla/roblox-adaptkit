-- Everything the demo's client and server say to each other, in one place.

local Routes = require(game:GetService("ReplicatedStorage"):WaitForChild("AdaptKit")).Routes

return Routes.new("Demo", {
	-- The client asks which events there are: a list of { name, title, hint }.
	listEvents = { from = "client", answers = true, every = 1 },
	-- A player wants an event to start now.
	playEvent = { from = "client", args = { Routes.text(40) }, every = 1 },
	-- Why that event did not start.
	notPlayed = { from = "server", args = { "string" } },
})
