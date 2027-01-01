-- Giant beach balls drop from the sky and bounce around.

local BeachBalls = {
	title = "Beach balls",
	hint = "Push them around!",
	seconds = 30,
	by = "AlvaroAbdalla",
}

local COLORS = {
	Color3.fromRGB(255, 92, 138),
	Color3.fromRGB(61, 190, 255),
	Color3.fromRGB(255, 196, 61),
	Color3.fromRGB(94, 222, 138),
}

-- Light and very bouncy: density, friction, elasticity, and how much the last
-- two count against the surface they hit.
local BOUNCY = PhysicalProperties.new(0.05, 0.3, 0.9, 1, 100)
local MOST = 24

function BeachBalls.run(round)
	local count = 0
	round:every(0.4, function()
		if count >= MOST then
			return
		end
		count += 1

		local ball = Instance.new("Part")
		ball.Name = "BeachBall"
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.one * round.random:NextNumber(6, 12)
		ball.Color = COLORS[count % #COLORS + 1]
		ball.Material = Enum.Material.SmoothPlastic
		ball.CustomPhysicalProperties = BOUNCY
		ball.Position = round:spot(45) + Vector3.yAxis * 35
		round:add(ball)
	end)
end

return BeachBalls
