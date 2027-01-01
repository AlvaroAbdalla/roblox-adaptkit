-- Everyone runs more than twice as fast and leaves a colorful trail.

local SpeedRush = {
	title = "Speed rush",
	hint = "Run!",
	seconds = 20,
	by = "AlvaroAbdalla",
}

function SpeedRush.run(round)
	round:everyone(function(body)
		round:set(body.humanoid, "WalkSpeed", body.humanoid.WalkSpeed * 2.4)

		local top = Instance.new("Attachment")
		top.Position = Vector3.yAxis
		round:add(top, body.root)
		local bottom = Instance.new("Attachment")
		bottom.Position = -Vector3.yAxis
		round:add(bottom, body.root)

		local hue = round.random:NextNumber()
		local trail = Instance.new("Trail")
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Color =
			ColorSequence.new(Color3.fromHSV(hue, 0.8, 1), Color3.fromHSV((hue + 0.3) % 1, 0.8, 1))
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.LightEmission = 0.6
		trail.Lifetime = 0.7
		round:add(trail, body.root)
	end)
end

return SpeedRush
