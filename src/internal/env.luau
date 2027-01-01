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

function env.require(module): any
	return (require :: any)(module)
end

function env.warn(message: string)
	warn(message)
end

function env.typeof(value: any): string
	return typeof(value)
end

function env.isServer(): boolean
	return game:GetService("RunService"):IsServer()
end

function env.isStudio(): boolean
	return game:GetService("RunService"):IsStudio()
end

function env.random(): any
	return Random.new()
end

function env.randomNumber(min: number?, max: number?): number
	local rng = env.random()
	if min ~= nil and max ~= nil then
		return rng:NextNumber(min, max)
	end
	return rng:NextNumber()
end


function env.create(className: string, name: string, parent: any): any
	local instance = Instance.new(className)
	instance.Name = name
	instance.Parent = parent
	return instance
end

function env.chaosEvents(): any
	return script.Parent.Parent.ChaosPack.events
end

-- Whether the player has loaded in, rather than still waiting or watching an ad.
function env.isPlaying(player: any): boolean
	return player.Presence == Enum.PlayerPresence.Connected
end

-- Returns a place on the ground within `distance` of `position`, under the same
-- roof if there is one. Falls back to the height of `position`.
function env.groundNear(
	position: Vector3,
	distance: number,
	random: Random,
	ignore: { any },
	above: number
): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	-- Nobody can stand on an invisible zone that players walk through.
	params.RespectCanCollide = true

	local roof = workspace:Raycast(position, Vector3.yAxis * 40, params)
	local height = if roof then roof.Distance - 1 else 40
	local angle = random:NextNumber(0, 2 * math.pi)
	-- The square root spreads the places evenly instead of crowding the middle.
	local away = math.sqrt(random:NextNumber()) * distance
	local top = position + Vector3.new(math.cos(angle) * away, height, math.sin(angle) * away)
	local hit = workspace:Raycast(top, Vector3.yAxis * -300, params)
	local ground = if hit then hit.Position else Vector3.new(top.X, position.Y, top.Z)
	if above == 0 then
		return ground
	end
	local ceiling = workspace:Raycast(ground, Vector3.yAxis * (above + 4), params)
	return ground + Vector3.yAxis * (if ceiling then math.max(ceiling.Distance - 4, 1) else above)
end

-- Returns where players come in, for when nobody is there to ask.
function env.spawnPoint(): Vector3
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	return if spawn then spawn.Position else Vector3.yAxis * 5
end

-- Returns whether a character is close enough to touch `part`, with some room
-- for delay. Exploiters can claim to touch things on the other side of the map.
function env.isNear(root: BasePart, part: BasePart): boolean
	return (root.Position - part.Position).Magnitude <= part.Size.Magnitude / 2 + 20
end

function env.camera(): any
	return workspace.CurrentCamera
end

function env.instantTween(info: any): any
	-- Reverses is kept so that the tween still ends where it would have.
	return TweenInfo.new(0, info.EasingStyle, info.EasingDirection, 0, info.Reverses, 0)
end

return env
