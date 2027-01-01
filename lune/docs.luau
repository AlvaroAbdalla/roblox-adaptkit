-- Checks that the docs cover every public function and that recipes say what
-- they are for. Use: lune run docs

local fs = require("@lune/fs")
local process = require("@lune/process")

local RECIPE_FIELDS = { "Recipe", "Use when", "Put in", "Tried on" }

local problems = {}

for _, path in { "README.md", "docs/ai-guide.md" } do
	local text = fs.readFile(path)
	for _, file in fs.readDir("src") do
		local module = string.match(file, "^(%u%a+)%.luau$")
		if module then
			for name in string.gmatch(fs.readFile(`src/{file}`), `\nfunction {module}%.([%a]+)`) do
				local isMethod = module == "Quality" and name ~= "new"
				local call = if isMethod then `quality:{name}(` else `{module}.{name}(`
				if not string.find(text, call, 1, true) then
					table.insert(problems, `{path} does not mention {call}...)`)
				end
			end
		end
	end
end

local chaosDocs = fs.readFile("docs/chaos-pack.md")
for name in string.gmatch(fs.readFile("src/ChaosPack/Round.luau"), "\nfunction Round%.(%a+)") do
	if
		name ~= "new"
		and name ~= "finish"
		and not string.find(chaosDocs, `\`round:{name}(`, 1, true)
	then
		table.insert(problems, `docs/chaos-pack.md does not mention round:{name}(...)`)
	end
end

for _, file in fs.readDir("recipes") do
	if file == "README.md" then
		continue
	end
	if
		not string.find(file, "^[%l%d%-]+%.client%.luau$")
		and not string.find(file, "^[%l%d%-]+%.server%.luau$")
	then
		table.insert(
			problems,
			`recipes/{file} should be named like-this.client.luau or like-this.server.luau`
		)
		continue
	end
	local lines = string.split(fs.readFile(`recipes/{file}`), "\n")
	for index, field in RECIPE_FIELDS do
		if not string.find(lines[index] or "", `^%-%- {field}: %S`) then
			table.insert(problems, `recipes/{file} line {index} should start with "-- {field}: "`)
		end
	end
end

for _, problem in problems do
	print(problem)
end
if #problems > 0 then
	process.exit(1)
end
