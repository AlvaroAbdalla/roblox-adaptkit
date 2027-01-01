# Contributing

Thank you for helping. You do not need to ask first for a fix, an example or a task from [docs/first-tasks.md](docs/first-tasks.md). For a new module, open an issue so we can agree on the shape before you spend time on it.

## Set up

1. Install [Rokit](https://github.com/rojo-rbx/rokit).
2. Fork and clone this repository, then run `rokit install` inside it.
3. Run `lune run check`. It checks formatting, looks for mistakes, runs the tests and builds `build/AdaptKit.rbxm`.

Use `lune run test Calls` to run one module's tests, and `stylua src tests lune examples` to format.

## Where things are

- `src/<Module>.luau`: the public modules.
- `src/internal/env.luau`: the only file that touches the engine directly. Everything else goes through it, so the tests can run without Roblox.
- `tests/<Module>.spec.luau`: the tests. `tests/fakes.luau` has stand-in services and a clock that moves only when a test says so.

## What makes a good change

- It helps a game adapt to a player, a device or a failure. General table or string helpers belong in another library.
- It does not repeat something Roblox already does.
- It has a test that fails without the change.
- New public functions have a comment in the code and an entry in the README.
- Anything that connects to an event gives the caller a way to stop it.

If your change touches `env.luau`, or depends on how the engine behaves, try it in Studio too and say in the pull request which devices you tried.

You can use AI tools, but understand and test what you send.
