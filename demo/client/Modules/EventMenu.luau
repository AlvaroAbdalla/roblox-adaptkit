-- A list of every event. Press one to start it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdaptKit = require(ReplicatedStorage:WaitForChild("AdaptKit"))
local DemoRoutes = require(ReplicatedStorage:WaitForChild("DemoRoutes"))

local EventMenu = { after = { "Banner" } }

local function button(text, order, parent)
	local new = Instance.new("TextButton")
	new.BackgroundColor3 = Color3.fromRGB(58, 46, 110)
	new.Font = Enum.Font.FredokaOne
	new.LayoutOrder = order
	new.Size = UDim2.new(1, 0, 0, 36)
	new.Text = text
	new.TextColor3 = Color3.new(1, 1, 1)
	new.TextSize = 18
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = new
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
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.BackgroundTransparency = 1
	panel.Position = UDim2.new(0, 12, 0.5, 0)
	panel.Size = UDim2.fromOffset(180, 440)
	panel.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	AdaptKit.Screen.bindScale(scale, { min = 0.5, max = 1.4 })

	local toggle = button("Events", 0, panel)
	toggle.BackgroundColor3 = Color3.fromRGB(255, 92, 138)

	local list = Instance.new("ScrollingFrame")
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.Position = UDim2.fromOffset(0, 44)
	list.ScrollBarThickness = 4
	list.Size = UDim2.new(1, 0, 1, -44)
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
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

	-- There is no room for an open list next to the controls of a phone.
	AdaptKit.Screen.observe(function(size)
		list.Visible = size ~= "small"
	end)
	toggle.Activated:Connect(function()
		list.Visible = not list.Visible
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return EventMenu
