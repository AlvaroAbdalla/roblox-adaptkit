--!strict
-- Moves your own effects up and down in quality to keep the game smooth.

local env = require("./internal/env")

export type Options<T> = {
	-- Settings from cheapest to best. Any type of value works.
	levels: { T },
	-- Index of the level to start at. Defaults to the best one.
	start: number?,
	-- Go down a level when frames per second stay below this. Default 40.
	lowerBelow: number?,
	-- Go up a level when frames per second average this or more, without
	-- stutter below `lowerBelow`. Default 55.
	raiseAbove: number?,
	-- Seconds of slow frames before going down. Default 2.
	lowerAfter: number?,
	-- Seconds of fast frames before going up. Default 10.
	raiseAfter: number?,
}

-- A longer frame than this is a loading hitch or a paused window, which says
-- nothing about how heavy the effects are.
local IGNORED_FRAME = 0.5
-- Frames are judged in groups this many seconds long.
local WINDOW = 1
-- Stutter is judged on the slowest tenth of the frames in a group.
local PERCENTILE = 0.9
-- Going up waits twice as long each time the last rise was quickly undone.
local MAX_PATIENCE = 8

local Quality = {}
Quality.__index = Quality

export type Quality<T> = {
	get: (self: Quality<T>) -> (T, number),
	set: (self: Quality<T>, index: number) -> (),
	observe: (self: Quality<T>, callback: (T, number) -> ()) -> () -> (),
	step: (self: Quality<T>, deltaTime: number) -> (),
	start: (self: Quality<T>) -> (),
	stop: (self: Quality<T>) -> (),
}

function Quality.new<T>(options: Options<T>): Quality<T>
	local count = #options.levels
	local start = options.start or count
	local lowerBelow = options.lowerBelow or 40
	local raiseAbove = options.raiseAbove or 55

	if count < 2 then
		error("Quality needs at least two levels", 2)
	end
	if start < 1 or start > count or start % 1 ~= 0 then
		error(`Quality start must be a whole number from 1 to {count}`, 2)
	end
	if lowerBelow <= 0 or raiseAbove <= lowerBelow then
		error("Quality raiseAbove must be larger than lowerBelow, and both above zero", 2)
	end

	local self = setmetatable({
		_levels = options.levels,
		_index = start,
		_lowerBelow = lowerBelow,
		_raiseAbove = raiseAbove,
		_lowerAfter = options.lowerAfter or 2,
		_raiseAfter = options.raiseAfter or 10,
		_patience = 1,
		-- Seconds left in which going down means the last rise was too much.
		_trial = 0,
		_frames = {},
		_elapsed = 0,
		_slowFor = 0,
		_fastFor = 0,
		_observers = {},
		_connection = nil,
	}, Quality)

	return (self :: any) :: Quality<T>
end

-- Returns the current level and its index.
function Quality.get(self: any)
	return self._levels[self._index], self._index
end

-- Jumps to a level, for example from a settings menu. Call `stop` first if it
-- should stay there.
function Quality.set(self: any, index: number)
	if self._levels[index] == nil then
		error(`Quality has no level {index}`, 2)
	end

	self._slowFor = 0
	self._fastFor = 0
	self._elapsed = 0
	table.clear(self._frames)

	if index == self._index then
		return
	end
	self._index = index
	for _, observer in table.clone(self._observers) do
		-- An observer may have set another level, which has then been announced.
		if self._index ~= index then
			break
		end
		-- An observer may also have stopped one that comes after it.
		if table.find(self._observers, observer) then
			env.spawn(observer, self._levels[index], index)
		end
	end
end

-- Calls `callback` with the level and its index now and on every change.
-- Returns a function that stops watching.
function Quality.observe(self: any, callback: any): () -> ()
	-- A wrapper, so that observing twice with one function works.
	local function observer(...)
		callback(...)
	end
	table.insert(self._observers, observer)
	env.spawn(callback, self:get())

	return function()
		local position = table.find(self._observers, observer)
		if position then
			table.remove(self._observers, position)
		end
	end
end

-- Records one frame. `start` calls this for you.
function Quality.step(self: any, deltaTime: number)
	if deltaTime <= 0 or deltaTime > IGNORED_FRAME then
		return
	end

	table.insert(self._frames, deltaTime)
	self._elapsed += deltaTime
	if self._elapsed < WINDOW then
		return
	end

	local frames = self._frames
	table.sort(frames)
	local elapsed = self._elapsed
	local average = #frames / elapsed
	local slowest = 1 / frames[math.ceil(#frames * PERCENTILE)]
	table.clear(frames)
	self._elapsed = 0

	-- Going up uses the average, because the slowest frames on a screen that
	-- stops at 60 rarely reach 55 even when everything is fine.
	local slow = slowest < self._lowerBelow
	local fast = not slow and average >= self._raiseAbove
	self._slowFor = if slow then self._slowFor + elapsed else 0
	self._fastFor = if fast then self._fastFor + elapsed else 0
	self._trial = math.max(0, self._trial - elapsed)

	if slow and self._slowFor >= self._lowerAfter and self._index > 1 then
		if self._trial > 0 then
			self._patience = math.min(self._patience * 2, MAX_PATIENCE)
		end
		self._trial = 0
		self:set(self._index - 1)
	elseif fast and self._fastFor >= self._raiseAfter * self._patience then
		if self._index < #self._levels then
			self._trial = self._raiseAfter + self._lowerAfter
			self:set(self._index + 1)
		else
			-- The best level held up, so forget earlier failures.
			self._patience = 1
		end
	end
end

-- Starts measuring frames. Client only.
function Quality.start(self: any)
	if not self._connection then
		-- Frames from before a stop say nothing about now.
		self._slowFor = 0
		self._fastFor = 0
		self._elapsed = 0
		table.clear(self._frames)
		self._connection = env.service("RunService").PreRender:Connect(function(deltaTime)
			self:step(deltaTime)
		end)
	end
end

-- Stops measuring frames and stays at the current level.
function Quality.stop(self: any)
	if self._connection then
		self._connection:Disconnect()
		self._connection = nil
	end
end

return Quality
