--!strict
-- Adapts code to the way the player is controlling the game right now.
-- Client only.

local env = require("./internal/env")
local watch = require("./internal/watch")

-- "remote" is a gamepad without a thumbstick, such as a TV remote.
export type Kind = "keyboard" | "gamepad" | "touch" | "remote"

export type Choices<T> = {
	keyboard: T?,
	gamepad: T?,
	touch: T?,
	remote: T?,
	default: T?,
}

local KINDS: { [string]: Kind } = {
	KeyboardAndMouse = "keyboard",
	Gamepad = "gamepad",
	Touch = "touch",
	MicroGamepad = "remote",
}

local Input = {}

-- Returns the input the player is mainly using. Inputs that Roblox adds after
-- this version was written are reported as "keyboard".
function Input.current(): Kind
	return KINDS[env.service("UserInputService").PreferredInput.Name] or "keyboard"
end

-- Returns the choice for the current input. "remote" falls back to `gamepad`,
-- and anything still missing falls back to `default`.
function Input.pick<T>(choices: Choices<T>): T
	local kind = Input.current()
	local all = choices :: any

	local choice = all[kind]
	if choice == nil and kind == "remote" then
		choice = all.gamepad
	end
	if choice == nil then
		choice = all.default
	end
	if choice == nil then
		error(`Input.pick needs a "{kind}" or "default" choice`, 2)
	end
	return choice
end

-- Calls `callback` now and whenever the player switches input.
-- Returns a function that stops watching.
function Input.observe(callback: (Kind) -> ()): () -> ()
	return watch(env.service("UserInputService"), "PreferredInput", Input.current, callback)
end

return Input
