-- Starts every module in the Modules folder, in an order that works.

local App = require(game:GetService("ReplicatedStorage"):WaitForChild("AdaptKit")).App

local running = App.start(script.Parent:WaitForChild("Modules"))
print(`Demo client started:\n{running.describe()}`)
