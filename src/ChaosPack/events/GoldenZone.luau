-- A beam of golden light scores points for whoever stands in it. It moves.

local GoldenZone = {
	title = "Golden zone",
	hint = "Stand in the light!",
	seconds = 30,
	by = "AlvaroAbdalla",
}

local RADIUS = 9
local HEIGHT = 120

function GoldenZone.run(round)
	local beam = Instance.new("Part")
	beam.Name = "GoldenZone"
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(HEIGHT, RADIUS * 2, RADIUS * 2)
	beam.Color = Color3.fromRGB(255, 196, 61)
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.7
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false

	local center = Vector3.zero
	round:every(7.5, function()
		center = round:spot(50)
		-- A cylinder points sideways, so it is turned upright.
		beam.CFrame = CFrame.new(center + Vector3.yAxis * HEIGHT / 2)
			* CFrame.Angles(0, 0, math.pi / 2)
		round:add(beam)
	end)

	round:every(1, function()
		for _, body in round:living() do
			local offset = body.root.Position - center
			if
				Vector2.new(offset.X, offset.Z).Magnitude <= RADIUS
				and math.abs(offset.Y) < HEIGHT
			then
				round:points(body, 1)
			end
		end
	end)
end

return GoldenZone
