--!strict
-- Spreads heavy work out so it does not freeze the game.

local env = require("./internal/env")

export type IntervalOptions = {
	-- Update every frame up to this distance, in studs.
	near: number,
	-- Update at the slowest rate from this distance on, in studs.
	far: number,
	-- Seconds between updates at `far` and beyond.
	slowest: number,
}

local DEFAULT_BUDGET = 0.002

local Work = {}

-- Calls `callback` for every item, waiting for the next frame each time it has
-- used `budget` seconds (0.002 by default). Yields until all items are done.
-- Return false from `callback` to stop early. Returns how many items ran.
-- It works on a copy of the list, so the list can change while it waits.
function Work.spread<T>(items: { T }, callback: (T, number) -> ...boolean?, budget: number?): number
	local limit = budget or DEFAULT_BUDGET
	local started = env.clock()
	local done = 0

	for index, item in table.clone(items) do
		if env.clock() - started >= limit then
			env.wait()
			started = env.clock()
		end
		done += 1
		if callback(item, index) == false then
			break
		end
	end
	return done
end

-- Returns how many seconds to leave between updates of something `distance`
-- studs away: 0 up close, rising evenly to `slowest` far away.
function Work.interval(distance: number, options: IntervalOptions): number
	if options.far <= options.near then
		error("Work.interval far must be larger than near", 2)
	end
	local progress = (distance - options.near) / (options.far - options.near)
	return math.clamp(progress, 0, 1) * options.slowest
end

return Work
