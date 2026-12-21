# Wheel displays on load: abilities, rank and honor, round 3

The displays outside the abilities page, the rank bar and the honor bar are now written as soon
as their resource starts (which is the same as game load, as the resources start on join), not
the first time something opens or sets them. Each starts on a default until a resource sets it:

- Abilities: every loadout slot empty and none locked, for the HUD's card indicators and the
  loadout in the weapon wheel.
- Rank: rank 1, with the player's name as the header over the meter.
- Honor: the middle level (9, the first good level).

Round 1 (WD7, WD10, WD11, WD14, WD15) and round 2 (the weapon wheel halves of the abilities page
steps WD8 and WD9) passed and are logged in [in-game-results.md](../notes/in-game-results.md).
Left: the fresh-join steps WD1-WD6, the HUD indicator halves of WD8 and WD9, the honor steps WD12,
WD13, WD16 and WD17, and the steps that need the HUD reveal key (WD3, WD4, WD8, WD9, WD12, WD13,
WD16), which the test driver can't press.

## Setup

1. Update `native-lib`, `native-abilities`, `native-rank`, `native-honor` and the examples
   `example-abilities`, `example-rank` and `example-honor` from `main`.
2. In `server.cfg`, `ensure` the three `native-*` resources, but **not** the three examples yet.
3. Join the server fresh (quit RedM and reconnect), so nothing ran before the resources started.

Report each step's ID with what you saw. A screenshot helps for WD1-WD4. WD1-WD6 need this fresh join, so run them first, before
the examples.

## Right after joining, examples not running

| ID | Do | Expect |
| --- | --- | --- |
| WD1 | Without opening any menu, hold the weapon wheel open. | The rank bar at the top left shows a shield with **1**, your player name as the header, and an empty meter. Your real name, not "Player 1" (the client's placeholder right after joining; the name now comes from the server). |
| WD2 | Same wheel. Look for the ability card loadout in the wheel. | Four empty card slots (card backs), none with a lock. Note whether the loadout shows at all, and whether it shows faded or at full strength. (With `example-abilities` running, the passive slots lock at ranks 10, 20 and 40 by its `Config.slotRanks`, so this needs the examples off.) |
| WD3 | Close the wheel and look at the HUD for the ability card indicators. Also press the HUD reveal key. | The indicators show, with no card worn. Note where they sit, and whether they show all the time or only on the reveal key. |
| WD4 | Press the HUD reveal key (it also shows the honor bar's slot). | If the honor bar shows, its icon sits in the middle (the first good, white icon), not at an end. If the reveal key doesn't show it, say so; WD12 checks the middle with the example. |
| WD5 | Hold the weapon wheel and look for the Ability Cards prompt. Press it. | The abilities page opens with all four slots empty and none locked. Close it. |
| WD6 | Hold the wheel open again. | The rank bar and loadout look exactly as in WD1 and WD2 (opening the page didn't change them). |

## With the examples

Run `ensure example-abilities`, `ensure example-rank` and `ensure example-honor` in the server
console. (Round 1 saw the rank bar show the example's rank 1 shield on the wheel and the loadout
with slot 1 a card back and slots 2-4 locked at ranks 10, 20 and 40.)

| ID | Do | Expect |
| --- | --- | --- |
| WD8 | `/abilities_admin rank 10` first (at rank 1 the example locks every passive slot), then `/abilities_admin give horseman`, `/abilities`, put Horseman in the 1st Passive slot and close. Press the HUD reveal key. | The HUD's ability card indicators show Horseman in that slot. (The weapon wheel's loadout passed.) |
| WD9 | `/abilities_admin take horseman` with the page closed. Press the HUD reveal key. | Horseman is gone from the HUD indicators, without opening the page. (The wheel passed.) Then `/abilities_admin rank 1`. |
| WD12 | `/honor 16`, then `/honor clear`, then `/honor show 3000`. | After `clear` the icon moves back to the middle (level 9), as it starts. |
| WD13 | `/honor 3`, then `restart example-honor`, then `/honor show 3000`. | After the restart the icon is back in the middle. |

## Restarting the suite resources

| ID | Do | Expect |
| --- | --- | --- |
| WD16 | `stop example-honor`, then `restart native-honor`, then `ensure example-honor` and `/honor show 3000`. | The icon is in the middle. |
| WD17 | `stop native-honor`. | Nothing breaks; F8 shows no error. (It writes the game's own 0 back, which looks like level 9.) |

## If something doesn't show

- If the rank bar or loadout only appears after a menu or the page has been opened once, say
  which: that means the wheel reads them only at some later point and the resource needs another
  hook (for example writing again on the first wheel open).
- If WD3 shows nothing even with the examples, the HUD's ability card slot
  (`HUD_VISIBILITY_SLOT_MP_HUD_ABILITY_CARDS`) is probably hidden by RedM's HUD by default; that
  is a separate question from load order, so note it and move on.
- Send the F8 console output if any step prints an error.
