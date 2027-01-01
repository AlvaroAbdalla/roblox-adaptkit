--!strict
-- Shows the event that is running, and the vote for the next one. Client only.
-- Like the events, this talks to the engine directly and is tested in Studio.

local Comfort = require("../Comfort")
local Input = require("../Input")
local Screen = require("../Screen")

-- Drawn like the scoreboard of a sports broadcast: flat, square and mostly black
-- and white. Red means one thing only, that time is almost up.
local INK = Color3.fromRGB(17, 18, 20)
local PAPER = Color3.fromRGB(246, 247, 248)
local EDGE = Color3.fromRGB(222, 225, 229)
local QUIET = Color3.fromRGB(84, 88, 95)
local QUIET_ON_INK = Color3.fromRGB(190, 194, 201)
local HURRY = Color3.fromRGB(214, 40, 24)
local HURRY_SECONDS = 5
local SPACE_LEFT = 16
local SPACE_RIGHT = 22

local HEADING = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.Bold)
local TEXT = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium)

local KEYS = {
	{ Enum.KeyCode.One, Enum.KeyCode.DPadLeft },
	{ Enum.KeyCode.Two, Enum.KeyCode.DPadUp },
	{ Enum.KeyCode.Three, Enum.KeyCode.DPadRight },
}

local function make(className: string, properties: { [string]: any }, parent: Instance?): any
	local instance: any = Instance.new(className :: any)
	for name, value in properties do
		instance[name] = value
	end
	instance.Parent = parent
	return instance
end

local function label(size: number, font: Font, properties: { [string]: any }, parent: Instance): any
	local text = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = font,
		TextColor3 = INK,
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, nil)
	for name, value in properties do
		text[name] = value
	end
	text.Parent = parent
	return text
end

-- Keeps white on a white wall, or black on a black one, visible.
local function outline(parent: Instance)
	make("UIStroke", { Color = INK, Thickness = 1, Transparency = 0.8 }, parent)
end

local Banner = {}

