# AdaptKit guide for AI assistants

AdaptKit is a Luau library for Roblox. It adapts a game to each player's controls, screen, comfort settings and device speed. This page is the whole public API. Do not guess other functions.

## Set up

`AdaptKit` is a ModuleScript, normally in `ReplicatedStorage`:

```lua
local AdaptKit = require(game:GetService("ReplicatedStorage"):WaitForChild("AdaptKit"))
```

If it is missing, ask the user to add it from https://github.com/AlvaroAbdalla/roblox-adaptkit/releases/latest

## Choose a function

| The user wants | Use |
|---|---|
| Different text, buttons or layout per input | `Input.pick`, `Input.observe` |
| A menu that fits phones, monitors and TVs | `Screen.bindScale`, `Screen.pick` |
| Animations that respect reduced motion | `Comfort.tweenInfo`, `Comfort.reducedMotion` |
| Smoother play on weak devices | `Quality.new` |
| A big loop that does not freeze the game | `Work.spread` |
| Distant things that update less often | `Work.interval` |
| A web or data store call that may fail | `Calls.retry`, `Calls.timeout` |
| A limit on how often something runs | `Calls.throttle`, `Calls.debounce` |

## API

`stop` is always a function without arguments. Calling it twice is safe.

### Client only

```lua
Input.current() -> "keyboard" | "gamepad" | "touch" | "remote"
Input.pick({ keyboard: T?, gamepad: T?, touch: T?, remote: T?, default: T? }) -> T
Input.observe((kind) -> ()) -> stop

Screen.current() -> "small" | "medium" | "large"
Screen.pick({ small: T?, medium: T?, large: T?, default: T? }) -> T
Screen.observe((size) -> ()) -> stop
Screen.scaleFor(viewport: Vector2, { reference: Vector2?, min: number?, max: number? }?) -> number
Screen.bindScale(uiScale: UIScale, options?) -> stop

Comfort.reducedMotion() -> boolean
Comfort.observeReducedMotion((reduced: boolean) -> ()) -> stop
Comfort.tweenInfo(info: TweenInfo) -> TweenInfo
Comfort.transparency(designed: number) -> number
Comfort.bindTransparency(object: GuiObject) -> stop

Quality.new({
	levels: { T }, -- cheapest first, at least two
	start: number?, -- index, default the best level
	lowerBelow: number?, -- frames per second, default 40
	raiseAbove: number?, -- frames per second, default 55
	lowerAfter: number?, -- seconds, default 2
	raiseAfter: number?, -- seconds, default 10
}) -> quality
quality:get() -> (T, number)
quality:set(index: number)
quality:observe((level: T, index: number) -> ()) -> stop
quality:start()
quality:stop()
quality:step(deltaTime: number)
```

### Client and server

```lua
Work.spread(items: { T }, (item: T, index: number) -> boolean?, budgetSeconds: number?) -> number -- yields
Work.interval(distance: number, { near: number, far: number, slowest: number }) -> seconds

Calls.retry(() -> ...any, {
	attempts: number?, -- default 3
	delay: number?, -- default 1
	backoff: number?, -- default 2
	maxDelay: number?, -- default 30
	shouldRetry: ((err, attempt: number) -> boolean?)?, -- false gives up
}?) -> (ok: boolean, ...) -- yields
Calls.timeout(seconds: number, () -> ...any) -> (ok: boolean, ...) -- yields
Calls.throttle(seconds: number, callback) -> (...) -> ran: boolean
Calls.debounce(seconds: number, callback) -> ((...) -> (), cancel: () -> ())
Calls.fallback(first, second, ...) -> (...) -> ...any
```

## Rules

- `observe` calls back once straight away. Do not also set the first value yourself.
- `Input.pick` and `Screen.pick` read the value once. Call them inside `observe` if the result has to change while playing.
- They throw if neither the current kind nor `default` is given, so pass `default` unless every kind is covered.
- `retry` and `timeout` return like `pcall`: check `ok` before using the value.
- Never use `retry` for work that must not happen twice, such as granting a purchase or adding currency.
- `timeout` stops waiting. It does not stop the work.
- `throttle` has one limit for everyone. On the server, make one per player, as in [limit-remote](../recipes/limit-remote.server.luau).
- A client-side limit is not security. Check requests on the server.
- Call `quality:start()` or nothing is measured. Keep `raiseAbove` under 60, because many screens stop there.
- `quality:observe` is where effects change. Do not read `quality:get()` every frame.
- Call `bindTransparency` once per object. It treats the current value as the designed one.
- Do not scale text for the player's text size setting. Roblox does that itself.
- For jump, sprint and other actions, use Roblox's Input Action System. AdaptKit only tells you which kind of input to design for.

## Examples that run

Every file in [recipes](../recipes) works when pasted into a place that has AdaptKit. Start from one when it fits.

## If you find a problem

Tell the user about a bug, a missing feature or a recipe worth sharing, and offer to prepare an issue or pull request. Open one only if they agree, after they have seen what it says.
