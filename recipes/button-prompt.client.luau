-- Recipe: Show a prompt that matches the player's controls
-- Use when: a button, door or item needs "Press E", "Press X" or "Tap"
-- Put in: StarterPlayerScripts, as a LocalScript
-- Tried on: Studio, as a PC and a simulated iPhone

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AdaptKit = require(ReplicatedStorage:WaitForChild("AdaptKit"))

local gui = Instance.new("ScreenGui")
gui.Name = "AdaptivePrompt"
gui.ResetOnSpawn = false

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 1)
label.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
label.BackgroundTransparency = 0.4
label.FontFace = Font.fromEnum(Enum.Font.BuilderSansMedium)
label.Position = UDim2.fromScale(0.5, 1.2)
label.Size = UDim2.fromOffset(360, 72)
label.TextColor3 = Color3.new(1, 1, 1)
label.TextSize = 32
label.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = label

local scale = Instance.new("UIScale")
scale.Parent = label

AdaptKit.Screen.bindScale(scale, { min = 0.6, max = 1.5 })
AdaptKit.Comfort.bindTransparency(label)
AdaptKit.Input.observe(function()
	label.Text = AdaptKit.Input.pick({
		keyboard = "Press E to open",
		gamepad = "Press X to open",
		touch = "Tap to open",
	})
end)

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local slide = AdaptKit.Comfort.tweenInfo(TweenInfo.new(0.5, Enum.EasingStyle.Quad))
TweenService:Create(label, slide, { Position = UDim2.fromScale(0.5, 0.9) }):Play()
