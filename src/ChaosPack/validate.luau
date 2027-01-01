--!strict
-- Returns what is wrong with an event, or nil if it can run. Also used by
-- `lune run check`, so mistakes show up before an event reaches a game.

local function validate(event: any): string?
	if type(event) ~= "table" then
		return "should return a table"
	elseif type(event.title) ~= "string" or event.title == "" then
		return 'needs a title, such as "Coin rain"'
	elseif #event.title > 24 then
		return "has a title over 24 letters, which does not fit on a phone"
	elseif type(event.hint) ~= "string" or event.hint == "" then
		return 'needs a hint that says what to do, such as "Catch them all!"'
	elseif #event.hint > 48 then
		return "has a hint over 48 letters, which does not fit on a phone"
	elseif type(event.seconds) ~= "number" or event.seconds < 5 or event.seconds > 60 then
		return "needs seconds from 5 to 60"
	elseif type(event.run) ~= "function" then
		return "needs a run function"
	elseif event.players ~= nil and (type(event.players) ~= "number" or event.players < 1) then
		return "has players that is not a number of 1 or more"
	end
	return nil
end

return validate
