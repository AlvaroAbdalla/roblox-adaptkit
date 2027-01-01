--!strict
-- Respects the comfort settings the player chose in the Roblox menu.
-- Client only. Text size is not here because Roblox applies it to text itself.

local env = require("./internal/env")
local watch = require("./internal/watch")

local Comfort = {}

-- Returns true if the player asked for less motion.
function Comfort.reducedMotion(): boolean
	return env.service("GuiService").ReducedMotionEnabled
end

-- Calls `callback` now and whenever the reduced motion setting changes.
-- Returns a function that stops watching.
function Comfort.observeReducedMotion(callback: (boolean) -> ()): () -> ()
	return watch(env.service("GuiService"), "ReducedMotionEnabled", Comfort.reducedMotion, callback)
end

-- Returns `info` unchanged, or an instant version of it if the player asked for
-- less motion. The tween still runs, so its Completed event still fires.
function Comfort.tweenInfo(info: TweenInfo): TweenInfo
	if Comfort.reducedMotion() then
		return env.instantTween(info)
	end
	return info
end

-- Returns the background transparency to use in place of `designed`. It gets
-- more opaque when the player asks for more solid backgrounds.
function Comfort.transparency(designed: number): number
	return designed * env.service("GuiService").PreferredTransparency
end

-- Keeps an object's BackgroundTransparency matched to the player's setting,
-- treating its value at the time of the call as the designed one.
-- Stops by itself when the object is destroyed. The returned function stops
-- early and restores the designed value.
function Comfort.bindTransparency(object: GuiObject): () -> ()
	local designed = object.BackgroundTransparency
	local active = true
	local destroyConnection: any = nil

	local unwatch = watch(env.service("GuiService"), "PreferredTransparency", function()
		return Comfort.transparency(designed)
	end, function(transparency)
		object.BackgroundTransparency = transparency
	end)

	local function stop()
		if active then
			active = false
			unwatch()
			destroyConnection:Disconnect()
			object.BackgroundTransparency = designed
		end
	end

	destroyConnection = object.Destroying:Connect(stop)
	return stop
end

return Comfort
