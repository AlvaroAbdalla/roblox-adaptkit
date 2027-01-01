# Modules

What each part of AdaptKit does, with examples. The [Chaos Pack](chaos-pack.md) has its own page.

The examples start like this:

```lua
local AdaptKit = require(game:GetService("ReplicatedStorage"):WaitForChild("AdaptKit"))
```

## App

Put your ModuleScripts in a Folder and start them all from one script:

```lua
local running = AdaptKit.App.start(script.Parent.Modules)
print(running.describe())
-- 1. PlayerData
-- 2. Coins (after PlayerData)
-- 3. Shop (after Coins, PlayerData)
```

Each module can say what has to be ready before it, and have an `init` and a `start`:

```lua
local Shop = { after = { "Coins", "PlayerData" } }

function Shop.init() end -- get ready; the next module waits for this
function Shop.start() end -- everything is ready; may run forever

return Shop
```

- `App.start(folder)` loads every ModuleScript in the folder and its subfolders. It runs each `init` in order, then every `start` at once. If modules wait for each other in a circle, a name is wrong or a module fails, the error says which one. It warns about an `init` that takes more than 5 seconds.
- `running.get(name)` returns a module, `running.order` is the list of names, and `running.describe()` returns the order as text.
- `App.order(steps)` only works out the order, from a list of `{ name, after }`.

## Routes

One ModuleScript in `ReplicatedStorage` lists every message. Both sides require it:

```lua
return AdaptKit.Routes.new("Shop", {
	buy = { from = "client", args = { "string", "number?" }, every = 0.5 },
	price = { from = "client", args = { "string" }, answers = true },
	sold = { from = "server", args = { "string" } },
})
```

```lua
-- Server
ShopRoutes.buy:handle(function(player, item, count) end)
ShopRoutes.price:handle(function(player, item)
	return prices[item]
end)
ShopRoutes.sold:sendAll("Sword")

-- Client
ShopRoutes.buy:send("Sword", 2)
local ok, price = ShopRoutes.price:ask("Sword")
local stop = ShopRoutes.sold:listen(function(item) end)
```

The RemoteEvents are created for you. A message with the wrong arguments throws an error for whoever sends it by mistake, and never reaches your handler if an exploiter sends it. The checks cover types, limits and numbers such as NaN. Whether the player can afford the sword is still up to your handler.

- `Routes.new(group, routes)` takes `from` (`"client"` or `"server"`), `args`, `every` (seconds each player has to wait between messages; messages that come sooner are dropped, so let the client send a little less often than that), `answers` and `unreliable`.
- An argument is a type name such as `"string"` or `"Vector3"`, with a `?` if it can be left out, or a function that returns whether the value is fine. `"table"` only checks that it is a table, so use a function to check what is inside.
- `Routes.text(longest)`, `Routes.between(lowest, highest)` and `Routes.oneOf(values)` make common checks.
- `:send()` takes the player first on the server. `:ask()` returns the same as `pcall`, and gives up after 10 seconds. If the handler fails, the client only hears `"server error"`.

## Input

```lua
prompt.Text = AdaptKit.Input.pick({
	keyboard = "Press E",
	gamepad = "Press X",
	touch = "Tap",
})

local stop = AdaptKit.Input.observe(function(kind)
	touchButtons.Visible = kind == "touch"
end)
```

- `Input.current()` returns `"keyboard"`, `"gamepad"`, `"touch"` or `"remote"`. A remote is a gamepad without a thumbstick, such as a TV remote.
- `Input.pick(choices)` returns the choice for the current input. `remote` falls back to `gamepad`, and anything missing falls back to `default`.
- `Input.observe(callback)` runs now and on every change. It returns a function that stops it.

## Screen

```lua
-- This menu was designed on a 1920 x 1080 screen.
AdaptKit.Screen.bindScale(menu.UIScale, { min = 0.6, max = 1.5 })

local columns = AdaptKit.Screen.pick({ small = 2, default = 4 })
```

- `Screen.current()` returns `"small"`, `"medium"` or `"large"`.
- `Screen.pick(choices)` and `Screen.observe(callback)` work like the `Input` versions.
- `Screen.bindScale(uiScale, options)` keeps a `UIScale` matched to the screen until it is destroyed. Options are `reference` (a `Vector2`, 1920 x 1080 by default), `min` (0.5) and `max` (2). Below `min` it stops shrinking, so a menu that fills the whole screen can still be too big for a phone. Use a lower `min` or a different layout there.
- `Screen.scaleFor(viewport, options)` returns the number `bindScale` would use.

## Comfort

```lua
local info = AdaptKit.Comfort.tweenInfo(TweenInfo.new(0.4))
TweenService:Create(panel, info, { Position = open }):Play()
```

- `Comfort.tweenInfo(info)` returns an instant version when the player asked for reduced motion.
- `Comfort.reducedMotion()` and `Comfort.observeReducedMotion(callback)` read the setting, for effects such as camera shake.
- `Comfort.bindTransparency(object)` keeps a background matched to the player's transparency setting. Call it once per object.
- `Comfort.transparency(designed)` returns the number `bindTransparency` would use.

Text size is left out on purpose, because Roblox already applies that setting to text, except where `TextScaled` is on.

## Quality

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

## Work

```lua
AdaptKit.Work.spread(trees, function(tree)
	tree.Parent = workspace
end)
```

- `Work.spread(items, callback, budget)` runs the callback for every item and waits a frame each time it has used `budget` seconds (0.002 by default). It yields until it is done and returns how many items ran. Return `false` from the callback to stop early.
- `Work.interval(distance, { near, far, slowest })` returns how long to leave between updates, so that distant things update less often.

## Calls

```lua
local ok, data = AdaptKit.Calls.retry(function()
	return store:GetAsync(key)
end, { attempts = 4 })
```

- `Calls.retry(callback, options)` tries again with growing waits and returns the same as `pcall`. Only retry work that is safe to repeat: a call that failed may still have taken effect, so never use it to add currency or grant a purchase. Options are `attempts` (3), `delay` (1), `backoff` (2), `maxDelay` (30), `jitter` (0) and `shouldRetry`. `jitter` goes from 0 to 1: 0.2 changes each wait by up to 20% either way, so many servers do not retry at the same moment. `maxDelay` still limits the wait after the variation is added.
- `Calls.timeout(seconds, callback)` stops waiting after a while. It returns the same as `pcall`, with the error `"timed out"` if it took too long. The work itself is not stopped.
- `Calls.throttle(seconds, callback)` runs at most once per period and drops the rest. The function it gives you returns whether the call went through.
- `Calls.throttlePer(seconds, callback)` runs at most once per period for each key, which is the first argument of the call, such as a player. A key is forgotten once its time has passed, so players who leave do not stay in memory. The function it gives you returns whether the call went through.
- `Calls.debounce(seconds, callback)` runs once calls have stopped. It also returns a function that cancels.
- `Calls.fallback(first, second, ...)` returns a function that tries each one until one works. If none do, it throws the last error.
