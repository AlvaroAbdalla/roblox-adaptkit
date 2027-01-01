--!strict
-- ChaosPack: surprise events for any game. Coins rain, lava rises, everyone
-- shrinks, and afterwards the game is back to how it was.

local Round = require("@self/Round")
local Routes = require("./Routes")
local env = require("./internal/env")
local validate = require("@self/validate")

export type Body = Round.Body

export type Options = {
	-- Seconds between two events after `start`. 60 by default.
	every: number?,
	-- Seconds in which players vote between three events. Leave out for no votes.
	vote: number?,
	-- Use these events and no others.
	only: { string }?,
	-- Use all events except these.
	without: { string }?,
	-- A Folder with your own events.
	extra: Instance?,
	-- Multiplies the damage of events. 0 makes them harmless.
	damage: number?,
	-- Called when a player scores, for example by catching a coin.
	onPoints: ((player: Player, amount: number) -> ())?,
}

local CHOICES = 3

local ChaosPack = {}

local function routes(): any
	return Routes.new("ChaosPack", {
		started = { from = "server", args = { "string", "string", "number" } },
		told = { from = "server", args = { "string" } },
		ended = { from = "server" },
		voting = { from = "server", args = { "table", "number" } },
		choose = { from = "client", args = { Routes.between(1, CHOICES) } },
		now = { from = "client", answers = true, every = 1 },
	})
end

local function loadEvents(options: Options, containers: { any }): { [string]: any }
	local events: { [string]: any } = {}
	for _, container in containers do
		for _, script in container:GetChildren() do
			if script:IsA("ModuleScript") then
				local event = env.require(script)
				local problem = validate(event)
				if problem then
					error(`The event {script.Name} {problem}`, 0)
				end
				-- A game's own event replaces one of the same name.
				events[script.Name] = event
			end
		end
	end

	for _, list in { options.only or {}, options.without or {} } do
		for _, name in list do
			if not events[name] then
				error(`There is no event called "{name}"`, 0)
			end
		end
	end
	for name in events do
		if
			(options.only and not table.find(options.only, name))
			or (options.without and table.find(options.without, name))
		then
			events[name] = nil
		end
	end
	return events
end

-- Counts the players who are done loading.
local function countPlaying(): number
	local playing = 0
	for _, player in env.service("Players"):GetPlayers() do
		if env.isPlaying(player) then
			playing += 1
		end
	end
	return playing
end

local Chaos = {}
Chaos.__index = Chaos

-- Gets ChaosPack ready. Call it once, on the server.
function ChaosPack.new(options: Options?): any
	local settings: any = options or {}
	if not env.isServer() then
		error("ChaosPack.new only works on the server. Clients call ChaosPack.show().", 2)
	end

	local containers = { env.chaosEvents() }
	if settings.extra then
		table.insert(containers, settings.extra)
	end

	local chaos: any = setmetatable({
		_settings = settings,
		_events = loadEvents(settings, containers),
		_routes = routes(),
		_random = env.random(),
		_round = nil,
		_loop = nil,
		_last = nil,
		_ballot = nil,
	}, Chaos)

	chaos._routes.choose:handle(function(player, choice)
		if chaos._ballot then
			chaos._ballot[player] = choice
		end
	end)
	chaos._routes.now:handle(function()
		return chaos:now()
	end)
	return chaos
end

-- Shows what is happening and lets players vote. Call it once, on the client.
-- Returns a function that stops.
function ChaosPack.show(): () -> ()
	if env.isServer() then
		error("ChaosPack.show only works on the client", 2)
	end
	-- Loaded here, because the server has no use for it.
	local Banner = require("@self/Banner")
	return Banner.show(routes())
end

-- Returns the names of the events, sorted.
function Chaos.names(self: any): { string }
	local names = {}
	for name in self._events do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

-- Returns an event's title and hint, for a menu.
function Chaos.describe(self: any, name: string): (string, string)
	local event = self._events[name]
	if not event then
		error(`There is no event called "{name}"`, 2)
	end
	return event.title, event.hint
end

-- Returns the title, the hint and the seconds left of the event that is running,
-- or nothing.
function Chaos.now(self: any): (string?, string?, number?)
	if not self._round then
		return nil, nil, nil
	end
	local event = self._events[self._last]
	return event.title, event.hint, math.max(self._ends - env.clock(), 0)
