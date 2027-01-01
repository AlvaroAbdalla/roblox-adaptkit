--!strict
-- Lists everything the client and the server say to each other in one place,
-- and checks it on arrival.

local Calls = require("./Calls")
local env = require("./internal/env")

-- A type name such as "string" or "Vector3", with "?" if it may be left out,
-- "any", or a function that returns whether the value is fine.
export type Check = string | ((value: any) -> boolean)

export type Definition = {
	-- Who sends it.
	from: "client" | "server",
	-- What is sent along, in order.
	args: { Check }?,
	-- Seconds each player has to wait between two messages.
	every: number?,
	-- The client asks and waits for an answer.
	answers: boolean?,
	-- Messages may get lost or arrive out of order, which is faster. For things
	-- that are sent many times a second. Roblox drops those over 1000 bytes.
	unreliable: boolean?,
}

export type Route = {
	-- Server: receive what clients send. Return the answer if there is one.
	handle: (self: Route, callback: (player: Player, ...any) -> ...any) -> (),
	-- Client: send to the server. Server: send to one player.
	send: (self: Route, ...any) -> (),
	-- Server: send to everyone.
	sendAll: (self: Route, ...any) -> (),
	-- Client: ask the server and wait. Returns the same as pcall.
	ask: (self: Route, ...any) -> (boolean, ...any),
	-- Client: receive what the server sends. Returns a function that stops.
	listen: (self: Route, callback: (...any) -> ()) -> () -> (),
}

local FOLDER = "AdaptKitRoutes"
-- Seconds the client waits for a remote to exist, and for an answer.
local PATIENCE = 10

local Routes = {}

-- Returns whether a number, or a part of a vector, is infinite or not a number.
-- Exploiters send these because they pass comparisons the wrong way.
local function isBroken(value: any): boolean
	if value ~= value then
		return true
	end
	local kind = env.typeof(value)
	local amount = if kind == "CFrame" then value.Position else value
	if kind == "number" or kind == "Vector2" or type(amount) == "vector" then
		-- Infinity minus infinity is not a number either.
		return amount - amount ~= amount - amount
	end
	return false
end

-- Returns what is wrong with the arguments, or nil if they are fine.
local function findProblem(checks: { Check }, ...: any): string?
	local count = select("#", ...)
	if count > #checks then
		return `expected at most {#checks} arguments, got {count}`
	end

	for index, check in checks do
		local value = if index <= count then (select(index, ...)) else nil
		if isBroken(value) then
			return `argument {index} is not a usable number`
		elseif type(check) == "function" then
			local ok, fine = pcall(check, value)
			if not ok or not fine then
				return `argument {index} was refused by its check`
			end
		else
			local expected = string.gsub(check, "%?$", "")
			local kind = env.typeof(value)
			if value == nil then
				if expected == check and check ~= "any" then
					return `argument {index} should be {expected}, but it is missing`
				end
			elseif expected ~= "any" and kind ~= expected then
				return `argument {index} should be {expected}, got {kind}`
			end
		end
	end
	return nil
end

local Route = {}
Route.__index = Route

function Route._expect(self: any, side: "client" | "server", from: string, method: string)
	local here = if env.isServer() then "server" else "client"
	if here ~= side then
		error(`{self._name}:{method}() only works on the {side}`, 3)
	elseif self._definition.from ~= from then
		error(`{self._name} is sent by the {self._definition.from}, so {method}() does not fit`, 3)
	end
end

function Route._check(self: any, ...: any)
	local problem = findProblem(self._checks, ...)
	if problem then
		error(`{self._name}: {problem}`, 3)
	end
end

function Route._remote(self: any): any
	if not self._instance then
		local found = env.service("ReplicatedStorage")
		for _, name in { FOLDER, self._group, self._key } do
			found = found and found:WaitForChild(name, PATIENCE)
		end
		if not found then
			error(`{self._name} does not exist. Does the server require the same routes?`, 0)
		end
		self._instance = found
	end
	return self._instance
end

-- Returns whether the player may send another message now.
function Route._allows(self: any, player: any): boolean
	local seconds = self._definition.every
	if not seconds then
		return true
	end
	if not self._limits[player] then
		self._limits[player] = Calls.throttle(seconds, function() end)
	end
	return self._limits[player]()
end

-- Returns why a message should be dropped, or nil.
function Route._refuse(self: any, player: any, ...: any): string?
	if not self:_allows(player) then
		return "too many requests"
	end
	local problem = findProblem(self._checks, ...)
	if problem then
		-- Only in Studio, so that nobody can fill a live game's log.
		if env.isStudio() then
			env.warn(`{self._name} from {player.Name} was dropped: {problem}`)
		end
		return "invalid request"
	end
	return nil
