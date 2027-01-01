# Recipes

Working answers to one problem each, ready to paste into a game. People and AI assistants both read them, so each one has to run as it is.

Put [AdaptKit](../README.md#install) in `ReplicatedStorage` first. The top of every file says what it does, when to use it, where to put it and where it has been tried.

## Share one

Solved something in your own game that others would run into? Add it here.

1. Create `recipes/<short-name>.client.luau`, or `.server.luau` for the server.
2. Start it with these four lines:

   ```lua
   -- Recipe: What it does
   -- Use when: The problem someone has when they need it
   -- Put in: Where it goes, and as which kind of script
   -- Tried on: The devices or simulated devices you ran it on
   ```

3. Run it in a new, empty place. `Tried on` has to be true.
4. Run `lune run check` and open a pull request.

A recipe should solve one problem, use AdaptKit where it helps, and need nothing else installed. Improving an existing recipe, or trying one on another device and adding it to `Tried on`, is just as welcome.
