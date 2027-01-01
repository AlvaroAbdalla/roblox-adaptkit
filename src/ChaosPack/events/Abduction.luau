-- A flying saucer hunts for players, lifts them up in its beam and drops them.

local Abduction = {
	title = "Abduction",
	hint = "Outrun the flying saucer!",
	seconds = 30,
	by = "AlvaroAbdalla",
}

local HEIGHT = 45
local REACH = 9
local GLOW = Color3.fromRGB(120, 255, 170)

local function weld(part, to)
	local constraint = Instance.new("WeldConstraint")
	constraint.Part0 = to
	constraint.Part1 = part
	constraint.Parent = part
end

local function buildSaucer(round, position)
	local model = Instance.new("Model")
	model.Name = "Saucer"

	local function part(name, shape, size, color, material, offset)
		local piece = Instance.new("Part")
		piece.Name = name
		piece.Shape = shape
		piece.Size = size
		piece.Color = color
		piece.Material = material
		piece.CanCollide = false
		piece.CanQuery = false
		piece.CanTouch = false
		piece.Massless = name ~= "Hull"
		piece.CFrame = CFrame.new(position) * offset
		piece.Parent = model
		return piece
	end

	local flat = CFrame.Angles(0, 0, math.pi / 2)
	local metal = Color3.fromRGB(170, 176, 196)
	local hull = part(
		"Hull",
		Enum.PartType.Cylinder,
		Vector3.new(2, 24, 24),
		metal,
		Enum.Material.Metal,
		flat
	)
	local dome = part(
		"Dome",
		Enum.PartType.Ball,
		Vector3.one * 11,
		GLOW,
		Enum.Material.Glass,
		CFrame.new(0, 1.5, 0)
	)
	dome.Transparency = 0.3
	weld(dome, hull)
	for index = 1, 8 do
		local angle = index / 8 * 2 * math.pi
		local lamp = part(
			"Lamp",
			Enum.PartType.Ball,
			Vector3.one * 1.8,
			GLOW,
			Enum.Material.Neon,
			CFrame.new(math.cos(angle) * 11.5, 0, math.sin(angle) * 11.5)
		)
		weld(lamp, hull)
	end
	local ray = part(
		"Ray",
		Enum.PartType.Cylinder,
		Vector3.new(HEIGHT, REACH * 2, REACH * 2),
		GLOW,
		Enum.Material.Neon,
		CFrame.new(0, -HEIGHT / 2, 0) * flat
	)
	ray.Transparency = 0.8
	ray.CastShadow = false
	weld(ray, hull)
	model.PrimaryPart = hull

	-- Moved by constraints, so that it flies smoothly on every screen.
	local center = Instance.new("Attachment")
	center.Parent = hull
	local mover = Instance.new("AlignPosition")
	mover.Mode = Enum.PositionAlignmentMode.OneAttachment
	mover.Attachment0 = center
	mover.MaxForce = math.huge
	mover.MaxVelocity = 22
	mover.Responsiveness = 15
	mover.Position = position
	mover.Parent = hull
	local level = Instance.new("AlignOrientation")
	level.Mode = Enum.OrientationAlignmentMode.OneAttachment
	level.Attachment0 = center
	level.RigidityEnabled = true
	level.CFrame = flat
	level.Parent = hull

	round:add(model)
	hull:SetNetworkOwner(nil)
	return hull, mover
end

-- How high a player can go: into the saucer, or up to the roof over them.
local function findTop(round, body, hull)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { round.folder, body.character }
	params.RespectCanCollide = true
	local top = hull.Position - Vector3.yAxis * 8
	local roof = workspace:Raycast(body.root.Position, Vector3.yAxis * HEIGHT, params)
	return if roof and roof.Position.Y - 4 < top.Y
		then Vector3.new(top.X, roof.Position.Y - 4, top.Z)
		else top
end

function Abduction.run(round)
	local hull, mover = buildSaucer(round, round:spot(40) + Vector3.yAxis * HEIGHT)
	local lifted = {}

	local function lift(body)
		lifted[body.character] = true
		local hook = Instance.new("Attachment")
		round:add(hook, body.root)
		local pull = Instance.new("AlignPosition")
		pull.Mode = Enum.PositionAlignmentMode.OneAttachment
		pull.Attachment0 = hook
		pull.MaxForce = math.huge
		pull.MaxVelocity = 20
		pull.Responsiveness = 20
		pull.Position = findTop(round, body, hull)
		round:add(pull, body.root)

		round:after(3, function()
			pull:Destroy()
			hook:Destroy()
			-- A head start before it can catch the same player again.
			round:after(5, function()
				lifted[body.character] = nil
			end)
		end)
	end

	round:every(0.2, function()
		local nearest, distance = nil, math.huge
		for _, body in round:living() do
			local offset = body.root.Position - hull.Position
			local away = Vector2.new(offset.X, offset.Z).Magnitude
			if not lifted[body.character] and offset.Y < 0 then
				if away <= REACH and -offset.Y < HEIGHT + 10 then
					lift(body)
				elseif away < distance then
					nearest, distance = body, away
				end
			end
		end
		if nearest then
			mover.Position = nearest.root.Position + Vector3.yAxis * HEIGHT
		end
	end)
end

return Abduction
