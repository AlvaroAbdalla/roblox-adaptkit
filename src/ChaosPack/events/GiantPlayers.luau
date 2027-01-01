-- Everyone grows until they tower over the map.

local GiantPlayers = {
	title = "Giant players",
	hint = "Mind your head",
	seconds = 25,
	by = "AlvaroAbdalla",
}

function GiantPlayers.run(round)
	round:everyone(function(body)
		round:resize(body, 2.5)
	end)
end

return GiantPlayers
