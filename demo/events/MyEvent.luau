-- Boxes drop near players. Touch one to score.

-- This is yours to change. Press Play and choose "My event" in the menu to see it.
-- docs/chaos-pack.md on GitHub lists everything that `round` can do.

local MyEvent = {
	title = "My event", -- up to 24 letters
	hint = "Grab the boxes!", -- up to 48 letters
	seconds = 20, -- 5 to 60
	by = "YourGitHubName",
}

function MyEvent.run(round)
	-- Every 2 seconds, a box drops near one of the players.
	round:every(2, function()
		local box = Instance.new("Part")
		box.Size = Vector3.one * 4
		box.Color = Color3.fromRGB(255, 92, 138)
		box.Material = Enum.Material.SmoothPlastic
		box.Position = round:spot(30, 40) -- at most 30 studs away, 40 studs up
		round:add(box)

		-- Whoever touches it first scores.
		local taken = false
		round:touched(box, 0, function(body)
			if not taken then
				taken = true
				box:Destroy()
				round:points(body, 2)
				round:tell("You got one!", body)
			end
		end)
	end)
end

return MyEvent
