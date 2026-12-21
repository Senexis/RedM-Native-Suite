# In-game tests

Every open in-game test set, in this one folder. Each set lists only the steps still open; the
answered ones are logged in [in-game-results.md](../notes/in-game-results.md).

| Set | Files | What it covers |
| --- | --- | --- |
| The menu run | the files below, from [layout.md](layout.md) to [emotes.md](emotes.md) | `native-shop`, the demos, the store examples, the admin menu, world states and the emote wheel |
| The all-in-one bundle | [bundle.md](bundle.md) | `native-suite`, the release's all-in-one resource, standing in for every split resource |
| Hiding the wallet | [wallet.md](wallet.md) | `NativeLib.SetWalletHidden`: the cash, gold and token display hidden on the HUD, in UI apps, after a respawn, and shown again when no resource hides it |
| Wheel displays on load | [wheel-displays.md](wheel-displays.md) | Round 3 (WD1-WD6, WD8, WD9, WD12, WD13, WD16, WD17): the abilities loadout (HUD and weapon wheel), the rank bar and the honor bar showing their defaults from a fresh join, the HUD reveal key (the owner's), the abilities page steps' HUD halves, honor |
| The match screens | [match-screens.md](match-screens.md) | `native-hud`'s countdown splash, transition screens and corona title, round 5 (MS15, MS19, MS23-MS30, MS33, MS35, MS36, MS38): the transitions' other edge cases, the corona title, the parts together |
| The countdown circle | [countdown-circle.md](countdown-circle.md) | `native-hud`'s countdown circle and `example-hud`'s `/huddemo circle`, round 5 (CC10): the game's HUD setting |
| The death screen | [death.md](death.md) | `native-death` and `example-death`, round 6 (DS39, DS40, DS26, DS15, DS17-DS21, DS25): a sample's prompts waiting for the screen and a held Respawn, the help text box after the pause menu, a stranger's kill, a second player, and native-death stopped and started by the example |
| The wanted display | [wanted.md](wanted.md) | `native-wanted` and `example-wanted`, round 4 (WN28-WN31): the flash with its field cleared a frame later (by eye or video), and the warning keeping the texts it first shows in a session, before and after a rejoin |
| The hunt map | [huntmap.md](huntmap.md) | `native-huntmap` and `example-huntmap` (HM11, HM12, HM16): which way of putting the map away looks right, by eye, next to HM10's drop, and the game's own naturalist map next to ours, by hand |
| The camp ledger | [ledger.md](ledger.md) | `native-ledger` and `example-ledger`, round 5 (LG14, LG31, LG36): the camera against the story's by eye (round 5 saw a glide in, not a cut), the open timeout, and the female scene |
| The table game HUD | [minigames.md](minigames.md) | `native-minigames` and `example-minigames`, round 4 (MG8, MG16): the turn meter's fill by eye and side pots |
| The poker hands page | [translate-minigame.md](translate-minigame.md) | `native-translate`'s `minigame` layout and `example-translate`, round 4 (TR34): card set 7 |
| The weapon inspect card | [inspect.md](inspect.md) | `native-inspect` and `example-inspect` (WI12's second half, WI13): the game's own inspect card next to ours, by hand, and both wanting the card at once |
| The fish info card | [fishing.md](fishing.md) | `native-fishing` and `example-fishing` (FI12-FI13): the game's own fish card when fishing for real, and the clash with native-shop's cards |
| The bait counter | [bait-counter.md](bait-counter.md) | `native-hud`'s bait counter and `example-hud`'s `/huddemo bait`, round 3 (BC8-BC10, BC14, BC11): rod mode, the game's own fishing, the fishing wheel's icon, the satchel, restarting native-hud |
| The capitale counter | [capitale.md](capitale.md) | `native-hud`'s capitale part with `example-hud`'s `/huddemo capitale`, round 3 (CP9): the HUD reveal key |
| The score stack | [score-stack.md](score-stack.md) | `native-hud`'s score stack with `example-hud`'s `/huddemo stack`, round 3 (SS6, SS7): the pause menu and satchel, riding, aiming and the weapon wheel |
| The feed messages, round 3 | [feed.md](feed.md) | `NativeLib.Feed` and `example-feed` (FD45 by hand, FD1, FD13, FD14, FD16, FD17, FD24, FD40, FD55, and FD29-FD44): voice chat, the toast prompts, the locked alert, the first Enter, two shards, the ticker, and the unknown parameters with `/test_feed` |
| The documents | [documents.md](documents.md) | `native-documents` and `example-documents`, round 1 (DO1-DO17): the journal's take and bank debt pages, page turns and prompts, the newspaper's prop and printed page (re-check of 14e0c3ee and c69b231d), editions, interrupts and stopping |
| The core cleanup | [core-cleanup.md](core-cleanup.md) | Round 4 of the 2026-10-31 cleanup (CU6, CU12, CU14, CU15, CU20, CU24, CU27): the bounty board's posters with a stop instead of a restart, the emote wheel's slot names, the HuntMap and MissionInfo log names with the trace on, the exports' error wrapper, the fast trip on a horse, the Schofield swap, and the API files' shared helpers in the bundle |
| The objective line | [objectives.md](objectives.md) | `native-objectives`' `pauseMenu` key and `example-objectives` (PO1-PO7): whether the UILOG natives exist, the cached objective following the line, and whether the pause menu's Log tab shows it |

The bundle set has its own setup (it replaces the split resources on the server), so run it on
its own, before or after the menu run.

## The menu run

One run for the menu and the resources built on it, written against `main`. It has more than 100
checks, so it is split into one file per category. Do them in the order below; each file says
what it needs beyond the setup here.

| Order | File | What it covers | Checks |
| --- | --- | --- | --- |
| 1 | [layout.md](layout.md) | Round 3: the photo mode key and the chat suggestions | 2 |
| 2 | [rows.md](rows.md) | Round 3: the error sound (by audio recording) and the steps that need a hand (the language switching the description in place, the game's own settings, a reconnect, an ace from the server console, a config change) | 8 |
| 3 | [menus.md](menus.md) | Round 3: the counter's customize camera and the Horses & Tack picture (found in round 2), Debug Warnings off, the controller and Alt+Tab for idle, a relog for Hold to Close, the Language row turned off | 7 |
| 4 | [lists.md](lists.md) | Round 3: LI44, walking and running with Live & Bound open | 1 |
| 5 | [closing.md](closing.md) | Round 3: the steps not run yet (the satchel's catalog item, mounting your own horse by hand, brushing it, a mounted gun, a chair, looting, spectating, throwing, a hurt with damage off); round 1's fixes, the scenarios, deep water, punching and the stall check passed | 12 |
| 6 | [languages.md](languages.md) | Round 3: a reconnect, the language changed while loading, a fade, the server texts with a second player, and the open questions (the 24-hour clock's default, the Loading label, the Duration form, the Filter and Search labels) | 9 |
| 7 | [admin-menu.md](admin-menu.md) | Round 3: Cancel Animation, the inspector's prompts on a horse, the two-hour session, the chat suggestions (by hand), the steps not run yet, the second player, most toggles and the permissions | 75 |
| 8 | [world-states.md](world-states.md) | Round 3 of the world states example: the steps not run or only half seen, the retest of the inspector's labels stacking and the script lists' Search, the guards' warning, the permission and the second player | 82 |
| 9 | [performance.md](performance.md) | By hand (opening `resmon` can take a mouse click): `resmon` closed and open, memory while idle, the bound key and catalog item checks, and what the merged loops must not break, and the cost of scrolling, steppers, tabs and lazy lists with search, filter and sort | 54 |
| 10 | [emotes.md](emotes.md) | Round 3 of the emote wheel (`native-emotes`) and `example-emotes` (round 2 passed the slots, cycling, favorites, Manage and gun spinning, round 3 so far the restarts; on PC Manage is the middle mouse button): an empty wheel, Sit Down, playback modes, slot buttons, the other interrupts, people answering (a hand check), every RDO emote, more gun spinning, every field | 49 |

Files 1 to 6 and 9 work alone. Files 7 and 8 have a section each that needs a second player (a second
RedM client on another account, **not** an admin); everything else in them works alone. The
files are independent, so you can stop after any of them and send what you have.

### Before you start

1. On the server, delete `native-lib`, `native-shop`, `native-catalog` and the whole `[examples]`
   folder, then copy them in fresh from `resources/` on `main` (keep the brackets in the folder
   names; the shop's examples are in `[examples]/[shop]`). The old `native-shop-demos` and
   `native-shop-showcase` folders are gone too, if you still have them.
2. In `server.cfg`:
   ```
   ensure native-lib
   ensure native-shop
   ensure native-catalog
   ensure base-demos
   ensure example-catalog
   ensure example-general-store
   ensure example-gunsmith
   ensure example-stables
   ensure example-tailor
   ensure example-train-station
   ensure example-moonshiner
   ensure example-admin-menu
   ensure example-world-states

   add_ace group.admin adminmenu allow
   add_ace group.admin worldstates allow
   add_ace resource.example-admin-menu command.add_principal allow
   add_ace resource.example-admin-menu command.remove_principal allow
   ```
   with your identifier in `group.admin`. Do **not** give yourself `basedemos.staff` yet
   ([rows.md](rows.md) adds it). Restart the server.
3. Keep the F8 console and the server console in view the whole run.
4. In F8: `setr native_shop_trace 1` (every close prints its reason, every refresh and
   transition prints a line). If the trace is too noisy for you in a file that doesn't ask for it,
   set it to 0 there.
5. `/demos`, Settings (the core's settings menu): under Demos, **Debug Warnings** on, Walking
   off, Camera off; under General, Language on Game Language, every Units row on Default, Hold to
   Close On. The files say when to change these.

### How the steps read

- Every step answers one question with yes or no. "Row X" means: move the focus to the row
  labeled X. "Step X to Y" means: press left or right on row X until it reads Y.
- Commands are typed in chat. Each resource has one command named after it, and the rest are
  subcommands (the chat suggests them): `/demos`, `/native_shop`, `/general_store`, `/gunsmith`,
  `/stables`, `/tailor`, `/train_station`, `/moonshiner`, `/admin_menu`, `/world_states`, plus
  `/report` and `/staff`. `/demos <menu id>` opens any demo menu directly.
- A row that shows a count (players online, open reports, changed entries, kept rows) shows it
  as a number badge on the right: a small round number, and none at 0.
- **Every row should have a tooltip**, and every price shown a label left of it (or a text in its
  place). Note any row anywhere where one is missing.
- Text rules to watch for everywhere: uppercase titles, a subtitle on every menu (the tab name
  on menus with tabs), Title Case labels and prompts, "&" in labels instead of "and", one-word
  prompts where they can be, American spelling (color, gray, flavor, center, meter).

### What to send back

- Per file: the step ids answered **no**, each with a short note of what you saw instead.
- Your answers to each file's **Questions** section (they are the questions the old sets asked,
  kept here so none get lost).
- Every console line that starts with `[NativeShop] Warning`, `[NativeShop] Error`,
  `[ExampleWorldStates]` or `SCRIPT ERROR`, with the lines indented under it and the step it
  appeared in. Debug Warnings is on, so some warnings are expected where a step says so.
- Any text that breaks the rules above, is cut off, overlaps or shows boxes instead of letters,
  with the menu and language.
- For steps that call a native by name for the first time (the admin menu and world states say
  which): whether nothing happened at all.

### If a menu stops responding

At any point in the run, if a menu stops scrolling, selecting or going back, stop and do
[closing.md, When a menu breaks](closing.md#when-a-menu-breaks) right away, before closing the shop.
