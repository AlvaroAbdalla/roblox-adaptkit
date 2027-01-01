-- Builds something to run around on, unless the place already has a map.

local Arena = {}

local SIZE = 240
local COLORS = {
	Color3.fromRGB(255, 92, 138),
	Color3.fromRGB(61, 190, 255),
	Color3.fromRGB(255, 196, 61),
	Color3.fromRGB(150, 110, 255),
}

local function block(folder, size, position, color)
	local part = Instance.new("Part")
	part.Anchored = true
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Position = position
	part.Size = size
	part.TopSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

function Arena.init()
	local folder = Instance.new("Folder")
	folder.Name = "Arena"

	local top = 0
	if not workspace:FindFirstChild("Baseplate") then
		block(
			folder,
			Vector3.new(SIZE, 4, SIZE),
			Vector3.new(0, -2, 0),
			Color3.fromRGB(94, 200, 120)
		)
		local spawn = Instance.new("SpawnLocation")
		spawn.Anchored = true
		spawn.Position = Vector3.new(0, 0.5, 0)
		spawn.Size = Vector3.new(14, 1, 14)
		spawn.Color = Color3.fromRGB(240, 240, 250)
		spawn.Material = Enum.Material.SmoothPlastic
		spawn.Parent = folder
	end

	-- A ring of steps that go up as you walk around it.
	for index = 1, 16 do
		local angle = index / 16 * 2 * math.pi
		local height = index * 1.5
		block(
			folder,
			Vector3.new(14, height, 14),
			Vector3.new(math.cos(angle) * 60, top + height / 2, math.sin(angle) * 60),
			COLORS[index % #COLORS + 1]
		)
	end
	folder.Parent = workspace
end

return Arena
