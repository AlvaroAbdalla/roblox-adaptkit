--!strict
-- AdaptKit: make Roblox code adapt to each player's device and settings.

local Calls = require("@self/Calls")
local Comfort = require("@self/Comfort")
local Input = require("@self/Input")
local Quality = require("@self/Quality")
local Screen = require("@self/Screen")
local Work = require("@self/Work")

export type InputKind = Input.Kind
export type ScreenSize = Screen.Size
export type Quality<T> = Quality.Quality<T>

return {
	Calls = Calls,
	Comfort = Comfort,
	Input = Input,
	Quality = Quality,
	Screen = Screen,
	Work = Work,
}
