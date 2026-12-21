# Hiding the wallet

`NativeLib.SetWalletHidden(true)` adds the game's `HUD_CTX_IN_GUARMA_AND_BROKE` HUD context, which
should hide the cash, gold and token display (always zeros in RedM). The context stays while any
running resource hides the wallet, and goes when none does or when `native-lib` stops. It is off
by default.

## Setup

1. Update `native-lib` from `main`, and `ensure` it plus `native-abilities`, `example-abilities`,
   `native-satchel` and `example-satchel` (any others you have that open a UI app are welcome).
2. Pick one suite resource to hide the wallet, say `native-abilities`: add
   `NativeLib.SetWalletHidden(true)` at the end of its `config.lua`. Leave every other config as
   it is.
3. Before restarting, note where the cash/gold display shows now: press the HUD reveal key, and
   open the abilities page and the satchel once. WA1 to WA6 compare against this.

Report each step's ID with what you saw. Screenshots help where the display still shows.

| ID | Do | Expect |
| --- | --- | --- |
| WA1 | `restart native-abilities` in the server console. Look at the HUD, then press the HUD reveal key. | No cash, gold or token display anywhere on the HUD. Note anything else the context hid or showed (a Guarma-only element, the radar, prompts). |
| WA2 | Open and close the weapon wheel, then the satchel (`/satchel_example`). | Note where the wallet still shows, if anywhere (for example the satchel's header). |
| WA3 | `/abilities` (the abilities page). | Note whether the page still shows cash/gold/tokens. Expected that some UI apps still do; tell me which. |
| WA4 | Open a shop (`/general_store` or any shop menu) and the catalog, if you run them. | Note whether their wallet shows. |
| WA5 | Die and respawn, then press the HUD reveal key. | Still hidden after the respawn. If it shows again, say so (the game may reset HUD contexts on respawn). |
| WA6 | Add `NativeLib.SetWalletHidden(true)` to a second resource's config too (say `native-satchel`), restart it, then `stop native-abilities`. Press the HUD reveal key. | Still hidden: the satchel still hides it. |
| WA7 | `stop native-satchel`. Press the HUD reveal key. | The wallet shows again (zeros), as in setup step 3. |
| WA8 | `ensure native-satchel` (still hiding), then `restart native-lib` and `ensure` everything again. Press the HUD reveal key right after `native-lib` stops, before the others start again. | Shows while `native-lib` is stopped, hidden again once `native-satchel` is running. |
| WA9 | Put `NativeLib.SetWalletHidden("yes")` in a config and restart that resource. | One `NativeLib.SetWalletHidden takes true or false` warning in F8, and that resource doesn't hide the wallet. |

Afterward, take the `SetWalletHidden` lines out of the configs again, or keep one if you want the
wallet hidden on your server.

## What to send back

- The IDs that didn't go as expected, with what you saw.
- For WA2 to WA4: every place the wallet still showed while hidden.
- Any `SCRIPT ERROR` lines.