function Banner.show(routes: any): () -> ()
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")
	local player = game:GetService("Players").LocalPlayer
	local cleanups: { () -> () } = {}
	local function onStop(cleanup: () -> ())
		cleanups[#cleanups + 1] = cleanup
	end

	local gui = make("ScreenGui", {
		Name = "ChaosPack",
		ResetOnSpawn = false,
		DisplayOrder = 50,
		IgnoreGuiInset = false,
	}, player:WaitForChild("PlayerGui"))
	onStop(function()
		gui:Destroy()
	end)

	local stack = make("Frame", {
		Name = "Stack",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 12),
		Size = UDim2.new(1, 0, 1, -12),
	}, gui)
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, stack)

	-- The scoreboard: the seconds left, then the title and what to do. It is as
	-- wide as its text, and opens downwards.
	local opened = UDim2.fromOffset(0, 72)
	local closed = UDim2.fromOffset(0, 0)
	local panel = make("Frame", {
		Name = "Panel",
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = PAPER,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Size = closed,
		Visible = false,
	}, stack)
	outline(panel)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, panel)
	local panelScale = make("UIScale", {}, panel)
	Screen.bindScale(panelScale, { min = 0.7, max = 1.6 })
	local clock = label(34, HEADING, {
		Name = "Seconds",
		BackgroundColor3 = INK,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(72, 72),
		TextColor3 = PAPER,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, panel)
	local words = make("Frame", {
		Name = "Words",
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 72),
	}, panel)
	make(
		"UIPadding",
		{ PaddingLeft = UDim.new(0, SPACE_LEFT), PaddingRight = UDim.new(0, SPACE_RIGHT) },
		words
	)
	local room = make("UISizeConstraint", {}, words)
	local title = label(26, HEADING, {
		Name = "Title",
		AutomaticSize = Enum.AutomaticSize.X,
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.fromOffset(0, 30),
	}, words)
	local hint = label(18, TEXT, {
		Name = "Hint",
		AutomaticSize = Enum.AutomaticSize.X,
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.fromOffset(0, 20),
		TextColor3 = QUIET,
	}, words)

	local turn = 0

	-- Shows whole seconds until `ends`, unless something else opens or closes.
	local function count(ends: number)
		local counting = turn
		task.spawn(function()
			while turn == counting and gui.Parent do
				local left = math.max(math.ceil(ends - os.clock()), 0)
				clock.Text = tostring(left)
				clock.BackgroundColor3 = if left <= HURRY_SECONDS then HURRY else INK
				if left == 0 then
					return
				end
				task.wait(ends - os.clock() - (left - 1))
			end
		end)
	end

	local function open(titleText: string, hintText: string, seconds: number)
		turn += 1
		title.Text = titleText
		hint.Text = hintText
		room.MinSize = Vector2.zero
		panel.Size = closed
		panel.Visible = true
		TweenService:Create(
			panel,
			Comfort.tweenInfo(TweenInfo.new(0.35, Enum.EasingStyle.Quint)),
			{ Size = opened }
		):Play()
		count(os.clock() + seconds)
	end

	local function close()
		turn += 1
		local closing = turn
		local tween = TweenService:Create(
			panel,
			Comfort.tweenInfo(TweenInfo.new(0.2, Enum.EasingStyle.Quad)),
			{ Size = closed }
		)
		tween.Completed:Once(function()
			if turn == closing then
				panel.Visible = false
			end
		end)
		tween:Play()
	end

	-- The ballot: one strip with a part for each choice. Clicking, tapping, 1 2 3
	-- and the D-pad all work.
	local ballot = make("Frame", {
		Name = "Ballot",
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = EDGE,
		BorderSizePixel = 0,
		LayoutOrder = 1,
		Visible = false,
	}, stack)
	outline(ballot)
	local ballotLayout = make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		-- Long texts make all three parts taller.
		ItemLineAlignment = Enum.ItemLineAlignment.Stretch,
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, ballot)
	local ballotScale = make("UIScale", {}, ballot)
	local unbind: (() -> ())? = nil
	local function fit()
		if unbind then
			unbind()
		end
		-- A phone held upright has no room for three parts side by side.
		local narrow = stack.AbsoluteSize.X < 560
		ballotLayout.FillDirection = if narrow
			then Enum.FillDirection.Vertical
			else Enum.FillDirection.Horizontal
		local options = Screen.pick({
			small = { reference = Vector2.new(if narrow then 280 else 760, 430), max = 0.9 },
			default = { min = 0.7, max = 1.6 },
		})
		unbind = Screen.bindScale(ballotScale, options)
	end
	-- Roblox may only know the kind of screen a moment after the player joins.
	onStop(Screen.observe(fit))
	stack:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	local context = make("InputContext", { Name = "ChaosPackVote", Enabled = false }, gui)
	local buttons: { any } = {}
	local chosen = 0
	local function paint()
		for index, button in buttons do
			local picked = index == chosen
			button.BackgroundColor3 = if picked then INK else PAPER
			button.Words.Title.TextColor3 = if picked then PAPER else INK
			button.Words.Hint.TextColor3 = if picked then QUIET_ON_INK else QUIET
			button.Key.TextColor3 = if picked then PAPER else INK
			button.Key.Icon.ImageColor3 = if picked then PAPER else INK
		end
	end

	for index, keys in KEYS do
		local button = make("TextButton", {
			Name = `Choice{index}`,
			AutoButtonColor = true,
			AutomaticSize = Enum.AutomaticSize.Y,
			BorderSizePixel = 0,
			LayoutOrder = index,
			Size = UDim2.fromOffset(240, 76),
			Text = "",
		}, ballot)
		local keyLabel = label(26, HEADING, {
			Name = "Key",
			Position = UDim2.fromOffset(0, 10),
			Size = UDim2.fromOffset(50, 32),
			Text = tostring(index),
			TextXAlignment = Enum.TextXAlignment.Center,
		}, button)
		make("ImageLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = UserInputService:GetImageForKeyCode(keys[2]),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(32, 32),
		}, keyLabel)
		local column = make("Frame", {
			Name = "Words",
			AnchorPoint = Vector2.new(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -12, 0, 0),
			Size = UDim2.new(1, -60, 0, 0),
		}, button)
		make("UIListLayout", {
			Padding = UDim.new(0, 3),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, column)
		make("UIPadding", { PaddingBottom = UDim.new(0, 14), PaddingTop = UDim.new(0, 16) }, column)
		for order, line in { { "Title", 18, HEADING }, { "Hint", 16, TEXT } } do
			label(line[2] :: any, line[3] :: any, {
				Name = line[1],
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = order,
				Size = UDim2.fromScale(1, 0),
				TextWrapped = true,
			}, column)
		end

		local action =
			make("InputAction", { Name = `Vote{index}`, Type = Enum.InputActionType.Bool }, context)
		for _, key in keys do
			make("InputBinding", { KeyCode = key }, action)
		end
		make("InputBinding", { UIButton = button }, action)
		action.Pressed:Connect(function()
			chosen = index
			paint()
			routes.choose:send(index)
		end)
		buttons[index] = button
	end

	local function setVoting(voting: boolean)
		ballot.Visible = voting
		context.Enabled = voting
	end

	local function howToVote(): string
		return Input.pick({
			gamepad = "Vote with the D-pad",
			touch = "Tap one to vote",
			default = "Press 1, 2 or 3 to vote",
		})
	end

	onStop(Input.observe(function(kind)
		for _, button in buttons do
			-- There is nothing to press on a touchscreen but the choice itself.
			button.Key.Visible = kind ~= "touch"
			button.Words.Size = UDim2.new(1, if kind == "touch" then -28 else -60, 0, 0)
			local dpad = kind == "gamepad" or kind == "remote"
			button.Key.TextTransparency = if dpad then 1 else 0
			button.Key.Icon.Visible = dpad
		end
		if ballot.Visible then
			hint.Text = howToVote()
		end
	end))

	onStop(routes.voting:listen(function(choices, seconds)
		for index, button in buttons do
			local choice = choices[index]
			button.Visible = choice ~= nil
			if choice then
				button.Words.Title.Text = choice.title
				button.Words.Hint.Text = choice.hint
			end
		end
		chosen = 0
		paint()
		open("What happens next?", howToVote(), seconds)
		setVoting(true)
		-- In case the server stops before it starts an event.
		local voting = turn
		task.delay(seconds + 2, function()
			if turn == voting then
				setVoting(false)
				close()
			end
		end)
	end))
	onStop(routes.started:listen(function(titleText, hintText, seconds)
		setVoting(false)
		open(titleText, hintText, seconds)
	end))
	onStop(routes.told:listen(function(text)
		-- Never narrower than it was, or it would jump about as the text changes.
		-- Roblox adds the padding to the smallest size, so it is left out here.
		local width = words.AbsoluteSize.X / panelScale.Scale - SPACE_LEFT - SPACE_RIGHT
		room.MinSize = Vector2.new(width, 0)
		hint.Text = text
	end))
	onStop(routes.ended:listen(close))

	-- Someone who joins during an event has missed the message that it started.
	local before = turn
	task.spawn(function()
		local ok, titleText, hintText, seconds = routes.now:ask()
		if ok and titleText and turn == before and gui.Parent then
			open(titleText, hintText, seconds)
		end
	end)

	return function()
		for _, cleanup in cleanups do
			cleanup()
		end
		table.clear(cleanups)
	end
end

return Banner
