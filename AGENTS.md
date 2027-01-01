# Working on AdaptKit

This is for AI assistants changing this repository. To use AdaptKit in a game, read [docs/ai-guide.md](docs/ai-guide.md) instead.

- Read [CONTRIBUTING.md](CONTRIBUTING.md) first. It says where things are and what makes a good change.
- `lune run check` has to pass. Run `stylua src demo tests lune recipes` to format.
- Reach the engine only through `src/internal/env.luau`. The tests replace it, and they cannot run without that. The Chaos Pack's events and `Banner.luau` are the exceptions, and have to be played in Studio instead.
- An event does everything it wants undone through its `round`. [docs/chaos-pack.md](docs/chaos-pack.md#make-your-own) lists the calls.
- Write the test first and see it fail. Use the clock in `tests/fakes.luau`, never a real wait.
- Look up Roblox APIs in the current documentation instead of relying on memory.
- A new public function goes in `docs/modules.md` and `docs/ai-guide.md`. The check fails without both.
- Only claim a device in `Tried on` or a pull request if it was really used.
- Keep a pull request to one change.
- Before opening an issue or pull request, show it to the person you work for and get their agreement. They need to understand it, because they will answer the review. Never open one just to raise a count.
