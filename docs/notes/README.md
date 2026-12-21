# Working notes

Reference notes for building Native Suite: how the game's shop UI and catalog book work, what
the game's data holds, and how the code is written. They are notes, not user documentation; the
resources' specs are in [`docs/spec/`](../spec/README.md) and the generated field list in
[`docs/reference/fields.md`](../reference/fields.md).

| File | Contents |
| --- | --- |
| [game-ui.md](game-ui.md) | The `shop_menu` UI app: lifecycle, databinding, text, UI events, the list, prompts, tabs, adjustables, cards, keyboard, limits |
| [shop-prompt-keys.md](shop-prompt-keys.md) | Which keys script prompts can use over the shop menu, standing still and walking: the control contexts, the seven's controls, the game's shop prompts |
| [ui-reference.md](ui-reference.md) | Every scene, panel and row template, and the fields each one reads |
| [catalog.md](catalog.md) | The catalog book: flows, pages, sheets, book states, input, item panel, buying, the counter |
| [game-data.md](game-data.md) | The item database and shop layouts: structs, texts, pictures, view flags, hash names |
| [death.md](death.md) | When Red Dead Online's death prompts show and how long its respawn takes, from `net_main_offline` |
| [world-states.md](world-states.md) | How the world states example recreates the game's online world state script |
| [consistency.md](consistency.md) | How demos and examples use each core feature: prices, buying, gold conversion, commands, the demo index |
| [shared-library.md](shared-library.md) | How the suite shares code: what native-lib holds, its rules, the repo layout, versions and releases |
| [unbuilt-ui.md](unbuilt-ui.md) | Game UI the suite doesn't show yet: UI apps, flow blocks, HUD elements and feeds, with feasibility, use and the next candidates |
| [ui-natives/](ui-natives/README.md) | Every UI native (apps, events, state machines, feeds, log, databinding): verified signatures, behavior, struct layouts and script evidence, behind `NativeLib.Natives` |
| [ui-fields/](ui-fields/README.md) | Every UI datastore field the game binds, marked by whether a test writes it; [plan.md](ui-fields/plan.md) triages the uncovered ones and plans the work |
| [ui-focus-events.md](ui-focus-events.md) | The focus and select events each driven screen sends, and the public event each maps to |
| [ui-only.md](ui-only.md) | The UI-only rule for suite resources: handles, setters, events, no economy or progress |
| [code-style.md](code-style.md) | Formatting, names, comments, logging and configuration rules |
| [history.md](history.md) | v1, v2's goals, the build so far, and what v1 could do that v2 can't |
| [in-game-results.md](in-game-results.md) | What each in-game test run settled, and what is still open |
| [newspaper-flip-read.md](newspaper-flip-read.md) | How story mode flips a held newspaper and reads its articles in the translation overlay: the flip flag, the Read prompt, the article fields, paging and Back, with file:line |
| [needs-scripts-2026-12-01.md](needs-scripts-2026-12-01.md) | The 2026-12-01 runs' questions answered from the game's scripts: props, prices, controls, alerts, render targets |

## Ground rules

- **Suite resources are UI-only.** They set what the game's UI shows and send what the player
  does as events with handles; buying, saving and rules live in the examples
  ([ui-only.md](ui-only.md)).
- **The docs site follows every change.** A change a resource developer can notice updates its
  page in `docs/site/` in the same pull request (see [CONTRIBUTING.md](../CONTRIBUTING.md)).
- **v1 is reference, not a base.** Only the game's natives and its own data names (UI app and
  entry names, databinding fields, event and hash names, GSUI templates, scene names) carry over.
  No v1 function, option, name, concept or demo exists in v2 because v1 had it.
- **Types are fixed only where the game's UI files read them.** Row ids, markers and other
  script-side data are ours to shape.
- **In-game results win.** A fact marked **(unverified)** comes from the game's scripts, UI files
  or v1 and hasn't been seen in-game.

## Sources

These live in the project's shared files only and are never committed:

- Decompiled game scripts (`shop_handheld`, `shop_general`, `generic_shop_ui_events`,
  `shop_handheld_event_handler`, the world state scripts) in
  `/mnt/project-files/reference/decompiled/`, indexed in `INDEX.md` there. They may contain
  decompilation errors. Line numbers in these notes refer to them.
- The game's UI files (`Flows`, `Screens`, `Widgets` XML), the source of truth for databinding
  names, in `/mnt/project-files/reference/ui-files/` (the full copy, with every script, in
  `/mnt/project-files/reference/full/`). A name no UI file reads is script-side.
- The game's catalog dump `/mnt/project-files/catalog_mp.xml` and game text in
  `/mnt/project-files/reference/game-text/`.
- Senexis's catalog prototype (`RedM-Native-Catalog`), reference only.
