-- Gravity drops, so everyone and everything floats.

local LowGravity = {
	title = "Low gravity",
	hint = "Jump! You will be up there a while",
	seconds = 20,
	by = "AlvaroAbdalla",
}

local STRENGTH = 0.2

function LowGravity.run(round)
	round:set(workspace, "Gravity", workspace.Gravity * STRENGTH)
	round:everyone(function(body)
		-- Roblox makes every jump reach JumpHeight, whatever the gravity is.
		if not body.humanoid.UseJumpPower then
			round:set(body.humanoid, "JumpHeight", body.humanoid.JumpHeight / STRENGTH)
		end
	end)
end

return LowGravity
