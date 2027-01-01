--!strict
-- Adapts interfaces to the size of the player's screen. Client only.

local env = require("./internal/env")
local watch = require("./internal/watch")

export type Size = "small" | "medium" | "large"

export type Choices<T> = {
	small: T?,
	medium: T?,
	large: T?,
	default: T?,
}

export type ScaleOptions = {
	-- The screen size, in pixels, that the interface was designed for.
	reference: Vector2?,
	min: number?,
	max: number?,
}

local SIZES: { [string]: Size } = {
	Small = "small",
	Medium = "medium",
	Large = "large",
}

local DEFAULT_WIDTH = 1920
local DEFAULT_HEIGHT = 1080
local DEFAULT_MIN = 0.5
local DEFAULT_MAX = 2

-- Returns the width, height, min and max to use, or errors in the code that
-- called the public function.
local function resolve(options: ScaleOptions?): (number, number, number, number)
	local settings: ScaleOptions = options or {}
	local reference = settings.reference
	local width = if reference then reference.X else DEFAULT_WIDTH
	local height = if reference then reference.Y else DEFAULT_HEIGHT
	local min = settings.min or math.min(DEFAULT_MIN, settings.max or DEFAULT_MIN)
	local max = settings.max or math.max(DEFAULT_MAX, min)

	if width <= 0 or height <= 0 then
		error("Screen scale reference must be larger than zero", 3)
	end
	if min > max then
		error("Screen scale min must not be larger than max", 3)
	end
	return width, height, min, max
end

local Screen = {}

-- Returns Roblox's own category for the screen: phones and tablets are usually
-- "small", monitors "medium" and TVs "large".
function Screen.current(): Size
	return SIZES[env.service("GuiService").ViewportDisplaySize.Name] or "medium"
end

-- Returns the choice for the current screen size, or `default`.
function Screen.pick<T>(choices: Choices<T>): T
	local size = Screen.current()
	local all = choices :: any

	local choice = all[size]
	if choice == nil then
		choice = all.default
	end
	if choice == nil then
		error(`Screen.pick needs a "{size}" or "default" choice`, 2)
	end
	return choice
end

-- Calls `callback` now and whenever the size category changes.
-- Returns a function that stops watching.
function Screen.observe(callback: (Size) -> ()): () -> ()
	return watch(env.service("GuiService"), "ViewportDisplaySize", Screen.current, callback)
end

-- Returns how much to scale an interface so that one designed for `reference`
-- fits in `viewport`, kept between `min` and `max`.
function Screen.scaleFor(viewport: Vector2, options: ScaleOptions?): number
	local width, height, min, max = resolve(options)
	return math.clamp(math.min(viewport.X / width, viewport.Y / height), min, max)
end

-- Keeps a UIScale matched to the screen, including when the camera is replaced.
-- Stops by itself when the UIScale is destroyed, or when the returned function
-- is called.
function Screen.bindScale(uiScale: UIScale, options: ScaleOptions?): () -> ()
	resolve(options)

	local active = true
	local viewportConnection: any = nil

	local function followCamera()
		if viewportConnection then
			viewportConnection:Disconnect()
			viewportConnection = nil
		end

		local camera = env.camera()
		if not camera then
			return
		end

		local function update()
			if active then
				uiScale.Scale = Screen.scaleFor(camera.ViewportSize, options)
			end
		end

		viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
		update()
	end

	followCamera()
	local cameraConnection =
		env.service("Workspace"):GetPropertyChangedSignal("CurrentCamera"):Connect(followCamera)
	local destroyConnection: any = nil

	local function stop()
		if not active then
			return
		end
		active = false
		cameraConnection:Disconnect()
		destroyConnection:Disconnect()
		if viewportConnection then
			viewportConnection:Disconnect()
		end
	end

	destroyConnection = uiScale.Destroying:Connect(stop)
	return stop
end

return Screen
