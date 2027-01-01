# First tasks

Each of these is small enough for one pull request. You do not need to ask first. If there is an [issue](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues) for it, comment there so that two people do not do the same work.

## No code needed

- **[Device report](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/7).** Try AdaptKit on a real phone, tablet, console, TV or VR headset. Report the device and what the [button prompt recipe](../recipes/button-prompt.client.luau) shows. So far it has only been tried on a PC and with Studio's device simulator.

## Chaos Pack events

An event is one small file, and all you need is Roblox Studio and a browser. [Make your own](chaos-pack.md#make-your-own) has a starter to change. [Your own idea](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/6) is as good as these:

- **[Hot potato](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/1).** One player holds a ticking bomb and passes it on by touch. Needs two players.
- **[Freeze tag](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/3).** Someone is it. Whoever they touch is frozen until a friend frees them.
- **[Tornado](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/2).** It wanders around and throws loose parts and players about.
- **Strong wind.** Everyone is pushed the same way, and the wind turns.
- **Giant chickens.** They chase players. Build them from parts.
- **[Treasure hunt](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/4).** A chest hides somewhere, and each player is told whether they are getting warmer or colder.
- **[Dance floor](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/5).** Glowing tiles, and points for standing on the right color. No flashing.
- **Boulder run.** Huge rocks roll through the map.
- **Bubbles.** Players float up in one until it pops.

## Recipes

[How to share a recipe](../recipes/README.md#share-one) explains the format. [Your own](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/13) are welcome too.

- **[Settings menu](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/8).** Let the player choose Automatic or a fixed level, using `Quality:set` and `Quality:stop`.
- **Distant characters.** Update a crowd less often the further away it is, using `Work.interval`.
- **[Camera shake](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/9)** that respects `Comfort.reducedMotion`.

## Functions

- **`Calls.remember(seconds, callback)`.** Keep a result for a while instead of asking again. Decide what happens when the call errors.
- **Progress for `Work.spread`**, for loading bars.

## Project

- **[Type checks](https://github.com/AlvaroAbdalla/roblox-adaptkit/issues/12).** Add a step to `lune/check.luau` that checks types with Roblox's own type definitions.
