--!strict
-- What an event gets to work with while it runs. Whatever an event does through
-- its round is undone when the round ends, even if the event fails halfway.

local env = require("../internal/env")

-- A living player. Events get these instead of looking for the parts themselves.
export type Body = {
	player: Player,
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
}

export type Settings = {
	seconds: number,
	-- Multiplies the damage that events do.
	damage: number?,
	onPoints: ((player: Player, amount: number) -> ())?,
	-- Shows text to one player, or to everyone.
	onTell: ((text: string, player: Player?) -> ())?,
}

local Round = {}
Round.__index = Round

function Round.new(name: string, settings: Settings): any
	return setmetatable({
		-- How long the round lasts, in seconds.
		seconds = settings.seconds,
		random = env.random(),
		folder = env.create("Folder", `ChaosPack {name}`, env.service("Workspace")),
		ended = false,
		_name = name,
		_damage = settings.damage or 1,
		_onPoints = settings.onPoints,
		_onTell = settings.onTell,
		_undo = {},
		-- Threads that were ending the round themselves, to stop after that.
		_busy = {},
		_closed = false,
		_changes = {},
		_lastSpot = nil,
	}, Round)
end

-- Calls `callback` when the round ends. The last one added runs first.
function Round.onEnd(self: any, callback: () -> ())
	if self.ended then
		callback()
	else
		table.insert(self._undo, callback)
	end
end

local function stop(thread: thread)
	if coroutine.status(thread) == "suspended" then
		env.cancel(thread)
	end
end

-- Runs `callback` in its own thread, which stops when the round ends.
function Round.spawn(self: any, callback: (...any) -> (), ...: any)
	if self.ended then
		return
	end
	local thread = env.spawn(callback, ...)
	if self._closed then
		stop(thread)
	elseif self.ended then
		-- It is ending the round right now, so it has to be left to do that.
		table.insert(self._busy, thread)
	else
		self:onEnd(function()
			if coroutine.status(thread) == "suspended" then
				env.cancel(thread)
			else
				table.insert(self._busy, thread)
			end
		end)
	end
end

-- Runs `callback` once, `seconds` from now, unless the round ends first.
function Round.after(self: any, seconds: number, callback: () -> ())
	env.delay(seconds, function()
		if not self.ended then
			callback()
		end
	end)
end

-- Runs `callback` now and every `seconds` until the round ends.
function Round.every(self: any, seconds: number, callback: () -> ())
	self:spawn(function()
		while not self.ended do
			callback()
			env.wait(seconds)
		end
	end)
end

-- Puts something in the world until the round ends, and returns it. `parent` is
-- the round's own folder by default.
function Round.add(self: any, instance: any, parent: any?): any
	if self.ended then
		instance:Destroy()
		return instance
	end
	instance.Parent = parent or self.folder
	if parent then
		self:onEnd(function()
			instance:Destroy()
		end)
	end
	return instance
end

-- Changes a property until the round ends.
function Round.set(self: any, instance: any, property: string, value: any)
	if self.ended then
		return
	end
	self._changes[instance] = self._changes[instance] or {}
	local change = self._changes[instance][property]
	if not change then
		change = { before = instance[property] }
		self._changes[instance][property] = change
		self:onEnd(function()
			-- If the game changed it in the meantime, the game's value stays.
			if instance[property] == change.now then
				instance[property] = change.before
			end
		end)
	end
	instance[property] = value
	-- Read back, because Roblox may round or limit what was set.
	change.now = instance[property]
end

-- Multiplies the size of a character until the round ends.
function Round.resize(self: any, body: Body, factor: number)
	if self.ended then
		return
	end
	local character: any = body.character
	local before = character:GetScale()
	-- Scaling changes a tool in hand, but not one in the backpack. Someone who
	-- switches tools in between would be left with a huge or a tiny one.
	local function scaleTo(scale: number)
		body.humanoid:UnequipTools()
		character:ScaleTo(scale)
	end
	scaleTo(before * factor)
	self:onEnd(function()
		if character.Parent then
			scaleTo(before)
		end
	end)
end

