# First tasks

Each of these is small enough for one pull request. Comment on the matching issue, or open one, before you start, so two people do not do the same work.

## No code needed

- **Device report.** Try AdaptKit on a real phone, tablet, console, TV or VR headset. Report the device and what `Input.current()` and `Screen.current()` return. So far it has only been tried on a PC and with Studio's device simulator.
- **Demo clip.** Record a short clip of a menu adapting as the player switches from keyboard to gamepad.

## Examples

Add a file to `examples/` that works when pasted into a new place.

- **Settings menu.** Let the player choose Automatic or a fixed level, using `Quality:set` and `Quality:stop`.
- **Distant characters.** Update a crowd less often the further away it is, using `Work.interval`.
- **Camera shake** that respects `Comfort.reducedMotion`.

## Functions

- **`Calls.throttlePer(seconds, callback)`.** Like `throttle`, but with a separate limit for each first argument, such as a player. It must not keep players in memory after they leave.
- **`Calls.remember(seconds, callback)`.** Keep a result for a while instead of asking again. Decide what happens when the call errors.
- **`jitter` for `Calls.retry`.** Vary the waits a little, so that many servers do not all retry at once. The tests need a way to control the randomness.
- **`Input.label(keyCode)`.** Return the right name or picture for a key, using `UserInputService:GetStringForKeyCode` and `GetImageForKeyCode`.
- **Progress for `Work.spread`**, for loading bars.

## Project

- **Type checks.** Add a step to `lune/check.luau` that checks types with Roblox's own type definitions.
