# Contributing

Thank you for helping. You do not need to ask first for a fix, a [Chaos Pack event](docs/chaos-pack.md#make-your-own), a [recipe](recipes/README.md) or a task from [docs/first-tasks.md](docs/first-tasks.md), but leave a comment on its issue if there is one, so that two people do not make the same thing. For a new module, open an issue so we can agree on the shape before you spend time on it.

## Make an event without installing anything

Change the starter event in the demo place with Roblox Studio, then share it from your browser. [Make your own](docs/chaos-pack.md#make-your-own) goes through it step by step, and you can skip the set up below.

## Set up

For everything else:

1. Install [Rokit](https://github.com/rojo-rbx/rokit).
2. Fork and clone this repository, then run `rokit install` inside it. Say yes when it asks whether to trust each tool. On Windows you may have to restart before the tools are found.
3. Run `lune run check`. It checks formatting, looks for mistakes, runs the tests, checks the events and the docs, and builds `build/AdaptKit.rbxm` and `build/AdaptKitDemo.rbxl`.

Use `lune run test Calls` to run one module's tests (the name has to match exactly), and `stylua src demo tests lune recipes` to format.

## Where things are

- `src/<Module>.luau`: the public modules.
- `src/internal/env.luau`: the only way the modules reach the engine, so that the tests can run without Roblox. The Chaos Pack's events and its `Banner.luau` are the exceptions.
- `src/ChaosPack/events/`: one file for each event. Everything an event wants undone goes through its `round`.
- `demo/`: a small game that uses all of it. Open `build/AdaptKitDemo.rbxl` to play it. `demo/events/MyEvent.luau` is the starter that people copy, so keep it short.
- `recipes/`: working scripts to paste into a game.
- `tests/<Module>.spec.luau`: the tests. `tests/fakes.luau` has stand-in services and a clock that moves only when a test says so.

## What makes a good change

- It adds something fun to the Chaos Pack, makes a game's structure easier to follow, or helps a game adapt to a player, a device or a failure. General table or string helpers belong in another library.
- It does not repeat something Roblox already does.
- It has a test that fails without the change. Events and recipes do not need one, but they have to be played in Studio.
- New public functions have a comment in the code and an entry in `docs/modules.md` and `docs/ai-guide.md`.
- Anything that connects to an event gives the caller a way to stop it.

If your change is an event, touches `env.luau` or `Banner.luau`, or depends on how the engine behaves, try it in Studio too and say in the pull request which devices you tried.

You can use AI tools, and [AGENTS.md](AGENTS.md) has notes for them. Understand and test what you send: you will be the one answering questions about it.
