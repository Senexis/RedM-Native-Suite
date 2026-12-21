# Configuration

Server owners set the table HUD's settings in `native-minigames/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.flowTimeoutMs` | `5000` | How long we wait for the game to load the HUD's or the menu's flow block before giving up on showing it. |
| `Config.hudContext` | `"HUD_CTX_IN_MINIGAME"` | The HUD context turned on while a table shows; `false` turns none on. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_minigames_debug 1` | Turns on [debug warnings](/minigames/guide/debugging#debug-mode). |
| `native_minigames_trace 1` | Prints a line for each table and fillet prop screen that opens to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-minigames/config.lua` holds the games' settings:

| Setting | Default | Meaning |
| --- | --- | --- |
| `poker.seats` | `5` | How many seats play: you and the bots, up to six. |
| `poker.cardSet` | `1` | The look of the cards when `/poker` names none, from 1 to 9. |
| `poker.buyInCents` | `2000` | What each seat sits down with, in cents. |
| `poker.smallBlindCents`, `poker.bigBlindCents` | `25`, `50` | The blinds, in cents. |
| `poker.turnMs` | `20000` | How long your turn lasts before the example checks or folds for you. |
| `poker.botThinkMs` | `1500` | How long a bot thinks before it acts. |
| `poker.controls` | `INPUT_MINIGAME_POKER_FOLD`, `_BET` and `_CHECK_FOLD` | The controls of your turn's prompts: `fold`, `call` and `raise`. |
| `dominoes.tileSet` | `1` | The look of the tiles when `/dominoes` names none, from 1 to 6. |
