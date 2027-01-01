-- Night falls and everyone carries a lantern.

local Lighting = game:GetService("Lighting")

local LightsOut = {
	title = "Lights out",
	hint = "Stay close to your friends...",
	seconds = 25,
	by = "AlvaroAbdalla",
}

function LightsOut.run(round)
	round:set(Lighting, "ClockTime", 0)
	round:set(Lighting, "Brightness", 0)
	round:set(Lighting, "Ambient", Color3.new())
	round:set(Lighting, "OutdoorAmbient", Color3.fromRGB(12, 12, 24))
	round:set(Lighting, "EnvironmentDiffuseScale", 0)
	round:set(Lighting, "EnvironmentSpecularScale", 0)

	round:everyone(function(body)
		local lantern = Instance.new("PointLight")
		lantern.Color = Color3.fromRGB(255, 190, 110)
		lantern.Brightness = 3
		lantern.Range = 26
		lantern.Shadows = true
		round:add(lantern, body.root)
	end)
end

return LightsOut
