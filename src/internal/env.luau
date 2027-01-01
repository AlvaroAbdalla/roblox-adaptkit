--!nonstrict
-- Every engine call the library makes goes through this table, so tests can
-- replace it with fakes and run outside Roblox. Not part of the public API.

local env = {}

env.clock = os.clock

function env.spawn(work, ...)
	return task.spawn(work, ...)
end

function env.delay(seconds: number, callback)
	return task.delay(seconds, callback)
end

function env.cancel(thread)
	task.cancel(thread)
end

function env.wait(seconds: number?)
	return task.wait(seconds)
end

function env.service(name: string): any
	return game:GetService(name)
end

function env.camera(): any
	return workspace.CurrentCamera
end

function env.instantTween(info: any): any
	-- Reverses is kept so that the tween still ends where it would have.
	return TweenInfo.new(0, info.EasingStyle, info.EasingDirection, 0, info.Reverses, 0)
end

return env