-- Connects to an event until the round ends.
function Round.connect(self: any, signal: any, callback: (...any) -> ())
	local connection = signal:Connect(function(...)
		if not self.ended then
			callback(...)
		end
	end)
	self:onEnd(function()
		connection:Disconnect()
	end)
end

local function findBody(player: any, character: any): Body?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 and env.isPlaying(player) then
		return { player = player, character = character, humanoid = humanoid, root = root }
	end
	return nil
end

-- Returns everyone who is alive right now.
function Round.living(_self: any): { Body }
	local living = {}
	for _, player in env.service("Players"):GetPlayers() do
		local body = findBody(player, player.Character)
		if body then
			table.insert(living, body)
		end
	end
	return living
end

-- Calls `callback` for everyone who is alive now, and for everyone who spawns
-- before the round ends.
function Round.everyone(self: any, callback: (body: Body) -> ())
	local function meet(player: any, character: any)
		self:spawn(function()
			character:WaitForChild("Humanoid", 10)
			character:WaitForChild("HumanoidRootPart", 10)
			while not env.isPlaying(player) do
				env.wait(0.5)
			end
			local body = findBody(player, character)
			-- Someone who respawned while loading gets a call for the new body only.
			if body and player.Character == character then
				callback(body)
			end
		end)
	end

	local function welcome(player: any)
		self:connect(player.CharacterAdded, function(character)
			meet(player, character)
		end)
		if player.Character then
			meet(player, player.Character)
		end
	end

	local players = env.service("Players")
	self:connect(players.PlayerAdded, welcome)
	for _, player in players:GetPlayers() do
		welcome(player)
	end
end

-- Calls `callback` when a living player touches `part`, at most once every
-- `seconds` for each player.
function Round.touched(self: any, part: any, seconds: number, callback: (body: Body) -> ())
	local last: { [any]: number } = {}
	self:connect(part.Touched, function(hit)
		for _, body in self:living() do
			if hit:IsDescendantOf(body.character) then
				if not env.isNear(body.root, part) then
					return
				end
				local now = env.clock()
				if not last[body.player] or now - last[body.player] >= seconds then
					last[body.player] = now
					callback(body)
				end
				return
			end
		end
	end)
end

-- Returns a place on the ground within `distance` studs of a random player, or
-- `above` studs over it. Under a low ceiling, it is less.
function Round.spot(self: any, distance: number?, above: number?): Vector3
	local living = self:living()
	local ignore: { any } = { self.folder }
	for _, body in living do
		table.insert(ignore, body.character)
	end
	if #living > 0 then
		self._lastSpot = living[self.random:NextInteger(1, #living)].root.Position
	end
	-- With nobody alive, things keep happening where the last player was.
	local center = self._lastSpot or env.spawnPoint()
	return env.groundNear(center, distance or 40, self.random, ignore, above or 0)
end

-- Hurts someone, as much as the game allows. A ForceField protects them.
function Round.hurt(self: any, body: Body, amount: number)
	if not self.ended and self._damage > 0 then
		body.humanoid:TakeDamage(amount * self._damage)
	end
end

-- Tells the game that a player scored.
function Round.points(self: any, body: Body, amount: number)
	if not self.ended and self._onPoints then
		env.spawn(self._onPoints, body.player, amount)
	end
end

-- Replaces the hint on the banner, for one player or for everyone.
function Round.tell(self: any, text: string, body: Body?)
	local onTell: any = self._onTell
	if not self.ended and onTell then
		onTell(text, if body then body.player else nil)
	end
end

-- Ends the round and puts everything back. Safe to call twice.
function Round.finish(self: any)
	if self.ended then
		return
	end
	self.ended = true
	for index = #self._undo, 1, -1 do
		-- One thing that cannot be undone must not keep the rest from it.
		local ok, err = pcall(self._undo[index])
		if not ok then
			env.warn(`ChaosPack could not undo a part of {self._name}: {err}`)
		end
	end
	self.folder:Destroy()
	self._closed = true
	for _, thread in self._busy do
		env.delay(0, function()
			stop(thread)
		end)
	end
	table.clear(self._undo)
	table.clear(self._changes)
end

return Round
