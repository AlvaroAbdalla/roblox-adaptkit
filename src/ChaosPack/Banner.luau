--!strict
-- Shows the event that is running, and the vote for the next one. Client only.
-- Like the events, this talks to the engine directly and is tested in Studio.

local Comfort = require("../Comfort")
local Input = require("../Input")
local Screen = require("../Screen")

local INK = Color3.fromRGB(255, 255, 255)
local PANEL = Color3.fromRGB(24, 20, 44)
local CARD = Color3.fromRGB(58, 46, 110)
local CHOSEN = Color3.fromRGB(255, 92, 138)
local BAR = Color3.fromRGB(255, 196, 61)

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

local function label(
	size: number,
	font: Enum.Font,
	properties: { [string]: any },
	parent: Instance
): any
	local text = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = font,
		TextColor3 = INK,
		TextSize = size,
		TextWrapped = true,
	}, nil)
	for name, value in properties do
		text[name] = value
	end
	text.Parent = parent
	return text
end

local Banner = {}

function Banner.show(routes: any): () -> ()
	local TweenService = game:GetService("TweenService")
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

	-- One panel at the top: the title, what to do, and how much time is left.
	local shown = UDim2.new(0.5, 0, 0, 12)
	local hidden = UDim2.new(0.5, 0, 0, -140)
	local panel = make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = PANEL,
		BackgroundTransparency = 0.1,
		ClipsDescendants = true,
		Position = hidden,
		Size = UDim2.fromOffset(440, 96),
		Visible = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, panel)
	Screen.bindScale(make("UIScale", {}, panel), { min = 0.7, max = 1.6 })
	Comfort.bindTransparency(panel)
	local title = label(
		34,
		Enum.Font.FredokaOne,
		{ Name = "Title", Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 38) },
		panel
	)
	local hint = label(
		20,
		Enum.Font.GothamMedium,
		{ Name = "Hint", Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -24, 0, 26) },
		panel
	)
	local bar = make("Frame", {
		Name = "Time",
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = BAR,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 8),
	}, panel)

	local countdown: Tween? = nil
	local turn = 0

	local function open(titleText: string, hintText: string, seconds: number)
		turn += 1
		title.Text = titleText
		hint.Text = hintText
		panel.Visible = true
		TweenService:Create(
			panel,
			Comfort.tweenInfo(TweenInfo.new(0.4, Enum.EasingStyle.Back)),
			{ Position = shown }
		):Play()

		if countdown then
			countdown:Cancel()
		end
		bar.Size = UDim2.new(1, 0, 0, 8)
		-- Kept under reduced motion, because it says how much time is left.
		local timer = TweenService:Create(
			bar,
			TweenInfo.new(seconds, Enum.EasingStyle.Linear),
			{ Size = UDim2.fromOffset(0, 8) }
		)
		countdown = timer
		timer:Play()
	end

	local function close()
		turn += 1
		local closing = turn
		local tween =
			TweenService:Create(panel, Comfort.tweenInfo(TweenInfo.new(0.3)), { Position = hidden })
		tween.Completed:Once(function()
			if turn == closing then
				panel.Visible = false
			end
		end)
		tween:Play()
	end

	-- Three cards to vote with. Clicking, tapping, 1 2 3 and the D-pad all work.
	local cards = make("Frame", {
		Name = "Cards",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 0, 124),
		Size = UDim2.fromOffset(660, 110),
		Visible = false,
	}, gui)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, cards)
	Screen.bindScale(make("UIScale", {}, cards), { min = 0.55, max = 1.6 })

	local context = make("InputContext", { Name = "ChaosPackVote", Enabled = false }, gui)
	local buttons: { any } = {}
	for index, keys in KEYS do
		local button = make("TextButton", {
			Name = `Card{index}`,
			AutoButtonColor = true,
			BackgroundColor3 = CARD,
			LayoutOrder = index,
			Size = UDim2.fromOffset(208, 110),
			Text = "",
		}, cards)
		make("UICorner", { CornerRadius = UDim.new(0, 16) }, button)
		label(
			22,
			Enum.Font.FredokaOne,
			{ Name = "Title", Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 28) },
			button
		)
		label(
			15,
			Enum.Font.GothamMedium,
			{ Name = "Hint", Position = UDim2.fromOffset(8, 38), Size = UDim2.new(1, -16, 0, 38) },
			button
		)
		label(16, Enum.Font.GothamBold, {
			Name = "Key",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 8, 1, -6),
			Size = UDim2.new(1, -16, 0, 22),
			TextColor3 = BAR,
		}, button)

		local action =
			make("InputAction", { Name = `Vote{index}`, Type = Enum.InputActionType.Bool }, context)
		for _, key in keys do
			make("InputBinding", { KeyCode = key }, action)
		end
		make("InputBinding", { UIButton = button }, action)
		action.Pressed:Connect(function()
			for other, otherButton in buttons do
				otherButton.BackgroundColor3 = if other == index then CHOSEN else CARD
				otherButton.Key.TextColor3 = if other == index then INK else BAR
			end
			routes.choose:send(index)
		end)
		buttons[index] = button
	end

	onStop(Input.observe(function()
		local names = Input.pick({
			keyboard = { "Press 1", "Press 2", "Press 3" },
			gamepad = { "D-pad left", "D-pad up", "D-pad right" },
			touch = { "Tap", "Tap", "Tap" },
			default = { "Press 1", "Press 2", "Press 3" },
		})
		for index, button in buttons do
			button.Key.Text = names[index]
		end
	end))

	local function setVoting(voting: boolean)
		cards.Visible = voting
		context.Enabled = voting
	end

	onStop(routes.voting:listen(function(choices, seconds)
		for index, button in buttons do
			local choice = choices[index]
			button.Visible = choice ~= nil
			button.BackgroundColor3 = CARD
			button.Key.TextColor3 = BAR
			if choice then
				button.Title.Text = choice.title
				button.Hint.Text = choice.hint
			end
		end
		open("What happens next?", "Vote now", seconds)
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
