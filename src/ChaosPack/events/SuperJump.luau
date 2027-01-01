-- Everyone jumps four times as high.

local SuperJump = {
	title = "Super jump",
	hint = "Get on the roof!",
	seconds = 20,
	by = "AlvaroAbdalla",
}

function SuperJump.run(round)
	round:everyone(function(body)
		local humanoid = body.humanoid
		-- A game uses one or the other. Twice the power is four times the height.
		if humanoid.UseJumpPower then
			round:set(humanoid, "JumpPower", humanoid.JumpPower * 2)
		else
			round:set(humanoid, "JumpHeight", humanoid.JumpHeight * 4)
		end
	end)
end

return SuperJump
