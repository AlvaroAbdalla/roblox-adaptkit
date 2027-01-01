-- Keeps everyone's points and shows them in the player list.

local Players = game:GetService("Players")

local Points = {}

local function welcome(player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local points = Instance.new("IntValue")
	points.Name = "Points"
	points.Parent = stats
	stats.Parent = player
end

function Points.init()
	Players.PlayerAdded:Connect(welcome)
	for _, player in Players:GetPlayers() do
		welcome(player)
	end
end

function Points.add(player, amount)
	player.leaderstats.Points.Value += amount
end

return Points
