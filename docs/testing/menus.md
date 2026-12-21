# Menus

Round 3 of the Menus group (`/demos`, Menus): what rounds 1 and 2 left open. Both are logged in
[in-game-results.md](../notes/in-game-results.md) (Menus 1 and 2); round 2 passed the fixes, the
catalog pages but one, the shopkeeper, the interrupts with Walking on and the player settings.

Setup as in the [README](README.md), with `setr native_shop_trace 1` (close reasons print as
"The player was interrupted (...)"). Every menu opened by command restores its remembered focus,
so check where the focus is before counting rows.

| Id | Do | Question |
| --- | --- | --- |
| MR2 | Settings > Demos > Debug Warnings off, `restart base-demos`, then `/demos events`, tab Before, Slow Handler, Run | Nothing printed? Debug Warnings on again. (Round 1's MC8.) |
| MR8 | `/catalog_example counter`, Weapons, the Springfield Rifle: Select, then Sights, Scopes and Stocks | The camera moves to each part as you focus its rows? (Round 2: the rifle and "Customize" show, Back works, but the camera stayed put; open, not fixed yet.) |
| IT3 | Steps & Dialogs > Close When Idle, with a controller: only tilt the right stick every few seconds | It stays open (at least 20 seconds)? |
| IT6 | Close When Idle, Alt+Tab to another window for 15 seconds, then back (by hand) | It closed with **"Closed because you were idle."** and `(idle)` in the trace? (Round 2 saw the notice after an idle close, not the Alt+Tab.) |
| ME2 | the catalog book (`/catalog_example`): turn to Horses & Tack | The horse's picture shows? (Round 2: a large blank area; open, not fixed yet. Prices and Stamps passed.) |
| PS10 | Settings > General > Hold to Close Off, then relog and open Settings > General | Still Off? (Kept over a reopen and Restore Default passed.) On again afterward. |
| PS13 | optional: stop the server, set `Config.settingsMenu.language = false` in native-shop/client/config.lua, start it, Settings > General | No Language row? Set it back to `true` afterward. |

## Questions

- **MR5:** does a hold that ends on the confirmation feel right, now that letting go does nothing?
- **IT5:** round 2 found that typing in the chat doesn't count as input: the shop closed as idle
  while the player typed. Should it keep a shop open? The core can count it itself. (A held key
  doesn't count after its press either, IT4 in round 1: say if it should.)
- **PS5b:** the "Closing..." key box looked flat light gray, with no fill seen in screenshots half
  a second apart. Does it fill by eye?
