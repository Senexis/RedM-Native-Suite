# The match screens: native-hud's splash, transitions and corona title (round 5)

Three `native-hud` parts, each a flow block of its own: the countdown splash (the big number in a
circle), the transition screens (player and team intros, player outro, winner, MVP, loading card,
match completion) and the corona's title card. Rounds 1-3 (match screens 1-3, see
[in-game-results.md](../notes/in-game-results.md)) saw the splash and every transition screen,
one after another in `/huddemo transitions`, on the transitions flow block `1781462046`. Round 4
passed the splash next to the race and in `/native_hud state` (MS4, MS5) and a transition ended by
`/huddemo off` and both restarts (MS20-MS22). What is left: the transitions' other edge cases, the
corona title (still beta) and the parts together. See
[spec/hud.md](../spec/hud.md#match-screens) and the docs page
[Match Screens](../site/hud/parts/match-screens.md).

## Setup

1. Copy in `resources/native-hud` and `resources/[examples]/example-hud` from the
   `native-hud-match-screens` branch (or `main` once merged), with `native-lib` from `main`.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-hud
   ensure example-hud
   ```
3. In the F8 console: `setr native_hud_debug 1`, so every warning prints.
4. Stand in the open, on foot, with the HUD on.

Report each step's ID with what you saw, and copy any F8 line that starts with `[NativeHud]`. A
screenshot helps for every step that shows something. `/test_matchscreens state` prints where each
screen's flow is (handle, loaded, entered, machine exists): run it whenever a screen doesn't show,
and paste its output.

## Transition screens

The example's demo shows each screen's text hidden for a second, fades it in, holds it 4 s, then
fades it out. So look 1.5-5 s after the command, and leave 7 s before the next one.

| ID | Do | Expect |
| --- | --- | --- |
| MS15 | `/test_matchscreens order` | The winner screen the free roam events' way: the text turned on before the screen is asked for. **Winner**, your name, **Text first**, for 8 s. Say whether it fades in like `/huddemo transition winner`, shows at once, or doesn't show. |
| MS19 | During `/huddemo transitions`, open the map (or the pause menu) and close it | Say whether the screen hides and comes back, or goes for good. |

## Corona title

| ID | Do | Expect |
| --- | --- | --- |
| MS23 | `/huddemo corona` | The game's corona (the ring that marks a series) appears about six meters ahead, with **Races** and **1 of 8 Players** on it. The count goes up to **4 of 8 Players**, every 3 s. Note how the title looks (on the ring, above it, facing you). If F8 says the prop doesn't exist, say so and skip to MS26. |
| MS24 | Walk around the corona | Say whether the title faces you or stays on the prop. |
| MS25 | Only if MS23 showed the prop but no title: `/test_matchscreens state` | Paste it. |
| MS26 | `/huddemo off` | The corona prop goes. |
| MS27 | `/huddemo corona` twice in a row | Only one corona stands; the first goes. |

## Together

| ID | Do | Expect |
| --- | --- | --- |
| MS28 | `/huddemo duel`, then `/huddemo splash` | The splash replaces the duel (one HUD at a time): the corner lines go. |
| MS29 | `/huddemo transitions`, wait for the winner screen, then `/native_hud state` | F8 lists `transition` under Parts and Match screens. |
| MS30 | After all of the above, `/huddemo match` | The central block works as before, with no splash, transition or corona left on screen. |

## The fix's leftovers

| ID | Do | Expect |
| --- | --- | --- |
| MS33 | After `/huddemo transitions` ends, `/test_matchscreens state` | `Entered` is nil and `Machine exists` false for the transition. |
| MS35 | `/huddemo transition teamIntro`, then after 2 s `/huddemo transition mvp`, then after 2 s `/huddemo transition loading` | Each replaces the one before (the new screen's text comes in a second after its command); nothing from an earlier screen stays or comes back. Then wait 2 minutes, nudging the HUD reveal key and opening and closing the map: no screen shows by itself. |
| MS36 | During the player outro (`/huddemo transition playerOutro`), look at the bottom left | Say whether the feed ticker (bottom left messages) shows over it. This variant no longer hides it; note it, it isn't a failure. |
| MS38 | `/huddemo transition winner`, then within 3 s `/test_matchscreens state` | The transition reads Flow block `transitions_flow`, Requested as `1781462046`, a Handle number, Loaded true, Entered a number, Machine exists true; the winner shows. |

## Lobby screens

| ID | Do | Expect |
| --- | --- | --- |
| MS40 | `/huddemo transition gameMode` | Within a second, over the game world (no background): **Shootout** (extra large) over **Valentine** and "The team with the most kills when time runs out wins." at the bottom left, and a gold leaderboard icon (256 px) at the bottom right. Gone after about 6 s. |
| MS41 | If MS40 shows nothing: `/test_matchscreens state` within 3 s, then `/test_matchscreens next lobby`, then `/huddemo transition gameMode` again | Paste the state (Flow block `lobby/transitions/lobby_transitions_flow`, Loaded, Entered 0, Machine exists, Link). Say whether `next` made the card show. |
| MS42 | `/huddemo transition ready` | An ink splash with **Shootout** on it; no map line (the game's scene leaves the splash's line empty). |
| MS43 | `/huddemo transition countdown` | The white circle with 4, 3, 2, 1, then GO, a second each. |
| MS44 | `/huddemo transition lobbyCompletion` | The match completion ink splash with **Shootout** over **Valentine**, as `matchCompletion` shows it. |
| MS45 | `/huddemo transitions`, watching from match completion on | After the legacy match completion: the game mode card, the ready card, the countdown and the lobby match completion in turn, each replacing the last; nothing left at the end; `/test_matchscreens state` then shows `Entered` nil for both `transition` and `lobby`. |
