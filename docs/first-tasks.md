# First tasks

Each of these is small enough for one pull request. Comment on the matching issue, or open one, before you start, so two people do not do the same work.

## No code needed

- **Device report.** Try AdaptKit on a real phone, tablet, console, TV or VR headset. Report the device and what the [button prompt recipe](../recipes/button-prompt.client.luau) shows. So far it has only been tried on a PC and with Studio's device simulator.

## Recipes

[How to share a recipe](../recipes/README.md#share-one) explains the format. Your own ideas are welcome too.

- **Settings menu.** Let the player choose Automatic or a fixed level, using `Quality:set` and `Quality:stop`.
- **Distant characters.** Update a crowd less often the further away it is, using `Work.interval`.
- **Camera shake** that respects `Comfort.reducedMotion`.

## Functions

- **`Calls.throttlePer(seconds, callback)`.** Like `throttle`, but with a separate limit for each first argument, such as a player. A key is forgotten once its time has passed, so players who leave do not stay in memory.
- **`Calls.remember(seconds, callback)`.** Keep a result for a while instead of asking again. Decide what happens when the call errors.
- **`jitter` for `Calls.retry`.** Vary the waits a little, so that many servers do not all retry at once. The tests need a way to control the randomness.
- **Progress for `Work.spread`**, for loading bars.

## Project

- **Type checks.** Add a step to `lune/check.luau` that checks types with Roblox's own type definitions.
