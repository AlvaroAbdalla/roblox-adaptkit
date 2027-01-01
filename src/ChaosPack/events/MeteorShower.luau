-- Burning rocks fall where a red circle warns for them.

local MeteorShower = {
	title = "Meteor shower",
	hint = "Stay out of the red circles!",
	seconds = 25,
	by = "AlvaroAbdalla",
}

local RADIUS = 10
local FALL = 0.9
local DAMAGE = 25

local function explode(round, target)
	local explosion = Instance.new("Explosion")
	explosion.BlastRadius = RADIUS
	-- Only for show. It must not break the map or a character.
	explosion.BlastPressure = 0
	explosion.DestroyJointRadiusPercent = 0
	explosion.ExplosionType = Enum.ExplosionType.NoCraters
	explosion.Position = target
	round:add(explosion)

	for _, body in round:living() do
		if (body.root.Position - target).Magnitude <= RADIUS then
			round:hurt(body, DAMAGE)
		end
	end
end

function MeteorShower.run(round)
	round:every(0.7, function()
		local target = round:spot(45)

		local circle = Instance.new("Part")
		circle.Name = "Warning"
		circle.Shape = Enum.PartType.Cylinder
		circle.Size = Vector3.new(0.2, RADIUS * 2, RADIUS * 2)
		circle.CFrame = CFrame.new(target + Vector3.yAxis * 0.15) * CFrame.Angles(0, 0, math.pi / 2)
		circle.Color = Color3.fromRGB(255, 60, 60)
		circle.Material = Enum.Material.Neon
		circle.Transparency = 0.5
		circle.Anchored = true
		circle.CanCollide = false
		circle.CanQuery = false
		circle.CanTouch = false
		round:add(circle)

		round:after(1.2, function()
			local start = target + Vector3.new(round.random:NextNumber(-40, 40), 130, 0)
			local rock = Instance.new("Part")
			rock.Name = "Meteor"
			rock.Shape = Enum.PartType.Ball
			rock.Size = Vector3.one * 7
			rock.Color = Color3.fromRGB(90, 50, 40)
			rock.Material = Enum.Material.CrackedLava
			rock.CanCollide = false
			rock.CanTouch = false
			rock.CanQuery = false
			rock.Position = start
			local fire = Instance.new("Fire")
			fire.Size = 18
			fire.Heat = 20
			fire.Parent = rock
			round:add(rock)
			-- The speed that gets it there in time, with gravity doing its part.
			rock.AssemblyLinearVelocity = (target - start) / FALL
				+ Vector3.yAxis * workspace.Gravity * FALL / 2

			round:after(FALL, function()
				rock:Destroy()
				circle:Destroy()
				explode(round, target)
			end)
		end)
	end)
end

return MeteorShower
