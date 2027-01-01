# First tasks

Each of these is small enough for one pull request. You do not need to ask first. If there is an [issue](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues) for it, comment there so that two people do not do the same work.

## No code needed

- **Device report.** Try AdaptKit on a real phone, tablet, console, TV or VR headset. Report the device and what the [button prompt recipe](../recipes/button-prompt.client.luau) shows. So far it has only been tried on a PC and with Studio's device simulator.

## Chaos Pack events

An event is one small file. [Make your own](chaos-pack.md#make-your-own) explains how, and your own idea is as good as these:

- **Hot potato.** One player holds a ticking bomb and passes it on by touch. Needs two players.
- **Freeze tag.** Someone is it. Whoever they touch is frozen until a friend frees them.
- **Tornado.** It wanders around and throws loose parts and players about.
- **Strong wind.** Everyone is pushed the same way, and the wind turns.
- **Giant chickens.** They chase players. Build them from parts.
- **Treasure hunt.** A chest hides somewhere, and each player is told whether they are getting warmer or colder.
- **Dance floor.** Glowing tiles, and points for standing on the right color. No flashing.
- **Boulder run.** Huge rocks roll through the map.
- **Bubbles.** Players float up in one until it pops.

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
