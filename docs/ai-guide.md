# AdaptKit guide for AI assistants

AdaptKit is a Luau library for Roblox. It starts a game's modules, checks what the client and server send, runs surprise events, and adapts a game to each player's controls, screen, comfort settings and device speed. This page is the whole public API. Do not guess other functions.

## Set up

`AdaptKit` is a ModuleScript, normally in `ReplicatedStorage`:

```lua
local AdaptKit = require(game:GetService("ReplicatedStorage"):WaitForChild("AdaptKit"))
```

If it is missing, ask the user to add it from https://github.com/AlvaroAbdalla/roblox-adaptkit/releases/latest

## Choose a function

| The user wants | Use |
|---|---|
| Random events, party modes, something fun | `ChaosPack` |
| Modules that start in the right order | `App.start` |
| RemoteEvents, or a request from client to server | `Routes.new` |
| Different text, buttons or layout per input | `Input.pick`, `Input.observe` |
| A menu that fits phones, monitors and TVs | `Screen.bindScale`, `Screen.pick` |
| Animations that respect reduced motion | `Comfort.tweenInfo` for tweens, `Comfort.observeReducedMotion` for effects that run all the time |
| Smoother play on weak devices | `Quality.new` |
| A big loop that does not freeze the game | `Work.spread` |
| Distant things that update less often | `Work.interval` |
| A web or data store call that may fail | `Calls.retry`, `Calls.timeout` |
| A limit on how often something runs | `Calls.throttle`, `Calls.throttlePer`, `Calls.debounce` |

## API

`stop` is always a function without arguments. Calling it twice is safe.

### Structure

```lua
App.start(folder: Instance) -> running -- yields until every init is done
App.order(steps: { { name: string, after: { string }? } }) -> { string }
running.get(name: string) -> module
running.order: { string }
running.describe() -> string

Routes.new(group: string, { [name]: {
	from: "client" | "server",
	args: { check }?, -- default none; extra arguments are refused
	every: number?, -- seconds between messages of one player, from = "client" only
	answers: boolean?, -- from = "client" only
	unreliable: boolean?, -- may get lost; for things sent many times a second
} }) -> { [name]: route }
-- check: a typeof name such as "string", "number?", "Vector3", "any",
-- or (value) -> boolean
Routes.text(longest: number) -> check
Routes.between(lowest: number, highest: number) -> check
Routes.oneOf(values: { any }) -> check

-- from = "client"
route:handle((player, ...) -> ...any) -- server, once per route
route:send(...) -- client, without answers
route:ask(...) -> (ok: boolean, ...) -- client, with answers; yields up to 10 seconds
-- from = "server"
route:send(player, ...) -- server
route:sendAll(...) -- server
route:listen((...) -> ()) -> stop -- client
```

A module for `App.start` returns a table. All fields are optional: `after` is a list of module names, `init()` gets ready and may yield, `start()` runs once every `init` is done and may run forever. Get another module with `require`, and name it in `after` if its `init` has to be done first.

Put `Routes.new` in a ModuleScript in `ReplicatedStorage`, and require it on both sides. The remotes do not exist until the server has required it.

### Chaos Pack

```lua
local ChaosPack = require(AdaptKit:WaitForChild("ChaosPack")) -- AdaptKit here is the ModuleScript itself

ChaosPack.show() -> stop -- client, once
ChaosPack.new({ every: number?, vote: number?, only: { string }?, without: { string }?,
	extra: Folder?, damage: number?, onPoints: ((player, amount) -> ())? }?) -> chaos -- server, once
chaos:start()
chaos:stop()
chaos:run(name: string) -> (ok: boolean, reason: string?) -- yields until it is over
chaos:now() -> (title: string?, hint: string?, secondsLeft: number?) -- nothing if no event is running
chaos:names() -> { string }
chaos:describe(name: string) -> (title: string, hint: string)
```

