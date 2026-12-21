# Configuration

Server owners set the card's settings in `native-fishing/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.flowTimeoutMs` | `5000` | How long the card waits for its flow block to load before it gives up. |
| `Config.yieldTo` | `{ apps = { "shop_menu" }, stateMachines = { 0xA872702B } }` | The UI apps and UI state machines the card [steps back for](/fishing/card/card#the-shop-s-cards) while they run: native-shop's menu app, and the state machine of native-shop's cards and native-catalog's item panel. A resource holding the library's `InfoBox` hold always counts. |
| `Config.holdCheckMs` | `250` | How often the card checks for them while it's shown. |
| `Config.resumeDelayMs` | `1000` | How long they must be gone before the card comes back. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_fishing_debug 1` | Turns on [debug warnings](/fishing/guide/debugging#debug-mode). |
| `native_fishing_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-fishing/config.lua` holds how the example shows a catch:

| Setting | Default | Meaning |
| --- | --- | --- |
| `fish` | `false` | The fish `/fish` catches when the command names none, or `false` for a random one. |
| `weightDecimals` | `1` | How many decimals the weight shows. |
| `controls` | `{ keep = "INPUT_CONTEXT_Y", release = "INPUT_CONTEXT_B" }` | The controls of the Keep and Throw Back prompts: E and F on a keyboard. |
