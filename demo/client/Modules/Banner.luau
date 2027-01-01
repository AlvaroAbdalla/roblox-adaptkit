-- Shows what is happening, and the votes.

local AdaptKit = game:GetService("ReplicatedStorage"):WaitForChild("AdaptKit")
local ChaosPack = require(AdaptKit:WaitForChild("ChaosPack"))

local Banner = {}

function Banner.init()
	ChaosPack.show()
end

return Banner
