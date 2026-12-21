# Configuration

Server owners set the board's browse settings in `native-bounties/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.playSounds` | `true` | Whether browsing plays the game's sounds as the focus moves. |
| `Config.highlight` | `true` | Whether browsing lights up the focused slot's prop and plays the game's selection effect, when `Open` names the props. |
| `Config.camera` | `true` | Whether browsing takes the game's camera at the board, when `Open` names the props: a view of the three posters from in front of the middle one, and a close view of the focused poster for **Read**. |
| `Config.loadTimeoutMs` | `10000` | How long the board's flow block, and a poster's texture dictionary, may take to load. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_bounties_debug 1` | Turns on [debug warnings](/bounties/guide/debugging#debug-mode). |
| `native_bounties_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-bounties/config.lua` holds the example's board:

| Setting | Default | Meaning |
| --- | --- | --- |
| `command` | `"bounties_example"` | The example's command. |
| `boardImap` | `"MP007_VALENTINE_BOUNTYBOARD"` | The map piece the example loads for the board. |
| `boardPosition` | `vector3(-272.5, 805.19, 120.16)` | Where the board stands, beside Valentine's sheriff office. |
| `posters` | Three places | Each slot's poster prop: its `model` (`01x`, `02x`, `03x`), `position` and `headingDeg`, where the example stands them on this board. |
| `posterSearchM` | `0.5` | How far from each place the example looks for the map's prop before it stands its own. |
| `showDistanceM` | `40.0` | How near the player must be for the board to show. |
| `useDistanceM` | `2.5` | How near the player must be to use it. |
| `checkIntervalMs` | `500` | How often the example checks the player's distance while away. |
| `noticeMs` | `4000` | How long the example's notices show. |
