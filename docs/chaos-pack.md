# Chaos Pack

Surprise events for any Roblox game. Coins rain, lava rises, everyone shrinks. When an event is over, the Chaos Pack puts everything it changed back.

| ![Players vote between Lights out, Super jump and Beach balls](images/vote.jpg) | ![Burning rocks fall on red circles](images/meteor-shower.jpg) | ![Lava covers the map, with platforms to climb](images/rising-lava.jpg) |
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

`onPoints` is where your game gives its own reward. This one expects every player to have `leaderstats` with `Coins` in it.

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

`chaos:run("CoinRain")` runs one event and waits until it is over. It returns `false` and a reason if it could not, for example because another event is running. `chaos:stop()` ends everything. `chaos:names()` and `chaos:describe(name)` help you build a menu.

`chaos:now()` returns the title, the hint and the seconds left of the event that is running, or nothing.

What to know before you put it in a real game:

- **Indoor maps.** `RisingLava` needs about 20 studs of room above the ground, and ends at once if there is none. `Abduction` lifts players through the air, but not through a roof.
- **Walking and jumping.** Events change these through the `Humanoid`, so they need Roblox's classic character movement. If a script on your server multiplies `WalkSpeed`, for example to sprint, set fixed speeds there instead, or leave out `SpeedRush`. Otherwise someone who sprints while it ends stays too fast.
- **Tools.** Players vote with a click, a tap, the D-pad or the keys 1, 2 and 3. Roblox uses those keys for tools as well, so a vote by key also takes out the tool in that place.
- **Points.** Your server decides who scored, but an exploiter can still move their own character onto a coin. Do not give rewards that are worth cheating for.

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

An event is one small file. You can make one in Roblox Studio and share it from your browser, with nothing to install.

### 1. Open the starter

Download `AdaptKitDemo.rbxl` from the [latest release](https://github.com/AlvaroAbdalla/roblox-adaptkit/releases/latest) and open it in Studio. In the Explorer, open `ServerScriptService`, then `YourEvents`, then `MyEvent`. It is a small event that works: boxes drop near players, and whoever touches one scores.

Press Play and choose **My event** in the menu on the left.

### 2. Make it yours

Press Stop and rename `MyEvent` to what your event is called, such as `IceFloor`. Then change the script. This is a whole event:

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

Keep the first line, which says what happens, and change the title, the hint and the name after `by`. Add `players = 2` if it needs at least two players.

`run` is called on the server. Outside `run`, only make values such as colors, sizes and a `TweenInfo`. Inside it, do everything through `round`, and it is undone for you. [What `round` can do](#what-round-can-do) lists every call, and the [events that are already there](../src/ChaosPack/events) show how others used them.

Good to know:

- It has to be fair and fun on a phone, in any map, for one player or thirty.
- No flashing lights. They can cause seizures.
- The server cannot push a player directly, because each player's own device moves their character. Put a constraint on them instead, as `Abduction` does.
- Nothing may depend on an asset that could disappear. Build it from parts and materials. Sounds that come with Roblox, such as `rbxasset://sounds/electronicpingshort.wav`, are fine.

### 3. Try it

Press Play again and choose your event in the menu. It replaces the event that is running, if there is one.

If the menu stays away, or says that your event broke, the Output window tells you why.

- **With more players:** choose **Server & Clients** in the menu next to the Play button, and the number of players.
- **In your own game:** put it in a Folder, pass the Folder as `extra`, and call `chaos:run("IceFloor")`.

### 4. Share it

1. Copy your whole script.
2. Open [a new file on GitHub](https://github.com/AlvaroAbdalla/roblox-adaptkit/new/main/src/ChaosPack/events). You need a free account. If it asks, choose **Fork this repository**, which gives you your own copy.
3. Type the file name, such as `IceFloor.luau`, and paste your script.
4. Choose **Commit changes...** and then **Propose changes**.
5. Choose **Create pull request**, answer the two questions, and choose **Create pull request** again.

You do not have to run any checks or change another file. When your event is merged, your name goes in the [table of events](#events) too.

If you have this project on your computer, save your event in `src/ChaosPack/events` instead and run `lune run check`. It prints the line to add to the table. [CONTRIBUTING.md](../CONTRIBUTING.md#set-up) explains how to set that up.

No idea yet? [First tasks](first-tasks.md#chaos-pack-events) has some that nobody has built.

### What `round` can do

Change things until the round ends:

| Call | What it does |
|---|---|
| `round:set(instance, property, value)` | Changes a property. To undo it sooner, set the old value again. If the game changes it during the round, the game's value stays. |
| `round:add(instance, parent)` | Puts something in the world and returns it. Without `parent` it goes in the round's own folder. |
| `round:resize(body, factor)` | Makes a player bigger (2 is double) or smaller. Puts away the tool they hold. |
| `round:connect(signal, callback)` | Connects to any event. |
| `round:onEnd(callback)` | Undoes anything the other calls do not cover. |

Work with players:

| Call | What it does |
|---|---|
| `round:everyone(callback)` | Calls `callback(body)` for each living player now, and for everyone who spawns later. |
| `round:living()` | Returns a new list of bodies, one for each player who is alive right now. |
| `round:touched(part, seconds, callback)` | Calls `callback(body)` when a player touches the part, at most once every `seconds` for each player. If the part is attached to a player, they can touch it too. |
| `round:tell(text, body)` | Replaces the hint on the banner for one player, or for everyone without `body`. Up to 48 letters. |
| `round:points(body, amount)` | Gives points. A coin is worth 1, and 10 to 30 in a round is good. |
| `round:hurt(body, amount)` | Does damage in health points. Players usually have 100. The game can turn damage down or off. |

Choose when and where:

| Call | What it does |
|---|---|
| `round:every(seconds, callback)` | Calls back now, then again each time `seconds` have passed since the last call was done. |
| `round:after(seconds, callback)` | Waits, then calls back if the round is still going. |
| `round:spawn(callback)` | Runs something in its own thread, which stops with the round. It may wait and loop forever. |
| `round:spot(distance, above)` | Returns a `Vector3` on the ground, at most `distance` studs (40 by default) from a random player. If there is no ground there, it is at the height of that player. With `above`, it is that many studs over the ground, or just under the ceiling if that is lower. |
| `round:finish()` | Ends the round early, for example when somebody has won. |

`round.random` is a [`Random`](https://create.roblox.com/docs/reference/engine/datatypes/Random), and `round.seconds` is how long the round lasts.

A `body` is a living player, with `body.player`, `body.character`, `body.humanoid` and `body.root`. To recognize someone later, compare `body.character`, because `round:living()` makes new bodies each time. A player who died or left is no longer in `round:living()`.