[docs/chaos-pack.md](https://raw.githubusercontent.com/AlvaroAbdalla/roblox-adaptkit/main/docs/chaos-pack.md) lists the events and everything an event of your own can use. Read it before writing one.

### Client only

```lua
Input.current() -> "keyboard" | "gamepad" | "touch" | "remote"
Input.pick({ keyboard: T?, gamepad: T?, touch: T?, remote: T?, default: T? }) -> T
Input.observe((kind) -> ()) -> stop

-- small: usually phones and tablets. medium: monitors. large: TVs.
Screen.current() -> "small" | "medium" | "large"
Screen.pick({ small: T?, medium: T?, large: T?, default: T? }) -> T
Screen.observe((size) -> ()) -> stop
Screen.scaleFor(viewport: Vector2, { reference: Vector2?, min: number?, max: number? }?) -> number
Screen.bindScale(uiScale: UIScale, options?) -> stop
-- options as above: reference is the screen the menu was designed on, 1920 x 1080
-- by default. min is 0.5 and max is 2.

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
	jitter: number?, -- 0 to 1, each wait moves by up to this much either way; default 0
	shouldRetry: ((err, attempt: number) -> boolean?)?, -- false gives up
}?) -> (ok: boolean, ...) -- yields
Calls.timeout(seconds: number, () -> ...any) -> (ok: boolean, ...) -- yields
Calls.throttle(seconds: number, callback) -> (...) -> ran: boolean
Calls.throttlePer(seconds: number, callback) -> (key, ...) -> ran: boolean
Calls.debounce(seconds: number, callback) -> ((...) -> (), cancel: () -> ())
Calls.fallback(first, second, ...) -> (...) -> ...any
```

`Work.spread` uses at most `budgetSeconds` of each frame, 0.002 by default, and returns how many items ran. `Work.interval` returns 0 up to `near`, then rises to `slowest` at `far`. Both are in studs. Keep the next update time of each item yourself, and vary it a little so that they do not all update in the same frame:

```lua
if now >= item.nextUpdate then
	update(item)
	item.nextUpdate = now + Work.interval(distance, rate) * math.random(80, 100) / 100
end
```

## Rules

- Route checks look at types and limits only. The handler still decides whether the player may do it.
- `observe` keeps calling when the player switches, such as from keyboard to gamepad while playing.
- For `remote`, a TV remote, show the D-pad and its center button, and make everything reachable by selection. It has no thumbstick.
- A `UIScale` goes inside the object it scales.
- `Comfort.tweenInfo` makes the tween instant for players who asked for less motion. The tween still ends in the same place.
- `jitter` goes from 0 to 1 and moves each retry wait by up to that much either way, such as 0.2 for 20%, so that many servers do not retry together. `maxDelay` still caps the wait after the variation.
- `throttle` returns `true` if the call went through and `false` if it was dropped.
- `throttlePer` returns `true` if the call went through and `false` if it was dropped. Its first argument is the key, such as the player. Each key has its own limit, and a key is forgotten once its time has passed.
- Start `Quality` after loading, so that loading does not count as a slow device. It moves one level at a time, and waits longer before trying a level again that was too much.
- `observe` calls back once straight away. Do not also set the first value yourself.
- `Input.pick` and `Screen.pick` read the value once. Call them inside `observe` if the result has to change while playing.
- They throw if neither the current kind nor `default` is given, so pass `default` unless every kind is covered.
- `retry` and `timeout` return like `pcall`: check `ok` before using the value.
- Never use `retry` for work that must not happen twice, such as granting a purchase or adding currency.
- `timeout` stops waiting. It does not stop the work.
- `throttle` has one limit for everyone. For one limit per player, use `throttlePer` with the player as the key. [limit-remote](../recipes/limit-remote.server.luau) does the same with `throttle` by hand.
- A client-side limit is not security. Check requests on the server.
- Call `quality:start()` or nothing is measured. Keep `raiseAbove` under 60, because many screens stop there.
- `quality:observe` is where effects change. Do not read `quality:get()` every frame.
- Call `bindTransparency` once per object. It treats the current value as the designed one.
- Do not scale text for the player's text size setting. Roblox does that itself.
- For jump, sprint and other actions, use Roblox's Input Action System. AdaptKit only tells you which kind of input to design for.

## Examples that run

The [demo](../demo) is a small game that uses `App`, `Routes` and the Chaos Pack.

Every recipe works when pasted into a place that has AdaptKit. Start from one when it fits:

- [button-prompt](../recipes/button-prompt.client.luau): a prompt that matches the player's controls
- [effect-quality](../recipes/effect-quality.client.luau): particles that suit slow devices
- [spawn-many](../recipes/spawn-many.server.luau): creating a lot without freezing
- [limit-remote](../recipes/limit-remote.server.luau): limiting a RemoteEvent you already have. For a new one, use `Routes` with `every`.

## If you find a problem

Tell the user about a bug, a missing feature or a recipe worth sharing, and offer to prepare an issue or pull request. Open one only if they agree, after they have seen what it says.
