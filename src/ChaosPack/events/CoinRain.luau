-- Gold coins fall from the sky. Touch one to score a point.

local CoinRain = {
	title = "Coin rain",
	hint = "Catch as many as you can!",
	seconds = 25,
	by = "AlvaroAbdalla",
}

function CoinRain.run(round)
	round:every(0.25, function()
		local coin = Instance.new("Part")
		coin.Name = "Coin"
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.4, 2.6, 2.6)
		coin.Color = Color3.fromRGB(255, 196, 61)
		coin.Material = Enum.Material.Neon
		coin.CFrame = CFrame.new(round:spot(35, 30))
			* CFrame.Angles(0, round.random:NextNumber(0, math.pi), 0)
		round:add(coin)
		-- Otherwise the nearest player's device moves it, and could cheat.
		coin:SetNetworkOwner(nil)
		-- Falls slowly enough to run to.
		coin.AssemblyLinearVelocity = Vector3.yAxis * 20
		coin.AssemblyAngularVelocity = Vector3.yAxis * 6

		local taken = false
		round:touched(coin, 0, function(body)
			if not taken then
				taken = true
				coin:Destroy()
				round:points(body, 1)
			end
		end)
		round:after(10, function()
			coin:Destroy()
		end)
	end)
end

return CoinRain
