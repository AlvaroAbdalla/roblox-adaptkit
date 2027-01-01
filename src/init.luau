--!strict
-- AdaptKit: make Roblox code adapt to each player's device and settings.

local App = require("@self/App")
local Calls = require("@self/Calls")
local Comfort = require("@self/Comfort")
local Input = require("@self/Input")
local Quality = require("@self/Quality")
local Routes = require("@self/Routes")
local Screen = require("@self/Screen")
local Work = require("@self/Work")

export type InputKind = Input.Kind
export type Route = Routes.Route
export type ScreenSize = Screen.Size
export type Quality<T> = Quality.Quality<T>

return {
	App = App,
	Calls = Calls,
	Comfort = Comfort,
	Input = Input,
	Quality = Quality,
	Routes = Routes,
	Screen = Screen,
	Work = Work,
}
