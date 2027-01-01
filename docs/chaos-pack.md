# Chaos Pack

Surprise events for any Roblox game. Coins rain, lava rises, everyone shrinks. When an event is over, the Chaos Pack puts everything it changed back.

| ![Players vote between Low gravity, Beach balls and Golden zone](images/vote.jpg) | ![Burning rocks fall on red circles](images/meteor-shower.jpg) | ![Lava covers the map, with platforms to climb](images/rising-lava.jpg) |
|---|---|---|
| Players vote | Meteor shower | Rising lava |

## Add it to a game

Put [AdaptKit](../README.md#install) in `ReplicatedStorage`. Then add a Script in `ServerScriptService`:

```lua
local ChaosPack = require(game:GetService("ReplicatedStorage").AdaptKit.ChaosPack)

local chaos = ChaosPack.new({
	every = 60, -- seconds between events
	vote = 10, -- seconds to vote on the next one
	onPoints = function(player, amount)
		player.leaderstats.Coins.Value += amount
	end,
})
chaos:start()
```

And a LocalScript in `StarterPlayerScripts`, which shows the events and the votes:

```lua
local AdaptKit = game:GetService("ReplicatedStorage"):WaitForChild("AdaptKit")
require(AdaptKit:WaitForChild("ChaosPack")).show()
```

All options may be left out:

| Option | What it does |
|---|---|
| `every` | Seconds between two events after `start`. 60 by default. |
| `vote` | Seconds in which players choose between three events. Without it, the next event is random. |
| `only` | A list of event names. No others are used. Best for a finished game, because updates add new events. |
| `without` | A list of event names to leave out. |
| `damage` | Multiplies the damage of events. `0` makes them harmless. |
| `onPoints` | Called with the player and an amount when someone scores. |
| `extra` | A Folder with your own events. |

`chaos:run("CoinRain")` runs one event and waits until it is over. It returns `false` and a reason if it could not. `chaos:stop()` ends everything. `chaos:names()` and `chaos:describe(name)` help you build a menu.

Events that change walking and jumping do it through the `Humanoid`, so they need Roblox's classic character movement.

## Events

| Name | What happens | By |
|---|---|---|
| `Abduction` | A flying saucer lifts players up and drops them | AlvaroAbdalla |
| `BeachBalls` | Giant beach balls bounce around | AlvaroAbdalla |
| `CoinRain` | Coins fall from the sky, each worth a point | AlvaroAbdalla |
| `GiantPlayers` | Everyone grows | AlvaroAbdalla |
| `GoldenZone` | A moving beam of light gives points to whoever stands in it | AlvaroAbdalla |
| `LightsOut` | Night falls and everyone carries a lantern | AlvaroAbdalla |
| `LowGravity` | Everything floats | AlvaroAbdalla |
| `MeteorShower` | Burning rocks fall on red circles | AlvaroAbdalla |
| `RisingLava` | Lava rises and platforms come up | AlvaroAbdalla |
| `SpeedRush` | Everyone runs fast and leaves a trail | AlvaroAbdalla |
| `SuperJump` | Everyone jumps four times as high | AlvaroAbdalla |
| `TinyPlayers` | Everyone shrinks | AlvaroAbdalla |

## Make your own

An event is one small file. This is a whole one:

```lua
-- The floor of every game: ice. Everyone slides.

local IceFloor = {
	title = "Ice floor", -- up to 24 letters
	hint = "Try to stand still", -- up to 48 letters
	seconds = 20, -- 5 to 60
	by = "YourGitHubName",
}

function IceFloor.run(round)
	round:everyone(function(body)
		for _, part in body.character:GetChildren() do
			if part:IsA("BasePart") then
				round:set(part, "CustomPhysicalProperties", PhysicalProperties.new(0.7, 0, 0))
			end
		end
	end)
end

return IceFloor
```

Add `players = 2` if it needs at least two players. `run` is called on the server. Do everything through `round`, and it is undone for you:

| Call | What it does |
|---|---|
| `round:set(instance, property, value)` | Changes a property until the round ends. |
| `round:add(instance, parent)` | Puts something in the world until the round ends. Without `parent` it goes in the round's own folder. |
| `round:resize(body, factor)` | Makes a player bigger or smaller until the round ends. |
| `round:everyone(callback)` | Calls back for each living player, and for those who spawn later. |
| `round:living()` | Returns the players who are alive right now. |
| `round:every(seconds, callback)` | Repeats until the round ends, starting now. |
| `round:after(seconds, callback)` | Waits, then calls back if the round is still going. |
| `round:touched(part, seconds, callback)` | Calls back when a player touches the part, at most once every `seconds` for each player. |
| `round:spot(distance)` | Returns a place on the ground near a random player. |
| `round:points(body, amount)` | Gives points. |
| `round:hurt(body, amount)` | Does damage, as much as the game allows. |
| `round:connect(signal, callback)` | Connects to any other event until the round ends. |
| `round:spawn(callback)` | Runs something in its own thread that stops with the round. |
| `round:onEnd(callback)` | Undoes anything the calls above do not cover. |

A `body` is a living player, with `body.player`, `body.character`, `body.humanoid` and `body.root`. `round.random` makes random numbers, and `round.seconds` is how long the round lasts.

**Try it:** put your event in a Folder, pass the Folder as `extra`, and call `chaos:run("IceFloor")`.

**Share it:** add it as `src/ChaosPack/events/IceFloor.luau` with a row in the table above, and open a pull request. Your name goes in the table and in the file. [CONTRIBUTING.md](../CONTRIBUTING.md) has the details, and [first tasks](first-tasks.md#chaos-pack-events) has ideas nobody has built yet.

Some things to keep in mind:

- It has to be fair and fun on a phone, in any map, for one player or thirty.
- No flashing lights. They can cause seizures.
- The server cannot push a player directly, because each player's own device moves their character. Put a constraint on them instead, as `Abduction` does.
- Nothing may depend on an asset that could disappear. Build it from parts, or use a material.
