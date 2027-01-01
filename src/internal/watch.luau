--!strict

local env = require("./env")

-- Calls `callback` with the current value, then again each time it changes.
-- Returns a function that stops watching.

local function watch<T>(instance: any, property: string, read: () -> T, callback: (T) -> ()): () -> ()
	local active = true
	local last = read()

	local connection = instance:GetPropertyChangedSignal(property):Connect(function()
		local value = read()
		if active and value ~= last then
			last = value
			callback(value)
		end
	end)

	-- Spawned, so that an error or a wait in the callback cannot keep the caller
	-- from getting its stop function.
	env.spawn(callback, last)

	return function()
		if active then
			active = false
			connection:Disconnect()
		end
	end
end

return watch
