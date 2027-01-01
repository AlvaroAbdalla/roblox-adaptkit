-- Checks every event of the Chaos Pack without Roblox: that it loads, that it
-- says what it is, and that it is listed in the docs. Use: lune run events

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local validate = require("../src/ChaosPack/validate")

local FOLDER = "src/ChaosPack/events"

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
local titles = {}
local docs = fs.readFile("docs/chaos-pack.md")

for _, file in fs.readDir(FOLDER) do
	local path = `{FOLDER}/{file}`
	local function report(problem)
		table.insert(problems, `{path} {problem}`)
	end

	local name = string.match(file, "^(%u%w+)%.luau$")
	if not name then
		report("should have a name like CoinRain.luau")
		continue
	end

	local ok, event = pcall(function()
		return luau.load(fs.readFile(path), { debugName = path, environment = environment })()
	end)
	if not ok then
		report(`does not load. Outside run, only make values such as colors and sizes. {event}`)
		continue
	end

	local problem = validate(event)
	if problem then
		report(problem)
		continue
	end
	if type(event.by) ~= "string" or event.by == "" then
		report("needs by, with your GitHub name, so that you get the credit")
	end
	if titles[event.title] then
		report(`has the same title as {titles[event.title]}`)
	end
	titles[event.title] = name
	if not string.find(docs, `| \`{name}\` |`, 1, true) then
		report("is not in the table in docs/chaos-pack.md")
	end
end

for _, problem in problems do
	print(problem)
end
if #problems > 0 then
	process.exit(1)
end