end

-- Runs one event and waits until it is over. Returns whether it ran, and why not
-- if it did not.
function Chaos.run(self: any, name: string): (boolean, string?)
	local event = self._events[name]
	if not event then
		error(`There is no event called "{name}". There is: {table.concat(self:names(), ", ")}`, 2)
	end
	if self._round then
		return false, "another event is running"
	end
	local needed = event.players or 1
	if needed > 1 and countPlaying() < needed then
		return false, `it needs {needed} players`
	end

	local round = Round.new(name, {
		seconds = event.seconds,
		damage = self._settings.damage,
		onPoints = self._settings.onPoints,
		onTell = function(text, player)
			if player then
				self._routes.told:send(player, text)
			else
				self._routes.told:sendAll(text)
			end
		end,
	})
	self._round = round
	self._last = name
	self._ends = env.clock() + event.seconds
	local caller: thread? = nil
	-- Added first, so it runs last: the next event can start once all is undone.
	round:onEnd(function()
		self._round = nil
		self._routes.ended:sendAll()
		-- Deferred, so that the round is closed before the caller continues.
		env.delay(0, function()
			if caller and coroutine.status(caller) == "suspended" then
				env.spawn(caller :: any)
			end
		end)
	end)
	self._routes.started:sendAll(event.title, event.hint, event.seconds)

	local failure: any = nil
	round:spawn(function()
		local ok, err = (xpcall :: any)(event.run, debug.traceback, round)
		if not ok then
			failure = err
			env.warn(`The event {name} failed and was undone: {failure}`)
			round:finish()
		end
	end)
	env.delay(event.seconds, function()
		round:finish()
	end)

	if self._round == round then
		caller = coroutine.running()
		coroutine.yield()
	end

	if failure then
		return false, failure
	end
	return true, nil
end

-- Picks up to `count` different events that suit the number of players, and
-- leaves out the one that ran last if there are others.
function Chaos._pick(self: any, count: number): { string }
	local playing = countPlaying()
	local names = {}
	for _, name in self:names() do
		if playing >= (self._events[name].players or 1) then
			table.insert(names, name)
		end
	end
	local last = table.find(names, self._last)
	if last and #names > 1 then
		table.remove(names, last)
	end

	local picked = {}
	while #picked < count and #names > 0 do
		table.insert(picked, table.remove(names, self._random:NextInteger(1, #names)) :: string)
	end
	return picked
end

-- Lets players vote between the events and returns the winner.
function Chaos._decide(self: any, names: { string }, seconds: number): string
	local cards = {}
	for index, name in names do
		cards[index] = { title = self._events[name].title, hint = self._events[name].hint }
	end

	local ballot: { [any]: number } = {}
	self._ballot = ballot
	self._routes.voting:sendAll(cards, seconds)
	env.wait(seconds)
	-- After a stop and a start, there can be a newer one.
	if self._ballot == ballot then
		self._ballot = nil
	end

	local counts = table.create(#names, 0)
	for _, choice in ballot do
		-- There can be fewer choices than cards, and 1.5 is not a choice either.
		if counts[choice] then
			counts[choice] += 1
		end
	end
	-- The names are in a random order, so the first of a tie is a fair pick.
	local best = 1
	for index, votes in counts do
		if votes > counts[best] then
			best = index
		end
	end
	return names[best]
end

-- Runs a random event every so often until `stop`.
function Chaos.start(self: any)
	if self._loop then
		return
	end
	local loop = {}
	self._loop = loop

	-- Waits for an event that was run by hand, and returns whether to go on.
	local function isClear(): boolean
		while self._round and self._loop == loop do
			env.wait(0.5)
		end
		return self._loop == loop
	end

	env.spawn(function()
		while true do
			env.wait(self._settings.every or 60)
			if not isClear() then
				return
			end

			local vote = self._settings.vote
			local names = self:_pick(if vote then CHOICES else 1)
			if #names == 0 then
				continue
			end
			local name = if vote and #names > 1 then self:_decide(names, vote) else names[1]
			if not isClear() then
				return
			end
			self:run(name)
		end
	end)
end

-- Stops the random events, and ends the one that is running.
function Chaos.stop(self: any)
	self._loop = nil
	self._ballot = nil
	if self._round then
		self._round:finish()
	end
end

return ChaosPack
