# Opening

The player opens the satchel with the satchel key, held for a moment
(`Config.openControl` and `Config.openHoldMs`; `false` turns the key off). Your resource opens it
with:

```lua
CreateThread(function()
    local ok, reason = NativeSatchel.Open({
        inventories = { "player", "horse" }, -- what it shows, { "player" } by default
        category = "horse",                  -- the tab it opens on, the first by default
    })
end)
```

![The satchel on its Horse Cargo tab, after the player's tabs: a Horse Reviver with a count of 4 and a meat item](/screenshots/satchel/horse.webp)

Call `Open` from a thread: it waits for the game's texts and pictures. It returns `false` and a
reason when it doesn't open: `"open"` (it is open already), `"disabled"` (a resource turned the
suite's UIs off), `"empty"` (no tab for those inventories), `"canceled"` (a `"before"` handler said
no), `"busy"` (the game didn't launch it), or the name of one of the suite's interrupts, such as
`"dead"` or `"water"`.

| Option | Is |
| --- | --- |
| `inventories` | The inventories it shows. The game hides the tab bar when the satchel has one tab, so open another inventory with the player's: `{ "player", "stash" }`. |
| `category` | The tab it opens on. |
| `mode` | `"shop"` for a shop's sell screen: no slow motion, the value panel shows, no item preview. |
| `title` | Its title in place of "Satchel", for this open. |
| `interrupts` | The interrupts for this open, over the config's: a table of name to `true`, `"open"`, `"close"` or `false`, or `false` to turn them all off. |
| `prompts` | [Prompt keys](./prompts#prompts-for-one-open) every item of an inventory gets for this open, by inventory: `{ stash = { extra1 = "Take" } }`. |

![The satchel in shop mode on the Provisions tab: the focused Bread Chunk's Value line reads 25¢, with the stack's 75¢ total value above it, over its Carrying 3 of 10 footer](/screenshots/satchel/shop-value.webp)

`NativeSatchel.Close()` closes it and `NativeSatchel.IsOpen()` says whether it is open. A server
script opens and closes it for a player with the server API:

```lua
-- fxmanifest.lua
server_script "@native-satchel/server/api.lua"

-- server
NativeSatchel.OpenFor(source, { inventories = { "player", "stash" } })
NativeSatchel.CloseFor(source)
```

![The satchel opened with the player's and the stash's inventories, on the Stash tab after the player's tabs: Bread Chunk, a whiskey bottle and a pelt, with the slots past the stash's capacity locked](/screenshots/satchel/stash.webp)

## Interrupts

The satchel follows the suite's [interrupts](/lib/guide/interrupts): it doesn't open (and
closes) while the player is dead, restrained, on a mounted gun, carrying something, swimming or in
deep water, falling, climbing, ragdolled, fighting hand to hand, hanging on to or getting into a
vehicle, while the cinematic camera shows, or while the shop menu or abilities UI runs. It also
closes when the screen fades to black. It doesn't open (but stays open) while the
player is looting, in a scenario, inspecting, spectating or caring for a horse. It opens on
horseback and in a fight, and damage doesn't close it. Change them with `NativeLib.SetInterrupt` in
`config.lua`, or for one open with its `interrupts` option.
