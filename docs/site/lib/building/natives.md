# UI Natives

`NativeLib.Natives` is the layer between the suite and the game's UI natives: one function for
each native in the UI namespaces, with the native's name, what the game's scripts show it does,
and the structs it takes in its docblock. Every suite resource calls the UI natives through it, and
your own resource can too, for a piece of UI the suite doesn't cover.

| Table | Natives | For |
| --- | --- | --- |
| `NativeLib.Natives.UiApps` | UIAPPS | Launching, closing and asking about UI apps (`shop_menu`, `hud_quick_select`, ...) |
| `NativeLib.Natives.UiEvents` | UIEVENTS | The event queues UI apps post the player's input to |
| `NativeLib.Natives.UiStateMachine` | UISTATEMACHINE | Flow blocks and the state machines that run on them |
| `NativeLib.Natives.UiFeed` | UIFEED | Tickers, toasts, shards, help texts and the other feed messages |
| `NativeLib.Natives.UiStickyFeed` | UISTICKYFEED | Alerts that stay on screen until the player answers |
| `NativeLib.Natives.UiLog` | UILOG | The pause menu's log: missions, objectives and their entries |
| `NativeLib.Natives.GamerTag` | HUD | The name, icons and health bar drawn over a ped's head |
| `NativeLib.Natives.UiPrompt` | UIPROMPT | World prompts: their modes, text, contexts, groups and what they read back |
| `NativeLib.Natives.Databinding` | DATABINDING | The data tree the game's UI files read |

The [reference](/lib/reference/api/natives) lists every function.

## What the layer does for you

- **Names or hashes.** A parameter the game takes as a hash takes a name too
  (`"shop_menu"`), and the layer hashes it.
- **Real booleans.** Yes-or-no natives give `true` or `false`, never `1` or `0`.
- **Floats.** Float parameters are passed as floats, so a whole number can't reach the game as
  NaN.
- **Structs.** Natives that read a struct take a [DataView](/lib/reference/api/native-lib#nativelib-dataview),
  and the docblock gives its byte offsets.
- **By name first.** When a native has a by-name twin and a `_BY_HASH` twin, the layer wraps the
  by-name one. Those functions take the name, such as `UiApps.IsRunning("shop_menu")`.

```lua
local UiApps <const> = NativeLib.Natives.UiApps
local Databinding <const> = NativeLib.Natives.Databinding

if UiApps.CanLaunch("shop_menu") then
    UiApps.Launch("shop_menu", "entry")
end

local root = Databinding.AddDataContainerFromPath("", "my_screen")
Databinding.AddDataString(root, "title", "General Store")
```

## The higher-level modules

Most UI work is easier one level up: [`NativeLib.App`](/lib/reference/api/ui#nativelib-app)
waits for a launch the game blocks, [`NativeLib.Flow`](/lib/reference/api/ui#nativelib-flow)
requests and enters flow blocks, [`NativeLib.Bind`](/lib/reference/api/ui#nativelib-bind)
keeps a databinding tree in step with a table, and [`NativeLib.Feed`](/lib/building/feed) fills
the feed's structs from options. They all call this layer.

::: warning Unverified facts
Facts the game's scripts suggest but no in-game test has checked are marked **(unverified)** in
the reference. A few UI natives had no visible effect in the run, such as the Total Take rows and
the entry pin; their docblocks say so.
:::
