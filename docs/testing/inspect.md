# The weapon inspect card: native-inspect and example-inspect

The weapon inspect card: the weapon's name, the stat bars with their wear, the condition and a
tip. `native-inspect` shows it with the keys a resource sets; `example-inspect` fills it for the
gun in your hands. See [spec/inspect.md](../spec/inspect.md).

WI1-WI11 and WI14-WI17 ran on 2026-11-29 (see
[in-game-results.md](../notes/in-game-results.md)), and WI12's first half (our card for a dirty
Cattleman) on 2026-11-30. Two steps are left: the game's own inspect card next to ours. The
test driver couldn't open the game's inspection, so they need to be done by hand.

## Setup

1. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-inspect
   ensure example-inspect
   ```
2. In the F8 console: `setr native_inspect_trace 1`, so every key set prints a line.
3. Have a dirty gun (fire it a while or ride through mud). A screenshot helps for each step.

Report each step's ID with what you saw.

## The game's own card

| ID | Do | Expect |
| --- | --- | --- |
| WI12 | Hold the dirty Cattleman and inspect it the game's way (hold it and press the inspect key), and look at the game's own card. Ours for the same gun is in `RedM-Native-Suite-scratch/results/wi12-our-card.png` (CATTLEMAN REVOLVER, six bars, "Weapon needs cleaning") | Note what the game's card shows: the name, each bar's three parts, condition, tip. A screenshot to set beside ours helps us match the example's numbers. |
| WI13 | While the game's own card from WI12 is up, `/inspect demo`; then put the gun away, `/inspect demo` again | Say what happens when both want the card: which shows, whether either breaks, whether F8 warns about the state machine. After putting the gun away, does our card show normally? |
