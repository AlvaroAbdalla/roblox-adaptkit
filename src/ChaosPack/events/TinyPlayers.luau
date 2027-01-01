-- Everyone shrinks to the size of a mouse.

local TinyPlayers = {
	title = "Tiny players",
	hint = "The world just got a lot bigger",
	seconds = 25,
	by = "AlvaroAbdalla",
}

function TinyPlayers.run(round)
	round:everyone(function(body)
		round:resize(body, 0.35)
	end)
end

return TinyPlayers
