# Debugging

## Warnings

An item, category or folder that isn't valid prints a warning in the F8 console that says what is
wrong and what the satchel did about it:

| Warning | It means |
| --- | --- |
| An item needs an id, a string or a number | The item is left out. |
| ... has a key of the wrong type | That key is ignored; the rest of the item shows. |
| Another resource has a category (or folder) with this id | Ids of categories and folders are shared by every resource; pick another. |
| The satchel has room for 11 tabs | The open asked for more tabs than the game shows; the rest are left out. |
| The satchel has room for ... rows here | A tab or folder holds more items than the game's grid; the rest are left out. |

## Debug mode

`setr native_satchel_debug 1` (or `NativeSatchel.SetDebug(true)` from your resource) also warns
about things that work but are probably not meant: keys the satchel doesn't know, an
`itemDatabase` name the game has no item for, pictures that didn't load in time, and an `OpenFor`
from the server that didn't open the satchel.

## Tracing

`setr native_satchel_trace 1` prints the satchel's own steps to the F8 console.

## Common problems

| You see | It means |
| --- | --- |
| `Open` returns `false, "empty"` | No tab belongs to the inventories the open asked for. |
| `Open` returns `false, "open"` | The satchel is already open, or opening. |
| `Open` returns `false, "canceled"` | A `"before"` handler of the `open` event [canceled it](/satchel/reference/events). |
| `Open` returns `false, "busy"` | The game didn't launch the satchel, such as while another UI app is up. |
| `Open` returns an interrupt's name, such as `"water"` | That [interrupt](/lib/guide/interrupts) holds. Change it with `NativeLib.SetInterrupt` in the resource's `config.lua`, or for one open. |
| An item doesn't show | Its count is 0, it is `folderOnly` in a folder that isn't open, or its tab isn't in this open. |
| An extra prompt doesn't show | The item has no `extra1` or `extra2` (from its own keys or the open's `prompts`), or its slot is off (`extra1Enabled = false` hides it unless `extra1Visible = true`). In an open folder's list the game draws nothing on X / RT, so `extra2` moves to Z / LT there, or is left out when the item has an `extra1`. Debug mode warns about a prompt the game can't draw. |
| A prompt doesn't show | The item's own key hides it (`drop = false`, ...), or the item has both a select and a hold prompt: the game draws one at a time, the hold. |
