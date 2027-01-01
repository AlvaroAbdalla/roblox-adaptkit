-- Recipe: Create hundreds of parts without freezing the game
-- Use when: building a map, a forest or a crowd while people are playing
-- Put in: ServerScriptService, as a Script
-- Tried on: Studio, as a PC

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdaptKit = require(ReplicatedStorage:WaitForChild("AdaptKit"))

local COUNT = 1000
local AREA = 400

local folder = Instance.new("Folder")
folder.Name = "Rocks"
folder.Parent = workspace

local positions = table.create(COUNT)
local random = Random.new(1)
for index = 1, COUNT do
	positions[index] =
		Vector3.new(random:NextNumber(-AREA, AREA), 1, random:NextNumber(-AREA, AREA))
end

-- Yields until every rock exists, but lets the game carry on in between.
AdaptKit.Work.spread(positions, function(position)
	local rock = Instance.new("Part")
	rock.Anchored = true
	rock.Color = Color3.fromRGB(110, 112, 118)
	rock.Material = Enum.Material.Slate
	rock.Position = position
	rock.Size = Vector3.new(3, 2, 3)
	rock.Parent = folder
end)
