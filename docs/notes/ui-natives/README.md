# UI natives

What the game's scripts show about each UI native the suite can call: its real signature and
parameter names, what it does, the structs its pointer arguments take (byte offsets, 8 bytes per
script field), where the scripts call it, and whether the library wraps it. The library's layer
over them is `native-lib/client/natives/` (`NativeLib.Natives`, see
[code-style.md](../code-style.md#code)); each of its docblocks names the native and repeats the
facts a caller needs.

The research was written on 2026-12-03 from the decompiled story (`script_rel`) and online
(`script_mp_rel`) scripts, the UI XML (`Flows`, `Screens`, `Widgets`), alloc8or's rdr3 native
database and the in-game results in [in-game-results.md](../in-game-results.md). Script facts
no in-game run has checked are **(unverified)**; in-game results win.

| File | Natives |
| --- | --- |
| [databinding-1.md](databinding-1.md) | DATABINDING, first half: containers, fields, item lists, arrays (42) |
| [databinding-2.md](databinding-2.md) | DATABINDING, second half: writes, reads, entries, virtual collections (41) |
| [uiapps-uievents-uistatemachine.md](uiapps-uievents-uistatemachine.md) | UIAPPS (19), UIEVENTS (4), UISTATEMACHINE (12) |
| [uifeed-uistickyfeed.md](uifeed-uistickyfeed.md) | UIFEED (27), UISTICKYFEED (8) |
| [uilog.md](uilog.md) | UILOG, the pause menu's log (30) |
| [gamer-tags.md](gamer-tags.md) | HUD gamer tags, the overhead name, icons and health bar (17) |
| [prompts.md](prompts.md) | UIPROMPT, the world prompts: modes, groups, contexts, lifecycles and pitfalls (88) |
| [feed-categories.md](feed-categories.md) | The toast display slot +0 as a feed message category, which feeds draw over menus |
| [log-notifications.md](log-notifications.md) | The Log Updated toast, the Notifications tab, MP invites, toasts over menus |

## In-game results (2026-12-03)

Every wrapper was called in game; the run is in [in-game-results.md](../in-game-results.md). The
facts that differ from what the scripts suggest:

- Feed: the ticker shows at the middle right and lasts a fixed 3.1 s unless the duration is -1;
  the location shard's `+8` is a `feed_location` texture name; `GetMessageState` gives 6 for id 0
  or an unknown id; the voice chat feed returns 0 while voice chat is off.
- Apps: `IsRunning` compares the name case-sensitively and is false as soon as `Close` is
  called; `IsAnyActive` is true in free roam with no app open.
- Events: `EVENTS_UI_GET_MESSAGE` removes the event it reads.
- State machines: the flow block handle is not the name's hash; `IsExiting` stayed true for about
  350 ms on the player menu's machine.
- Log: the text of `UPDATE_ENTRY_SUBHEADER`, `ADD_OR_UPDATE_OBJECTIVE` and
  `SET_CACHED_OBJECTIVE` is a plain string. Locked (1) hides a type 1 entry and 0 does not
  restore it (0 restores a dormant one). `SET_ENTRY_PINNED` moves the entry to the top of the MP
  Log's Tasks list (not the Pinned page). The rating tab ("Mission Rating") shows for a type 10
  entry once `_0xA20398536B7F1134` (rating rows) and `_0xA49D6D503E3EA847` (overall medal) are
  called; `SET_DISPLAY_COMPLETION_RATING` itself changed nothing visible. The cached objective
  shows on the HUD objective line through `_UILOG_PRINT_CACHED_OBJECTIVE`, not in the menus.
  Unclear: `MARK_MISSION_COMPLETED` (its Delete hint needs the story's type 1 row data) and the
  Total Take pair (no extracted screen uses its row template).
- Databinding: gang and posse ids and the hash and int arrays round trip; `GetItemContextByIndex`
  returns a list's row containers where `GetDataContainerFromChildIndex` gives 0;
  loop a templated list until a row id is 0;
  `SetTemplatedUiItemListSize` on a script-made list raised an engine exception;
  `WriteTemplatedItemVariables` works through the hash, not through RedM's two-parameter Lua
  global, which drops the values (slot meanings in the docblock). `GetArrayCount` counts binding
  arrays and UI item lists only, so a templated list reads 0. See
  [log-notifications.md](log-notifications.md) for the toast and notification results.
- Apps: the by-name natives compare the app name case-sensitively, so `UiApps` lower-cases it
  (an upper-case `CRAFTING` read as not running and left the app stuck after Esc). `CloseAll` and
  `CloseAllImmediate` close the pause menu. `IsAnyActive` is true in free roam because
  `hud_quick_select` is active. `CanLaunch("pause_menu", entry)` is false for any entry.
- Feed: `SetChannelValue(channel, category, immediate)` completes the messages of a category on a
  channel; the reticle's special template has no background box; the collector toast's prompt
  opens the collector's bag.

Rule: when a native has both a by-name and a `_BY_HASH` variant, the library wraps only the
by-name one (Senexis, 2026-12-03).
