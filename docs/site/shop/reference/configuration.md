# Configuration

Server owners set how shops feel in `native-shop/client/config.lua`. Shops can still change most
of these with [open options](/shop/menus/navigation#options) and menu keys.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.holdToClose` | `true` | Whether holding Back closes the whole shop, for players who didn't pick their own in the [settings menu](/shop/guide/settings). |
| `Config.holdToCloseLabelMs` | `300` | How long Back is held before the prompt reads "Closing...". |
| `Config.holdToCloseMs` | `1250` | How long Back is held before the shop closes. |
| `Config.allowWalking` | `false` | Whether the player can walk while a shop is open. |
| `Config.orbitCamera` | `false` | Whether the game's orbit camera is used while a shop is open. |
| `Config.closeOnInterrupt` | `"walking"` | Whether a shop closes when an interrupt starts, and doesn't open while one holds: `true`, `false`, or `"walking"` for shops the player can walk in. |
| `Config.busy` | `{ scope = "menu", showDelayMs = 250 }` | What a prompt press makes [busy](/shop/menus/busy) while its handler runs, unless the prompt, row or menu says otherwise (`"menu"`, `"item"` or `false`), and `text`, a game text key for the spinner's default text (nil: "Processing"), and `showDelayMs`, how long a busy lasts before its spinner and grayed rows show. |
| `Config.typeInOptions` | `10` | How many options a row needs for the [Type](/shop/menus/values#typing-a-value) prompt (a range always has it). |
| `Config.rowWarningCount` | `250` | In debug mode, how many rows a menu may have without a warning. |
| `Config.loadingRowAfterMs` | `250` | How long an [items builder that waits](/shop/menus/list-states#builders-that-wait) may take before its menu shows with a Loading row. |
| `Config.prefetch` | `{ delayMs = 250, keepMs = 10000 }` | A row with [`prefetch`](/shop/menus/kept-rows#prefetch) builds the menu it opens once it has had focus for `delayMs`, and those rows show when the menu is entered within `keepMs` (or its own `cache`, when longer). |
| `Config.holdToBuyOverCash` | `25` | Select on a priced row whose total is over this many dollars is [held](/shop/menus/details#buying-is-held); gold is always held. |
| `Config.convertOverCash` | `25` | A cash total over this many dollars gets the [Use Gold](/shop/menus/details#gold) prompt. |
| `Config.dollarsPerGold` | `25` | How many dollars one gold bar is worth when a cash price converts, unless the price sets its own `dollarsPerGold`. |
| `Config.toastDurationMs` | `5000` | How long a toast stays when it sets no duration. |
| `Config.notifyDurationMs` | `4000` | How long a notice stays when it sets no time. |
| `Config.cardDelayMs` | `1500` | How long to wait after the shop closes before a card shows. |
| `Config.settingsMenu` | all `true` | Which rows the core's [settings menu](/shop/guide/settings) shows: `language`, `units` and `holdToClose`; `false` hides one, and a player's earlier pick for a hidden `holdToClose` no longer counts. |
| `Config.bindKeyHoldMs` | `250` | How long a bound key is held when it sets no hold time. |

## Library settings

`client/config.lua` calls the method of each [library setting](/lib/guide/settings) the shop
changes; every other one keeps the library's default (`SetSlowWarningMs`, `SetWatchIntervalMs`, which also sets
how often a bound key is checked while no shop is open, `SetLaunchWaitMs` and `SetUnit`, which the
[formats](/shop/guide/formatting#units) use). Change or add a call there to change one for the shop
only, such as `NativeLib.SetUnit("measurements", true)`.

The shop's [interrupts](/lib/guide/interrupts) are the `"menu"` preset. An open's `interrupts`
option sets them for one shop, and `closeOnInterrupt` says whether they close it. The shop also
reads one check of its own there:

| Interrupt | Default | When |
| --- | --- | --- |
| `idle` | `false` | No input for this many ms, such as `120000`; `false` for never. Closes any shop, whatever `closeOnInterrupt` says. |

## Convars

| Convar | Meaning |
| --- | --- |
| `native_shop_debug 1` | Turns on [debug warnings](/shop/guide/debugging#debug-mode) for every resource. |
| `native_shop_trace 1` | Prints the core's own steps to the F8 console. |
| `native_shop_damage_check` | How damage is noticed: `event` (default), `natives` or `health`. |
| `native_shop_combat_check` | What counts as combat: `enemies` (default), `game` or `either`. |
| `native_shop_language` | The language of texts that server scripts [translate](/shop/guide/translations#server-scripts) (`en` by default). |

Set them with `setr` in `server.cfg`, or in the client console.
