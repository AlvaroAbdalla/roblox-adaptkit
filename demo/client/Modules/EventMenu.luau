-- A list of every event. Press one to start it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdaptKit = require(ReplicatedStorage:WaitForChild("AdaptKit"))
local DemoRoutes = require(ReplicatedStorage:WaitForChild("DemoRoutes"))

local EventMenu = { after = { "Banner" } }

local INK = Color3.fromRGB(17, 18, 20)
local PAPER = Color3.fromRGB(246, 247, 248)
local EDGE = Color3.fromRGB(222, 225, 229)
local HEADING = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.Bold)
local TEXT = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium)

local function button(text, order, parent)
	local new = Instance.new("TextButton")
	new.BackgroundColor3 = PAPER
	new.BorderSizePixel = 0
	new.FontFace = TEXT
	new.LayoutOrder = order
	new.Size = UDim2.new(1, 0, 0, 34)
	new.Text = text
	new.TextColor3 = INK
	new.TextSize = 18
	new.TextXAlignment = Enum.TextXAlignment.Left
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.Parent = new
	new.Parent = parent
	return new
end

function EventMenu.start()
	local ok, events = DemoRoutes.listEvents:ask()
	if not ok then
		warn(`The list of events did not arrive: {events}`)
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "EventMenu"
	gui.ResetOnSpawn = false

	local panel = Instance.new("Frame")
	panel.BackgroundTransparency = 1
	panel.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	AdaptKit.Screen.bindScale(scale, { min = 0.5, max = 1.4 })

	local toggle = button("Events", 0, panel)
	toggle.BackgroundColor3 = INK
	toggle.FontFace = HEADING
	toggle.Size = UDim2.new(1, 0, 0, 40)
	toggle.TextColor3 = PAPER

	local list = Instance.new("ScrollingFrame")
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.BackgroundColor3 = EDGE
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.Position = UDim2.fromOffset(0, 40)
	list.ScrollBarThickness = 0
	list.Size = UDim2.new(1, 0, 1, -40)
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 1)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	for index, event in events do
		button(event.title, index, list).Activated:Connect(function()
			DemoRoutes.playEvent:send(event.name)
		end)
	end

	local notices = 0
	DemoRoutes.notPlayed:listen(function(reason)
		notices += 1
		local notice = notices
		-- The reason for a broken event is long, and is in the Output window too.
		toggle.Text = if #reason <= 30 then reason else "It broke. See the Output."
		toggle.TextSize = 14
		task.delay(3, function()
			if notices == notice then
				toggle.Text = "Events"
				toggle.TextSize = 18
			end
		end)
	end)

	-- A phone has no room for an open list, or for a button under the votes.
	AdaptKit.Screen.observe(function(size)
		local small = size == "small"
		list.Visible = not small
		panel.AnchorPoint = Vector2.new(0, if small then 0 else 0.5)
		panel.Position = UDim2.new(0, 12, if small then 0.46 else 0.5, 0)
		panel.Size = UDim2.fromOffset(190, if small then 320 else 39 + 35 * #events)
	end)
	toggle.Activated:Connect(function()
		list.Visible = not list.Visible
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return EventMenu
