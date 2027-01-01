-- Recipe: Stop players from using a RemoteEvent too often
-- Use when: clients ask the server to do something, such as use an item
-- Put in: ServerScriptService, as a Script
-- Tried on: Studio, as a PC

-- This limits how often a player can ask. Still check on the server that the
-- player is allowed to do what they asked for.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdaptKit = require(ReplicatedStorage:WaitForChild("AdaptKit"))

local SECONDS_BETWEEN_USES = 0.5

local useItem = Instance.new("RemoteEvent")
useItem.Name = "UseItem"
useItem.Parent = ReplicatedStorage

-- Each player gets their own limit.
local limited: { [Player]: (itemName: unknown) -> () } = {}

useItem.OnServerEvent:Connect(function(player, itemName)
	if not limited[player] then
		limited[player] = AdaptKit.Calls.throttle(SECONDS_BETWEEN_USES, function(requested)
			if type(requested) == "string" and #requested <= 50 then
				print(`{player.Name} uses {requested}`)
			end
		end)
	end
	limited[player](itemName)
end)

Players.PlayerRemoving:Connect(function(player)
	limited[player] = nil
end)
