-- Runs every check a pull request has to pass. Use: lune run check

local fs = require("@lune/fs")
local process = require("@lune/process")

local CHECKS = {
	{ "Format", "stylua", { "--check", "src", "tests", "lune", "recipes" } },
	{ "Mistakes", "selene", { "src", "recipes" } },
	{ "Tests", "lune", { "run", "test" } },
	{ "Docs", "lune", { "run", "docs" } },
	{ "Build", "rojo", { "build", "-o", "build/AdaptKit.rbxm" } },
}

if not fs.isDir("build") then
	fs.writeDir("build")
end

local failed = false
for _, check in CHECKS do
	local name, program, arguments = check[1], check[2], check[3]
	local started, result = pcall(process.exec, program, arguments)
	if not started then
		failed = true
		print(`FAIL {name}: could not run {program}. Run "rokit install" first.`)
		continue
	end
	print(`{if result.ok then "ok  " else "FAIL"} {name}`)
	if not result.ok then
		failed = true
		print(result.stdout .. result.stderr)
	end
end

if failed then
	process.exit(1)
end
