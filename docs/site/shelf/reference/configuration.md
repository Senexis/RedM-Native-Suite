# Configuration

`native-shelf/config.lua` has no settings of its own, only the library's. The goods and the store
mode aren't config: a resource sets them with
[`NativeShelf.AddItem` and `NativeShelf.SetMode`](/shelf/pages/items).

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_shelf_debug 1` | Turns on [debug warnings](/shelf/guide/debugging#debug-mode). |
| `native_shelf_trace 1` | Prints every key and mode set and every shelf event to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.