end

function Route.handle(self: any, callback: any)
	self:_expect("server", "client", "handle")
	if self._handled then
		error(`{self._name} already has a handler`, 2)
	end
	self._handled = true

	if self._definition.every then
		env.service("Players").PlayerRemoving:Connect(function(player)
			self._limits[player] = nil
		end)
	end

	if self._definition.answers then
		self:_remote().OnServerInvoke = function(player, ...)
			local refusal = self:_refuse(player, ...)
			if refusal then
				return false, refusal
			end
			local results: any = table.pack(pcall(callback, player, ...))
			if not results[1] then
				-- The client is not told why, because errors can give away secrets.
				env.warn(`{self._name} failed: {results[2]}`)
				return false, "server error"
			end
			return table.unpack(results, 1, results.n)
		end
	else
		self:_remote().OnServerEvent:Connect(function(player, ...)
			if not self:_refuse(player, ...) then
				callback(player, ...)
			end
		end)
	end
end

function Route.send(self: any, ...: any)
	if env.isServer() then
		self:_expect("server", "server", "send")
		local player = ...
		if env.typeof(player) ~= "Instance" then
			error(`{self._name}:send() needs the player first. Use sendAll() for everyone.`, 2)
		end
		self:_check(select(2, ...))
		self:_remote():FireClient(...)
	else
		self:_expect("client", "client", "send")
		if self._definition.answers then
			error(`{self._name} has an answer, so use ask()`, 2)
		end
		self:_check(...)
		self:_remote():FireServer(...)
	end
end

function Route.sendAll(self: any, ...: any)
	self:_expect("server", "server", "sendAll")
	self:_check(...)
	self:_remote():FireAllClients(...)
end

function Route.ask(self: any, ...: any): (boolean, ...any)
	self:_expect("client", "client", "ask")
	if not self._definition.answers then
		error(`{self._name} has no answer. Add answers = true, or use send()`, 2)
	end
	self:_check(...)

	local arguments: any = table.pack(...)
	local results: any = table.pack(Calls.timeout(PATIENCE, function()
		return self:_remote():InvokeServer(table.unpack(arguments, 1, arguments.n))
	end))
	if not results[1] then
		return false, results[2]
	end
	return table.unpack(results, 2, results.n)
end

function Route.listen(self: any, callback: any): () -> ()
	self:_expect("client", "server", "listen")
	local connection = self:_remote().OnClientEvent:Connect(callback)
	return function()
		connection:Disconnect()
	end
end

-- Creates a group of routes. Call it in a ModuleScript in ReplicatedStorage
-- that both the client and the server require.
function Routes.new(group: string, definitions: { [string]: Definition }): { [string]: Route }
	local folder: any = nil
	if env.isServer() then
		local storage = env.service("ReplicatedStorage")
		local all = storage:FindFirstChild(FOLDER) or env.create("Folder", FOLDER, storage)
		if all:FindFirstChild(group) then
			error(`There is already a group of routes called "{group}"`, 2)
		end
		folder = env.create("Folder", group, all)
	end

	local routes: { [string]: any } = {}
	for key, definition in definitions do
		local name = `{group}.{key}`
		if definition.from ~= "client" and definition.from ~= "server" then
			error(`{name} needs from = "client" or from = "server"`, 2)
		elseif definition.answers and (definition.from == "server" or definition.unreliable) then
			error(`{name} cannot have an answer. Only reliable routes from the client can.`, 2)
		elseif definition.every and definition.from == "server" then
			error(`{name} cannot use every, which limits what clients send`, 2)
		end

		local className = if definition.answers
			then "RemoteFunction"
			elseif definition.unreliable then "UnreliableRemoteEvent"
			else "RemoteEvent"

		routes[key] = setmetatable({
			_name = name,
			_group = group,
			_key = key,
			_definition = definition,
			_checks = definition.args or {},
			_limits = {},
			_handled = false,
			_instance = if folder then env.create(className, key, folder) else nil,
		}, Route)
	end

	return setmetatable(routes, {
		__index = function(_, key)
			error(`There is no route called "{key}" in {group}`, 2)
		end,
	}) :: any
end

-- A check for text of at most `longest` bytes.
function Routes.text(longest: number): Check
	return function(value)
		return type(value) == "string" and #value <= longest
	end
end

-- A check for a number from `lowest` to `highest`.
function Routes.between(lowest: number, highest: number): Check
	return function(value)
		return type(value) == "number" and value >= lowest and value <= highest
	end
end

-- A check for one of the given values.
function Routes.oneOf(values: { any }): Check
	return function(value)
		return table.find(values, value) ~= nil
	end
end

return Routes
