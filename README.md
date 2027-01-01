# AdaptKit for Roblox

Small Luau functions that make your game adapt to each player: how they control it, how big their screen is, which comfort settings they chose, and how fast their device runs.

```lua
local AdaptKit = require(ReplicatedStorage.AdaptKit)

prompt.Text = AdaptKit.Input.pick({
	keyboard = "Press E",
	gamepad = "Press X",
	touch = "Tap",
})
```

- No dependencies. Use one function or all of them.
- Built on Roblox's current APIs, such as `PreferredInput` and `ViewportDisplaySize`, rather than guessing from `TouchEnabled` or pixel counts.
- Everything that watches for changes gives you a function to stop it.

## Install

**In Roblox Studio:** download `AdaptKit.rbxm` from the [latest release](https://github.com/AlvaroAbdalla/roblox-adaptkit/releases/latest) then right-click `ReplicatedStorage` in the Explorer and choose **Insert from File**. If that option is missing, drag the file into the Studio window and move `AdaptKit` into `ReplicatedStorage`.

**With Rojo:** copy `src` into your project and name the folder `AdaptKit`.

## What is inside

| Module | Use it to | Runs on |
|---|---|---|
| [`Input`](#input) | Match prompts and controls to keyboard, gamepad, touch or TV remote | Client |
| [`Screen`](#screen) | Pick layouts and scale interfaces for phones, monitors and TVs | Client |
| [`Comfort`](#comfort) | Respect reduced motion and background transparency settings | Client |
| [`Quality`](#quality) | Turn your own effects down when a device struggles | Client |
| [`Work`](#work) | Spread heavy work across frames | Client and server |
| [`Calls`](#calls) | Handle failures, slow replies and repeated calls | Client and server |

### Input

```lua
local stop = AdaptKit.Input.observe(function(kind)
	touchButtons.Visible = kind == "touch"
end)
```

- `Input.current()` returns `"keyboard"`, `"gamepad"`, `"touch"` or `"remote"`. A remote is a gamepad without a thumbstick, such as a TV remote.
- `Input.pick(choices)` returns the choice for the current input. `remote` falls back to `gamepad`, and anything missing falls back to `default`.
- `Input.observe(callback)` runs now and on every change. It returns a function that stops it.

### Screen

```lua
-- This menu was designed on a 1920 x 1080 screen.
AdaptKit.Screen.bindScale(menu.UIScale, { min = 0.6, max = 1.5 })

local columns = AdaptKit.Screen.pick({ small = 2, default = 4 })
```

- `Screen.current()` returns `"small"`, `"medium"` or `"large"`.
- `Screen.pick(choices)` and `Screen.observe(callback)` work like the `Input` versions.
- `Screen.bindScale(uiScale, options)` keeps a `UIScale` matched to the screen until it is destroyed. Options are `reference` (a `Vector2`, 1920 x 1080 by default), `min` (0.5) and `max` (2). Below `min` it stops shrinking, so a menu that fills the whole screen can still be too big for a phone. Use a lower `min` or a different layout there.
- `Screen.scaleFor(viewport, options)` returns the number `bindScale` would use.

### Comfort

```lua
local info = AdaptKit.Comfort.tweenInfo(TweenInfo.new(0.4))
TweenService:Create(panel, info, { Position = open }):Play()
```

- `Comfort.tweenInfo(info)` returns an instant version when the player asked for reduced motion.
- `Comfort.reducedMotion()` and `Comfort.observeReducedMotion(callback)` read the setting, for effects such as camera shake.
- `Comfort.bindTransparency(object)` keeps a background matched to the player's transparency setting. Call it once per object.
- `Comfort.transparency(designed)` returns the number `bindTransparency` would use.

Text size is left out on purpose, because Roblox already applies that setting to text, except where `TextScaled` is on.

### Quality

```lua
local quality = AdaptKit.Quality.new({ levels = { 0, 0.5, 1 } })

quality:observe(function(amount)
	rain.Rate = 400 * amount
end)
quality:start()
```

List your levels from cheapest to best. Any kind of value works. Quality starts at the best level. It goes down after 2 seconds in which the slowest tenth of frames is below 40 frames per second, so it notices stutter that an average would hide. It goes up after 10 seconds that average 55 or more without such stutter. If going up turns out to be too much, it waits longer before the next try.

- Options: `levels`, `start`, `lowerBelow`, `raiseAbove`, `lowerAfter`, `raiseAfter`. Many screens stop at 60 frames per second, so keep `raiseAbove` under 60. A device limited to 30 would always end up at the lowest level, so if that matters to you, try `lowerBelow = 24` and `raiseAbove = 28`.
- `quality:get()` returns the level and its position. `quality:set(position)` jumps to one.
- `quality:start()` and `quality:stop()` control measuring. `quality:step(deltaTime)` records a frame yourself.

### Work

```lua
AdaptKit.Work.spread(trees, function(tree)
	tree.Parent = workspace
end)
```

- `Work.spread(items, callback, budget)` runs the callback for every item and waits a frame each time it has used `budget` seconds (0.002 by default). It yields until it is done and returns how many items ran. Return `false` from the callback to stop early.
- `Work.interval(distance, { near, far, slowest })` returns how long to leave between updates, so that distant things update less often.

### Calls

```lua
local ok, data = AdaptKit.Calls.retry(function()
	return store:GetAsync(key)
end, { attempts = 4 })
```

- `Calls.retry(callback, options)` tries again with growing waits and returns the same as `pcall`. Only retry work that is safe to repeat: a call that failed may still have taken effect, so never use it to add currency or grant a purchase. Options are `attempts` (3), `delay` (1), `backoff` (2), `maxDelay` (30) and `shouldRetry`.
- `Calls.timeout(seconds, callback)` stops waiting after a while. It returns the same as `pcall`, with the error `"timed out"` if it took too long. The work itself is not stopped.
- `Calls.throttle(seconds, callback)` runs at most once per period and drops the rest. The function it gives you returns whether the call went through.
- `Calls.debounce(seconds, callback)` runs once calls have stopped. It also returns a function that cancels.
- `Calls.fallback(first, second, ...)` returns a function that tries each one until one works. If none do, it throws the last error.

## Recipes

[Recipes](recipes) are working scripts for one problem each, such as [button prompts](recipes/button-prompt.client.luau), [effects that suit slow devices](recipes/effect-quality.client.luau) and [limiting a RemoteEvent](recipes/limit-remote.server.luau). You can [add your own](recipes/README.md#share-one).

## Use it with an AI assistant

Add AdaptKit to your game, then tell Claude or another assistant:

> Read https://raw.githubusercontent.com/AlvaroAbdalla/roblox-adaptkit/main/docs/ai-guide.md and use AdaptKit to make my shop menu work on phones and consoles.

The [guide](docs/ai-guide.md) has the whole API and the mistakes to avoid on one page.

## Help out

Recipes, new functions, fixes and device reports are all welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains how, and [docs/first-tasks.md](docs/first-tasks.md) lists small things to start with.

## License

[MIT](LICENSE). Free to use in any game, including paid ones.
