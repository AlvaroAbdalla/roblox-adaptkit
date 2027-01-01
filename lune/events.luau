-- Checks every event of the Chaos Pack without Roblox: that it loads, that it
-- says what it is, and that it is listed in the docs. Also checks that the demo's
-- starter event still works. Use: lune run events

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local validate = require("../src/ChaosPack/validate")

local FOLDER = "src/ChaosPack/events"
local STARTER = "demo/events/MyEvent.luau"

-- What an event may use while it loads. The rest exists only inside `run`.
local environment = {
	Enum = roblox.Enum,
	game = {
		GetService = function()
			return {}
		end,
	},
}
for _, name in
	{
		"OverlapParams",
		"PhysicalProperties",
		"Random",
		"Ray",
		"RaycastParams",
		"Region3",
		"TweenInfo",
	}
do
	environment[name] = {
		new = function()
			return {}
		end,
	}
end
for _, name in
	{
		"BrickColor",
		"CFrame",
		"Color3",
		"ColorSequence",
		"NumberRange",
		"NumberSequence",
		"UDim2",
		"Vector2",
		"Vector3",
	}
do
	environment[name] = (roblox :: any)[name]
end

local problems = {}
local docs = fs.readFile("docs/chaos-pack.md")

local function report(path, problem)
	table.insert(problems, `{path} {problem}`)
end

-- Returns the event, or nil after reporting what is wrong with it.
local function load(path)
	local ok, event = pcall(function()
		return luau.load(fs.readFile(path), { debugName = path, environment = environment })()
	end)
	if not ok then
		report(
			path,
			`does not load. Outside run, only make values such as colors and sizes. {event}`
		)
		return nil
	end
	local problem = validate(event)
	if problem then
		report(path, problem)
		return nil
	end
	return event
end

-- What the starter says before someone makes it their own.
local starter = load(STARTER) or {}
local titles = {}
if starter.title then
	titles[starter.title] = "the starter. Give it a title of its own"
end

for _, file in fs.readDir(FOLDER) do
	local path = `{FOLDER}/{file}`
	local name = string.match(file, "^(%u%w+)%.luau$")
	if not name then
		report(path, "should have a name like CoinRain.luau")
		continue
	end

	local event = load(path)
	if not event then
		continue
	end
	if type(event.by) ~= "string" or event.by == "" or event.by == starter.by then
		report(path, "needs by, with your GitHub name, so that you get the credit")
	end
	if titles[event.title] then
		report(path, `has the same title as {titles[event.title]}`)
	end
	titles[event.title] = name
	if not string.find(docs, `| \`{name}\` |`, 1, true) then
		local about = string.match(fs.readFile(path), "^%-%- ([^\r\n]-)%.?[\r\n]")
		report(
			path,
			"is not in the table of events in docs/chaos-pack.md. Add this line, in alphabetical order:\n"
				.. `| \`{name}\` | {about or event.hint} | {event.by} |`
		)
	end
end

for _, problem in problems do
	print(problem)
end
if #problems > 0 then
	process.exit(1)
end
