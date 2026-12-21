# Configuration

Server owners set the book's settings in `native-ledger/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.loadTimeoutMs` | `10000` | How long the book's assets (its model, flow block, anim scene and sounds) may take to load; after that the book closes with `"error"`. |
| `Config.openTimeoutMs` | `6000` | How long the open anim may take to reach the book; after that the book closes with `"error"`. |
| `Config.closeTimeoutMs` | `4000` | How long the close anim may play before the book is taken away anyway. |
| `Config.cameraFovDeg` | `55.0` | The camera's field of view while reading, in degrees. |
| `Config.cameraEaseMs` | `1000` | How long the camera takes to ease back when the book closes. It cuts in with no ease. |
| `Config.notifyDurationMs` | `4000` | How long the notice stays that tells the player why the book doesn't open or closed. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset. An
open's `interrupts` option changes them for that open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_ledger_debug 1` | Turns on [debug warnings](/ledger/guide/debugging#debug-mode). |
| `native_ledger_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-ledger/config.lua`:

| Setting | Default | Meaning |
| --- | --- | --- |
| `startingFunds` | `250` | The camp's funds when the resource starts, in dollars. |
| `donationDollars` | `25` | What `/ledger donate` gives when it names no amount. |
| `bookDistanceM` | `0.9` | How far in front of the player the book lies, in meters. |
| `bookHeightM` | `1.066` | How high above the floor the book lies. |
| `tableModel` | `"p_crate03x"` | The prop the book lies on, or `false` for none. |
