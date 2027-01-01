--!strict
-- Starts the ModuleScripts of a game in an order you can read.

local env = require("./internal/env")

export type Step = {
	name: string,
	-- Names of the modules that have to be ready first.
	after: { string }?,
}

export type Running = {
	-- Returns a module by name.
	get: (name: string) -> any,
	-- The names in the order they were started.
	order: { string },
	-- Returns that order as text, for printing.
	describe: () -> string,
}

-- Seconds a module may take to get ready before a warning says so.
local SLOW = 5

local App = {}

-- Returns the names in an order that puts every module after the ones it needs.
-- Modules that do not depend on each other are sorted by name.
function App.order(steps: { Step }): { string }
	local byName: { [string]: Step } = {}
	local names: { string } = {}
	for _, step in steps do
		if byName[step.name] then
			error(`Two modules are called "{step.name}". Give each one its own name.`, 0)
		end
		byName[step.name] = step
		table.insert(names, step.name)
	end
	table.sort(names)

	local order: { string } = {}
	local visited: { [string]: "started" | "done" } = {}
	local trail: { string } = {}

	local function visit(name: string)
		if visited[name] == "done" then
			return
		end
		table.insert(trail, name)
		if visited[name] == "started" then
			local first = table.find(trail, name) or 1
			error(`Modules are waiting for each other: {table.concat(trail, " -> ", first)}`, 0)
		end
		visited[name] = "started"

		local after = table.clone(byName[name].after or {})
		table.sort(after)
		for _, other in after do
			if not byName[other] then
				local all = table.concat(names, ", ")
				error(`{name} is after "{other}", but there is no such module. There is: {all}`, 0)
			end
			visit(other)
		end

		table.remove(trail)
		visited[name] = "done"
		table.insert(order, name)
	end

	for _, name in names do
		visit(name)
	end
	return order
end

local function collect(container: any, found: { any })
	for _, child in container:GetChildren() do
		if child:IsA("ModuleScript") then
			table.insert(found, child)
		elseif child:IsA("Folder") then
			collect(child, found)
		end
	end
end

-- Reads a field of a module, which may also be a function or another value.
local function field(module: any, name: string): any
	if type(module) ~= "table" then
		return nil
	end
	-- Some tables, such as a group of routes, throw for a name they do not know.
	local ok, value = pcall(function()
		return module[name]
	end)
	return if ok then value else nil
end

-- Runs one part of the start-up, warns if it is slow, and names it if it fails.
local function run(label: string, callback: () -> ())
	local warning = env.delay(SLOW, function()
		env.warn(`{label} has taken {SLOW} seconds so far. The rest of the game is waiting.`)
	end)
	local ok, err = (xpcall :: any)(callback, function(message)
		return `{message}\n{debug.traceback()}`
	end)
	env.cancel(warning)
	if not ok then
		error(`{label} failed: {err}`, 0)
	end
end

-- Loads every ModuleScript in `container` and in its Folders, then starts them:
-- first `init` of each module, one at a time and in order, then `start` of each
-- module, all at once. Both are optional. Yields until every `init` is done.
--
-- A module says what it needs with `after`, a list of module names.
-- ModuleScripts inside other ModuleScripts are left alone.
function App.start(container: Instance): Running
	local scripts: { any } = {}
	collect(container, scripts)

	local modules: { [string]: any } = {}
	local steps: { Step } = {}
	for _, script in scripts do
		local name = script.Name
		run(`Loading {name}`, function()
			modules[name] = env.require(script)
		end)
		table.insert(steps, { name = name, after = field(modules[name], "after") })
	end

	local order = App.order(steps)
	for _, name in order do
		local init = field(modules[name], "init")
		if init then
			run(`{name}.init`, function()
				(init :: any)(modules[name])
			end)
		end
	end
	for _, name in order do
		local start = field(modules[name], "start")
		if start then
			env.spawn(start :: any, modules[name])
		end
	end

	local running = { order = order }

	function running.get(name: string): any
		if modules[name] == nil then
			error(`There is no module called "{name}"`, 2)
		end
		return modules[name]
	end

	function running.describe(): string
		local lines = {}
		for index, name in order do
			local after = field(modules[name], "after")
			local reason = if after and #after > 0
				then ` (after {table.concat(after, ", ")})`
				else ""
			table.insert(lines, `{index}. {name}{reason}`)
		end
		return table.concat(lines, "\n")
	end

	return running
end

return App
