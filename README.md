# AdaptKit for Roblox

![A flying saucer shines its beam on the demo's map, under a banner that says: Abduction. Outrun the flying saucer!](docs/images/abduction.jpg)

Surprise events for your Roblox game, and the small, tested parts that hold it together.

**Try it now:** download `AdaptKitDemo.rbxl` from the [latest release](https://github.com/AlvaroAbdalla/roblox-adaptkit/releases/latest), open it in Roblox Studio and press Play.

## Chaos Pack

Coins rain, lava rises, and a flying saucer picks people up. Players vote on what happens next, and everything is put back afterwards.

One Script runs it:

```lua
local ChaosPack = require(game:GetService("ReplicatedStorage").AdaptKit.ChaosPack)

ChaosPack.new({ every = 60, vote = 10 }):start()
```

One LocalScript shows the events and the votes:

```lua
local AdaptKit = game:GetService("ReplicatedStorage"):WaitForChild("AdaptKit")
require(AdaptKit:WaitForChild("ChaosPack")).show()
```

An event of your own is one small file, and the demo has a [starter to change](docs/chaos-pack.md#make-your-own). The [Chaos Pack guide](docs/chaos-pack.md) also has the list of events and the options.

## Also included

Use any of these without the others. There are no dependencies.

**Keep your code readable.** `App` starts your ModuleScripts in order and can print that order. `Routes` lists everything the client and server send each other, and checks it on arrival:

```lua
local AdaptKit = require(game:GetService("ReplicatedStorage"):WaitForChild("AdaptKit"))

return AdaptKit.Routes.new("Shop", {
	buy = { from = "client", args = { "string", "number?" }, every = 0.5 },
	sold = { from = "server", args = { "string" } },
})
```

**Suit every player.** Prompts that match a keyboard, gamepad, touchscreen or TV remote, menus that fit the screen, and effects that turn down on a slow device.

| Module | Use it to | Runs on |
|---|---|---|
| [`ChaosPack`](docs/chaos-pack.md) | Surprise players with events they vote for | Client and server |
| [`App`](docs/modules.md#app) | Start ModuleScripts in the right order | Client and server |
| [`Routes`](docs/modules.md#routes) | List and check what client and server send | Client and server |
| [`Input`](docs/modules.md#input) | Match prompts and controls to keyboard, gamepad, touch or TV remote | Client |
| [`Screen`](docs/modules.md#screen) | Pick layouts and scale interfaces for phones, monitors and TVs | Client |
| [`Comfort`](docs/modules.md#comfort) | Respect reduced motion and background transparency settings | Client |
| [`Quality`](docs/modules.md#quality) | Turn your own effects down when a device struggles | Client |
| [`Work`](docs/modules.md#work) | Spread heavy work across frames | Client and server |
| [`Calls`](docs/modules.md#calls) | Handle failures, slow replies and repeated calls | Client and server |

The [demo](demo) is a small game built this way.

## Install

**In Roblox Studio:** download `AdaptKit.rbxm` from the [latest release](https://github.com/AlvaroAbdalla/roblox-adaptkit/releases/latest) then right-click `ReplicatedStorage` in the Explorer and choose **Insert from File**. If that option is missing, drag the file into the Studio window and move `AdaptKit` into `ReplicatedStorage`.

**With Rojo:** copy `src` into your project and name the folder `AdaptKit`.

## Recipes

[Recipes](recipes) are working scripts for one problem each, such as [button prompts](recipes/button-prompt.client.luau), [effects that suit slow devices](recipes/effect-quality.client.luau) and [limiting a RemoteEvent](recipes/limit-remote.server.luau). You can [add your own](recipes/README.md#share-one).

## Use it with an AI assistant

Add AdaptKit to your game, then tell Claude or another assistant:

> Read https://raw.githubusercontent.com/AlvaroAbdalla/roblox-adaptkit/main/docs/ai-guide.md and use AdaptKit to make my shop menu work on phones and consoles.

The [guide](docs/ai-guide.md) has the whole API and the mistakes to avoid on one page.

## Help out

The easiest way in is to [make an event for the Chaos Pack](docs/chaos-pack.md#make-your-own): one file with your name on it, made in Roblox Studio and shared from your browser. Recipes, functions, fixes and device reports are welcome too. [CONTRIBUTING.md](CONTRIBUTING.md) explains how, and [docs/first-tasks.md](docs/first-tasks.md) lists small things to start with.

## License

[MIT](LICENSE). Free to use in any game, including paid ones.
