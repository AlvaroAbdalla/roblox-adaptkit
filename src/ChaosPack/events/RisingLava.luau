-- Lava rises from the ground. Platforms come up with it: climb or burn.

local TweenService = game:GetService("TweenService")

local RisingLava = {
	title = "Rising lava",
	hint = "Climb onto a platform!",
	seconds = 30,
	by = "AlvaroAbdalla",
}

local WIDTH = 500
local HEIGHT = 9
local DAMAGE = 10

-- Finds a place where someone can stand on top of a platform.
local function findRoom(round, height)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	for _ = 1, 8 do
		local ground = round:spot(45)
		local up = Vector3.yAxis * (height + 7)
		if not workspace:Blockcast(CFrame.new(ground), Vector3.new(9, 1, 9), up, params) then
			return ground
		end
	end
	return nil
end

local function raisePlatform(round)
	local size = Vector3.new(9, round.random:NextInteger(HEIGHT + 2, HEIGHT + 7), 9)
	local ground = findRoom(round, size.Y)
	if not ground then
		return false
	end
	local platform = Instance.new("Part")
	platform.Name = "Platform"
	platform.Size = size
	platform.Color = Color3.fromRGB(120, 124, 140)
	platform.Material = Enum.Material.Slate
	platform.Anchored = true
	platform.Position = ground - Vector3.yAxis * size.Y / 2
	round:add(platform)

	-- A ladder on two sides, because the tops are too high to jump to.
	for _, side in { -1, 1 } do
		local ladder = Instance.new("TrussPart")
		ladder.Size = Vector3.new(2, math.ceil(size.Y / 2) * 2, 2)
		ladder.Anchored = true
		ladder.Color = Color3.fromRGB(255, 196, 61)
		ladder.Position = ground + Vector3.new(side * 5.5, -size.Y / 2, 0)
		round:add(ladder)
		TweenService
			:Create(
				ladder,
				TweenInfo.new(3),
				{ Position = ladder.Position + Vector3.yAxis * size.Y }
			)
			:Play()
	end
	TweenService
		:Create(platform, TweenInfo.new(3), { Position = ground + Vector3.yAxis * size.Y / 2 })
		:Play()
	return true
end

-- Returns everyone who is not falling out of the map right now.
local function findClimbers(round)
	local climbers = {}
	for _, body in round:living() do
		if body.root.AssemblyLinearVelocity.Y > -60 then
			table.insert(climbers, body)
		end
	end
	return climbers
end

function RisingLava.run(round)
	local living = findClimbers(round)
	while #living == 0 do
		task.wait(0.5)
		living = findClimbers(round)
	end
	-- Only for those who were here at the start, because a place to respawn can be
	-- under the lava.
	local climbers = {}
	local lowest = math.huge
	for _, body in living do
		climbers[body.character] = true
		lowest = math.min(lowest, body.root.Position.Y)
	end
	local platforms = 0
	for _ = 1, math.clamp(#living * 3, 6, 24) do
		if raisePlatform(round) then
			platforms += 1
		end
	end
	if platforms == 0 then
		-- Under a low roof there is nowhere to go, and that would not be fair.
		round:finish()
		return
	end

	local middle = living[1].root.Position
	local lava = Instance.new("Part")
	lava.Name = "Lava"
	lava.Size = Vector3.new(WIDTH, 2, WIDTH)
	lava.Color = Color3.fromRGB(255, 90, 20)
	lava.Material = Enum.Material.CrackedLava
	lava.Anchored = true
	lava.CanCollide = false
	lava.CanQuery = false
	lava.CanTouch = false
	lava.Position = Vector3.new(middle.X, lowest - 8, middle.Z)
	round:add(lava)

	-- Time to find a platform, then up, and down again at the end.
	local rise = TweenInfo.new(
		(round.seconds - 8) / 2,
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.Out,
		0,
		true
	)
	round:after(5, function()
		TweenService:Create(lava, rise, { Position = lava.Position + Vector3.yAxis * (HEIGHT + 4) })
			:Play()
	end)

	round:every(0.5, function()
		local surface = lava.Position.Y + lava.Size.Y / 2
		for _, body in round:living() do
			local offset = body.root.Position - lava.Position
			local feet = body.root.Position.Y - body.root.Size.Y / 2 - body.humanoid.HipHeight
			if
				climbers[body.character]
				and feet < surface - 0.3
				and math.max(math.abs(offset.X), math.abs(offset.Z)) < WIDTH / 2
			then
				round:hurt(body, DAMAGE)
			end
		end
	end)
end

return RisingLava
