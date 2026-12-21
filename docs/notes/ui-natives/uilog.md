# UILOG natives (30)

Research for the RedM Lua UI library. Sources: decompiled scripts (`script_rel`, `script_mp_rel`, no `_aggregate.c`, no `backup/`), `UI/Flows|Screens|Widgets`, `nativedb/natives.json` (no comments on any UILOG native), `natives/natives.txt`. The repo (`docs/`, `resources/`) has no in-game result, spec or code for any UILOG native (a grep of all 30 hashes and of `UILOG`/`Uilog` finds nothing except an unrelated "Quilogramas" in a locale file). So **nothing here is tested in game**; every statement comes from scripts and UI XML. Call counts are from my own tally over every `*.c` in `script_rel` (story) and `script_mp_rel` (online) excluding `_`-prefixed files: `story/online`. They run about 0.7 percent above a plain `rg -c` count (rg skips a few files), so treat them as approximate.

## Namespace overview

UILOG is the script side of the **player menu "Log"** (the pause-menu Log tab: missions, checklists/collections, notifications, plus the post-mission "Total Take" card). The UI reads a databinding root called `Log` (`Log.Entries`, `Log.Entries.Size`, `Log.CurrentObjective`, `Log.CurrentDetailsContext`, `Log.MissionStream` (items `DialogueItem` and `ObjectiveItem`), `Log.Notifications.List`, `Log.Challenges`, `Log.MissionChallenges`, `Log.HasChecklist`, `Log.HasStream`; seen in `Screens/sidemenus/log_root_ymt.xml`, `log_mission_details_ymt.xml`, `log_checklist_ymt.xml`). `Flows/pm_launcher_flow_ymt.xml` has a `StateRegisterLog` / `StatePopulateLog` / `StatePopulateLogDetails` chain (`RegisterLog.PopulateLog.playermenu_*`) that builds the Log from what the natives register. The templates that render entries are `Widgets/sidemenu/mission_entry` (bindings `EntryID, MissionName, IconTexture, IconTxd, Locked, Dormant, WasCompleted, Strand`), `checklist_entry` (adds `EntryType, MissionDetails, Rating`), `challenge_entry`, `dialogue_entry` (`SpeechText`), `objective_item`, `mission_rating_entry` (`GoalText, ScoreText`), `total_take_entry` (`Texture, TextureDict, Header, Body, Type`) and `notification_item` (`title, body, texture, txd, color, transition`).

**Everything is keyed by (entry type, entry id).** The entry id is a joaat hash (of the mission's name key, e.g. `joaat("CABR01")`, or `GET_HASH_KEY` of a script string). The entry type (first int of most natives) is, from literals and the scripts' helper functions (all inferred from usage, no enum exists in the data):

| Type | Used for (what the scripts register) | Evidence |
|---|---|---|
| 1 | Story missions and strangers/RCMs (icon from `toast_log_blips`, position = mission blip) | `laramie1.c:23905`, `rcm_for_my_art3.c:19174` |
| 2 | Not added by any literal call; only checked/removed/mass-marked (removed together with a type 1 entry when it completes). Meaning unknown | `gang3.c:17069`, `gang3.c:19550` |
| 3 | Checklists and collections (Treasure Hunter, cigarette cards, fishing challenges with medals; always pinned; has brief texture, subheader, objectives) | `gang3.c:32469-32499`, `act_fishing01.c:1276` |
| 4 | Home-robbery "rumor" leads (SP) | `main.c:11785` |
| 7 | Online camp task lists (Stew Pot recipe, Moonshine still flavor recipe) | `interactive_campfire.c:20294`, `shop_moonshine_still.c:25711` |
| 8 | SP "Camp Item Request" entries | `cv_itm_jav_01.c:9642` |
| 10 | Online UGC/Free Roam mission entries with a rating | `long_update.c:6280` |

**Common calls that build an entry** (for type 3, `gang3.c:32463-32499`): `IS_ENTRY_REGISTERED` -> `REMOVE_ENTRY` (to re-add) -> `ADD_ENTRY_HASH(type, id, x, y, z, titleHash, descHash, flag)` -> `ADD_OR_UPDATE_OBJECTIVE` (one per objective line) -> `SET_ENTRY_PINNED` -> `SET_ENTRY_ICON_TEXTURE` -> `SET_ENTRY_BRIEF_TEXTURE` -> `UPDATE_ENTRY_SUBHEADER`. Then a feed toast "Log Updated / Hold ~INPUT_FEED_INTERACT~ for details" preceded by `SET_PENDING_DETAILS_ID(1, id)` so the hold-prompt opens the Log at that entry (`player_menu.c:3745-3761`).

**Texture args** are always (texture name hash, texture dictionary hash) in that order: `SET_ENTRY_ICON_TEXTURE(3, id, joaat("BLIP_RC_TREASURE_HUNTER"), joaat("toast_log_blips"))`, `SET_ENTRY_BRIEF_TEXTURE(3, id, joaat("MISSION_RETH"), joaat("SP_MISSIONS_19"))` (`gang3.c:32497-32498`). Dictionary hash `1997120069` (0x7709A245) is used as the dictionary for inventory-item art (camp item requests, "Arthur's Cut" headshot); its name is unknown (not in `_strings.txt`).

**Availability state** (ints for `MARK_*AVAILABILITY`): 0 available, 1 locked (the UI's `Locked`), 2 dormant (the UI's `Dormant`; set for every entry while a mission runs, `gang3.c:14140`, reset with 0 at the end, `gang3.c:13562`). Mapping 1/2 to `Locked`/`Dormant` is inferred from `gang3.c:19561-19640` and the widget binding names; the trailing string is `""` in all 2283+724 calls.

**Cached objective** (a second, separate mini-system, 8 natives): the current objective text the mission scripts keep for the pause menu and for reposting. The scripts call `SET_CACHED_OBJECTIVE(finalText)` every time they post the objective feed line (`gang3.c:40533`, next to `UI_FEED_CLEAR_CHANNEL(3,...)` and the objective post, channel 3 = objective channel per `docs/spec/objectives.md`).

**Struct shapes.** Only two natives take a struct pointer: `POST_NOTIFICATION` (6 slots = 48 bytes) and, as a string pointer into a 9-slot struct, `0xA20398536B7F1134`. Everything else is scalars, hashes and strings. Strings are either GXT label keys (plain `const char*`) or `VAR_STRING(2, label, args...)` results (RedM: `CreateVarString`/`VarString`).

**Lua names.** The repo convention (DB name in PascalCase, leading underscore dropped) gives `UilogIsEntryRegistered`, `UilogAddEntryHash`, ...; hash-only natives have none. No UILOG global has been checked in RedM, so (per `docs/notes/game-ui.md` "Native pitfalls") a first use needs an in-game check, or call by hash with `Citizen.InvokeNative`.

---

### _UILOG_IS_ENTRY_REGISTERED (0xB8188CCF52202475)
- **Listed:** `BOOL _UILOG_IS_ENTRY_REGISTERED(int p0, Hash p1)`
- **Verified:** `BOOL IsEntryRegistered(int entryType (confirmed), Hash entryId (confirmed))`
- **Name:** accurate. Wrapper: `IsLogEntryRegistered`.
- **Does:** Returns true when an entry with this (type, id) is already in the Log. The scripts guard every add with it and every remove with it.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:32463` `if (UILOG::_UILOG_IS_ENTRY_REGISTERED(3, iVar0)) UILOG::_UILOG_REMOVE_ENTRY(3, iVar0);`; `laramie1.c:23890` `IS_ENTRY_REGISTERED(1, iVar1)`; `gang3.c:17069` type 2. Calls 5391/12 (the most used UILOG native).
- **Repo:** not used.
- **Implement in library:** yes: the guard every add/remove needs.
- **RedM caveats:** Result via `Citizen.ResultAsInteger()` (compare `~= 0`/`== 1`); id is a joaat hash, pass as integer (signed or unsigned both fine as raw 32 bit).

### _UILOG_ADD_ENTRY_HASH (0x69D5479982355D8F)
- **Listed:** `void _UILOG_ADD_ENTRY_HASH(int p0, int p1, float x, float y, float z, Hash p5, Hash p6, Any p7)`
- **Verified:** `void AddEntryHash(int entryType (confirmed), Hash entryId (confirmed), float x, float y, float z (inferred: a world position, see Does), Hash titleLabelHash (confirmed: a GXT label hash), Hash descriptionLabelHash (confirmed: a GXT label hash), int flags (inferred: 0 in 801 of ~1280 calls, otherwise a script-struct field `f_37` or a local))`
- **Name:** accurate (hash-keyed sibling of `_UILOG_ADD_ITEM_TO_TASK_LIST`, which takes strings). Wrapper: `AddLogEntry`.
- **Does:** Creates the Log entry with a title, a description (the `_DESC` label) and a position. The decompiler shows 6 arguments because it passes the position as one `vector3` (3 floats). The position is a mission blip's coordinates for type 1 (`vVar2 = Global_1835011[i].f_18 /*3*/`) and a zero vector (`Global_34`/`Global_36`) for camp/camp item entries, so it is the entry's map location (purpose inferred; no UI path shows it).
- **Struct layout:** n/a (vector is by value: three float args).
- **Evidence:** `laramie1.c:23905` `ADD_ENTRY_HASH(1, iVar1, vVar2, Global_1835011[iParam0].f_26, GET_HASH_KEY(&sVar13 /* name + "_DESC" */), iVar21)`; `gang3.c:32469` `ADD_ENTRY_HASH(3, iVar0, vVar4, GET_HASH_KEY("COL_TH_TITLE"), GET_HASH_KEY(sVar2), 0)`; `interactive_campfire.c:20294` type 7 with `Global_34` and desc `-2136842124`. Calls 1280/4.
- **Repo:** not used.
- **Implement in library:** yes: the core call for a custom Log entry. Which type to use for a RedM resource's entries is untested (type 3 is the best understood).
- **RedM caveats:** x, y, z are floats: pass `+ 0.0` (Native pitfalls). Use `Citizen.InvokeNative(0x69D5479982355D8F, type, id, x+0.0, y+0.0, z+0.0, titleHash, descHash, 0)`. Title/description are hashes of keys that must exist in a loaded text block (collection texts use the `COL_*` labels).

### _UILOG_ADD_ITEM_TO_TASK_LIST (0x49C63FDF69744A27)
- **Listed:** `void _UILOG_ADD_ITEM_TO_TASK_LIST(Any p0, Any p1, Any p2, Any p3, Any p4, Any p5, Any p6, Any p7)`
- **Verified:** `void AddEntryString(int entryType (confirmed), Hash entryId (confirmed), float x, float y, float z (inferred, the same vector as ADD_ENTRY_HASH), const char* title (inferred), const char* description (inferred), const char* extra (inferred))`
- **Name:** misleading: it is the string-argument twin of ADD_ENTRY_HASH, not specific to a "task list". It is used for type 10 (online UGC mission) and type 7 (camp recipe tasks), where the other tasks use ADD_ENTRY_HASH. Proposed: `AddLogEntryFromStrings`.
- **Does:** Same shape as ADD_ENTRY_HASH but the last three args are strings: a `VAR_STRING(2, label)`, the mission name string, and a text (`sVar5`, the UGC creator/description string). Only 2 call sites exist, so the exact roles of the three strings are not confirmed.
- **Struct layout:** n/a (position by value; strings by pointer).
- **Evidence:** `long_update.c:6280` `ADD_ITEM_TO_TASK_LIST(10, GET_HASH_KEY(&f_42), Global_1835011[i].f_19 /*vec3*/, VAR_STRING(2, func_447(i)), &(f_42), sVar5)`; `shop_moonshine_still.c:25711` `(7, bParam0, Global_34, func_992(bParam0) x3)`. Calls 0/2.
- **Repo:** not used.
- **Implement in library:** no: ADD_ENTRY_HASH does the same job with fewer unknowns; the string roles are unverified.
- **RedM caveats:** string args need an in-game check (label key vs varstring); floats as above.

### _UILOG_SET_ENTRY_ICON_TEXTURE (0x6965469934958D8F)
- **Listed:** `void _UILOG_SET_ENTRY_ICON_TEXTURE(int p0, Hash p1, Hash icon, Hash iconDictionary)`
- **Verified:** `void SetEntryIconTexture(int entryType (confirmed), Hash entryId (confirmed), Hash textureName (confirmed), Hash textureDictionary (confirmed))`
- **Name:** accurate. Wrapper: `SetLogEntryIcon`.
- **Does:** Sets the small list icon of the entry (the widgets' `IconTexture`/`IconTxd`). Dictionaries seen: `toast_log_blips` (blip-named textures such as `BLIP_RC_TREASURE_HUNTER`), `HUD_TOASTS` (medals `TOAST_MEDAL_BRONZE`, and 19 calls for the "Arthur" headshots via 1997120069), inventory dictionaries for camp items.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:32497` `SET_ENTRY_ICON_TEXTURE(3, iVar0, GET_HASH_KEY("BLIP_RC_TREASURE_HUNTER"), GET_HASH_KEY("toast_log_blips"))`; `act_fishing01.c:768` `(3, joaat("CABR01"), GET_HASH_KEY("TOAST_MEDAL_BRONZE"), joaat("HUD_TOASTS"))`; `interactive_campfire.c:20317` `(7, id, sVar38.f_0, sVar38.f_1)`. Calls 1460/6.
- **Repo:** not used.
- **Implement in library:** yes: needed to give a custom entry an icon.
- **RedM caveats:** the dictionary has to be loaded for the icon to draw (not checked; the game's own are loaded by the HUD toasts/log).

### _UILOG_SET_ENTRY_BRIEF_TEXTURE (0x69684D9936958D8F)
- **Listed:** `void _UILOG_SET_ENTRY_BRIEF_TEXTURE(int p0, Hash p1, Hash texture, Hash textureDictionary)`
- **Verified:** `void SetEntryBriefTexture(int entryType (confirmed), Hash entryId (confirmed), Hash textureName (confirmed), Hash textureDictionary (confirmed))`
- **Name:** accurate (the big picture on the entry's details page: `MISSION_RETH` in `SP_MISSIONS_19`, `MISSION_PRHM2` in `SP_MISSIONS_20`, `SP_MISSIONS_22` for camp item requests). Wrapper: `SetLogEntryBriefImage`.
- **Does:** Sets the brief/detail picture shown when the entry is opened.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:32498` `(3, iVar0, GET_HASH_KEY("MISSION_RETH"), GET_HASH_KEY("SP_MISSIONS_19"))`; `main.c:11786` `(4, ..., GET_HASH_KEY(sVar6), joaat("SP_MISSIONS_20"))`; `cv_itm_jav_01.c:9644` `(8, iVar0, iVar1, joaat("SP_MISSIONS_22"))`. Calls 988/6.
- **Repo:** not used.
- **Implement in library:** yes: companion of the icon.
- **RedM caveats:** as the icon; the `SP_MISSIONS_*` dictionaries may need to be requested.

### _UILOG_UPDATE_ENTRY_SUBHEADER (0x80D6524190258C3E)
- **Listed:** `void _UILOG_UPDATE_ENTRY_SUBHEADER(int p0, Hash p1, const char* p2)`
- **Verified:** `void UpdateEntrySubheader(int entryType (confirmed, always 3 in 781 calls), Hash entryId (confirmed), const char* text (confirmed: a VAR_STRING result or a char buffer))`
- **Name:** accurate (probably the `MissionDetails` line under the title of checklist entries). Wrapper: `SetLogEntrySubtitle`.
- **Does:** Sets the second line of a type 3 entry, e.g. "3 of 12 Found" or "Fishing - Bluegill".
- **Struct layout:** n/a
- **Evidence:** `gang3.c:32499` `(3, iVar0, VAR_STRING(2, sVar3))`; `act_fishing01.c:1276` `(3, iVar1, &cVar2)` (a 64-char buffer "name - detail"); a `DISCO_DC_FOUND` "~1~ of ~2~ Found" call. Calls 781/0.
- **Repo:** not used.
- **Implement in library:** yes: progress text for type 3 entries.
- **RedM caveats:** in game (2026-12-03) a plain Lua string shows and updates live; a varstring shows its pointer digits.

### _UILOG_SET_ENTRY_PINNED (0x72A5CD214B342568)
- **Listed:** `void _UILOG_SET_ENTRY_PINNED(int p0, Hash p1, BOOL p2)`
- **Verified:** `void SetEntryPinned(int entryType (confirmed, always 3), Hash entryId (confirmed), BOOL pinned (confirmed, always true))`
- **Name:** accurate (the pause menu's `pinned_item_generic` pinning list, `Flows/pm_launcher_flow_ymt.xml`). Wrapper: `SetLogEntryPinned`.
- **Does:** Pins a checklist entry so it appears in the pinned items. The scripts only ever pin (never `false`) right after adding a type 3 entry.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:32496` `SET_ENTRY_PINNED(3, iVar0, true)`; `gang3.c:44470` same in the collector function. Calls 761/0.
- **Repo:** not used.
- **Implement in library:** yes: cheap, matches how the game registers collection entries.
- **RedM caveats:** BOOL arg as 0/1 or Lua boolean; unpin behavior is untested.

### _UILOG_MARK_MISSION_COMPLETED (0xDE31D66D1E54C471)
- **Listed:** `void _UILOG_MARK_MISSION_COMPLETED(Hash p0)`
- **Verified:** `void MarkMissionCompleted(Hash entryId (confirmed))`
- **Name:** accurate. Takes no type: used with type 1 ids (mission name hashes) and with type 3 (`CABR01`).
- **Does:** Marks the entry as completed (probably the `WasCompleted` binding on the mission/checklist widgets).
- **Struct layout:** n/a
- **Evidence:** `gang3.c:13854` `if (cParam0->f_607 != 77) UILOG::_UILOG_MARK_MISSION_COMPLETED(func_85(cParam0));`; `act_fishing01.c:770` `MARK_MISSION_COMPLETED(joaat("CABR01"))` right after `MISSIONDATA::_MISSIONDATA_SET_MISSION_RATING`. Calls 275/0.
- **Repo:** not used.
- **Implement in library:** yes: for completing a custom entry.
- **RedM caveats:** none known.

### _UILOG_MARK_ENTRY_AVAILABILITY (0x13E8D7DD08543482)
- **Listed:** `void _UILOG_MARK_ENTRY_AVAILABILITY(int p0, Hash p1, int p2, const char* p3)`
- **Verified:** `void MarkEntryAvailability(int entryType (confirmed), Hash entryId (confirmed), int state (confirmed values 0, 1, 2; meaning inferred, see overview), const char* reasonText (inferred; always "" in 2283 calls))`
- **Name:** accurate. Wrapper: `SetLogEntryAvailability`.
- **Does:** Sets one entry's availability state: 0 available, 1 locked, 2 dormant (greyed during a mission).
- **Struct layout:** n/a
- **Evidence:** `gang3.c:14144` `MARK_ENTRY_AVAILABILITY(1, GET_HASH_KEY(&cVar6), 0, "")` (the running mission stays available); `gang3.c:19591` `(type, id, 2, "")` and `:19598` `(…, 1, "")`, `:19602` `(…, 0, "")`. Calls 2283/0 (counts per state: 1: 1291, 0: 741, 2: 251).
- **Repo:** not used.
- **Implement in library:** yes: for custom entries that should be locked.
- **RedM caveats:** pass `""` for the text.

### _UILOG_MARK_ALL_ENTRIES_AVAILABILITY (0x3920574CF0A2B7B6)
- **Listed:** `void _UILOG_MARK_ALL_ENTRIES_AVAILABILITY(int p0, const char* p1)`
- **Verified:** `void MarkAllEntriesAvailability(int state (confirmed: 0 in 479 calls, 2 in 245), const char* reasonText (inferred; always ""))`
- **Name:** accurate. The first int is the availability state, not an entry type.
- **Does:** Sets every entry's state at once: 2 (dormant) when a mission starts, 0 when it ends/cleans up.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:14140` `MARK_ALL_ENTRIES_AVAILABILITY(2, "")` at mission start; `gang3.c:13562` and `:13811` `(0, "")` at cleanup. Calls 724/0.
- **Repo:** not used.
- **Implement in library:** no: affects the game's own entries; a library should not flip every entry. Reconsider only for a "log lock" feature.
- **RedM caveats:** none known.

### _UILOG_REMOVE_ENTRY (0xD594A19BE09A75C6)
- **Listed:** `void _UILOG_REMOVE_ENTRY(int p0, Hash p1)`
- **Verified:** `void RemoveEntry(int entryType (confirmed), Hash entryId (confirmed))`
- **Name:** accurate. Wrapper: `RemoveLogEntry`.
- **Does:** Removes an entry; used to re-register an entry cleanly and when a mission finishes (type 1 removal also removes the type 2 twin).
- **Struct layout:** n/a
- **Evidence:** `gang3.c:32465`; `gang3.c:19544` `REMOVE_ENTRY(iVar0, func_533(i))` then `:19552` type 2. Calls 2828/2.
- **Repo:** not used.
- **Implement in library:** yes: cleanup when a resource stops.
- **RedM caveats:** the game will not clean up entries of a stopped resource; the library has to remove them.

### _UILOG_SET_DISPLAY_COMPLETION_RATING (0xA31013798FADCADC)
- **Listed:** `void _UILOG_SET_DISPLAY_COMPLETION_RATING(int logEntryType, Hash p1, BOOL p2)`
- **Verified:** `void SetDisplayCompletionRating(int entryType (confirmed: 3 and 10), Hash entryId (confirmed), BOOL show (confirmed: always true))`
- **Name:** accurate. The result is the medal/rating on `checklist_entry` (`Rating` binding, medal icon set by `SET_ENTRY_ICON_TEXTURE` with `TOAST_MEDAL_*`).
- **Does:** Turns the completion rating display on for the entry. The scripts set the medal icon, mark the mission completed and then call this.
- **Struct layout:** n/a
- **Evidence:** `act_fishing01.c:771` `SET_DISPLAY_COMPLETION_RATING(3, joaat("CABR01"), true)`; `long_update.c:6326` type 10. Calls 17/1.
- **Repo:** not used.
- **Implement in library:** yes: low priority, for rated custom entries.
- **RedM caveats:** none known.

### _0xA49D6D503E3EA847 (0xA49D6D503E3EA847)
- **Listed:** `void _0xA49D6D503E3EA847(Any p0, Any p1, Any p2, Any p3, Any p4)`
- **Verified:** `void SetEntryOverallScore(int entryType (confirmed: 10), Hash entryId (confirmed), int rating (inferred: the same value goes to func_452, which picks the medal texture, and to MISSIONDATA), const char* p3 (inferred: always ""), const char* scoreText (inferred: the high score as a string))`
- **Name:** unnamed -> `SetEntryOverallScore` (inferred from the `mission_rating_entry` widget's `ScoreText` and the surrounding score code).
- **Does:** Sets the summary line of a rated entry's score (score string plus a rating tier). Called once, in the online UGC mission result.
- **Struct layout:** n/a
- **Evidence:** `long_update.c:6325` `UILOG::_0xA49D6D503E3EA847(10, GET_HASH_KEY(&f_42), Global_1878314.f_1.f_74, "", uVar6)` with `uVar6 = func_448(IntToString(f_73))`; then `SET_DISPLAY_COMPLETION_RATING(10, ...)` and `MISSIONDATA_SET_HIGH_SCORE(…, f_73)`. Calls 0/1.
- **Repo:** not used.
- **Implement in library:** no: one online call site, roles partly guessed.
- **RedM caveats:** unknown.

### _0x763637F9B838B0A7 (0x763637F9B838B0A7)
- **Listed:** `void _0x763637F9B838B0A7(int p0, Hash p1, const char* p2)`
- **Verified:** `void SetEntryDetailsText(int entryType (confirmed: 7 in all 8 calls), Hash entryId (confirmed), const char* text (confirmed: a VAR_STRING result))`
- **Name:** unnamed -> `UpdateEntryProgressText` (inferred: it is called last when a recipe entry is built, with "~1~ of ~2~ ingredients collected"; it plays the same role for type 7 that UPDATE_ENTRY_SUBHEADER plays for type 3, but whether they write the same widget field is unknown).
- **Does:** Sets the progress/summary text of a camp task-list entry ("2 of 4 ingredients collected").
- **Struct layout:** n/a
- **Evidence:** `interactive_campfire.c:20329` `sVar41 = VAR_STRING(2, "CAMP_RECIPE_LOG_MISSION_DTL", iVar32, iVar0); UILOG::_0x763637F9B838B0A7(7, uParam0->f_62, sVar41);`; `shop_moonshine_still.c:25766`. Calls 0/8.
- **Repo:** not used.
- **Implement in library:** yes if camp-style task lists (type 7) are built; otherwise no. Needs an in-game test of type 7 entries first.
- **RedM caveats:** varstring text.

### _UILOG_CLEAR_ALL_ENTRIES (0xB95B4EA6B1EDF035)
- **Listed:** `void _UILOG_CLEAR_ALL_ENTRIES()`
- **Verified:** `void ClearAllEntries()`
- **Name:** accurate.
- **Does:** Wipes the whole Log. Called at script/session reset points (main script start and replay cleanup, MP mission controller).
- **Struct layout:** n/a
- **Evidence:** `main.c:362`, `main.c:4574` (`if (iParam1 == -1) { UILOG::_UILOG_CLEAR_ALL_ENTRIES(); ...`), `pause_menu_replay_launcher.c:9519`, `fm_mission_controller.c:14056`. Calls 3/1.
- **Repo:** not used.
- **Implement in library:** no: destroys the game's own entries.
- **RedM caveats:** none known; destructive.

### _UILOG_ADD_OR_UPDATE_OBJECTIVE (0xB43163388484CC87)
- **Listed:** `void _UILOG_ADD_OR_UPDATE_OBJECTIVE(int p0, Hash p1, Hash p2, const char* p3, BOOL p4, BOOL p5, BOOL p6)`
- **Verified:** `void AddOrUpdateObjective(int entryType (confirmed), Hash entryId (confirmed), Hash objectiveId (confirmed: `GET_HASH_KEY(text key)`, or an item hash for recipes, or 0 for the header line), const char* text (confirmed: a GXT label key or a VAR_STRING result), BOOL completed (confirmed), BOOL p5 (inferred: shown as a checklist line; true in 5560 calls, false in 1056), BOOL p6 (inferred: a progress/counted line; true only in the 8 type 7 recipe item lines))`
- **Name:** accurate. Wrapper: `SetLogEntryObjective`.
- **Does:** Adds an objective line to an entry or updates the line with the same `objectiveId`; `completed` ticks it. For missions (type 1) the script passes `completed = (progress >= 0.9)` and `p5/p6 = false`; checklists pass `p5 = true`.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:52417` `ADD_OR_UPDATE_OBJECTIVE(1, func_85(cParam0), GET_HASH_KEY(sParam1), sParam1, fParam2 >= 0.9f, false, false)`; `gang3.c:44502` `(3, iParam1, GET_HASH_KEY(…), …, bVar1, true, false)`; `interactive_campfire.c:20316` `(7, id, iVar34, sVar35, bVar37, true, true)` with `sVar35 = VAR_STRING(130, "CAMP_RECIPE_LOG_OBJ", have, need, name)`. Calls 6635/14.
- **Repo:** not used. Not related to `native-objectives`, which posts to the feed (`_UI_FEED_POST_OBJECTIVE`).
- **Implement in library:** yes: the objective lines of a custom entry; the p5/p6 roles need an in-game check.
- **RedM caveats:** in game (2026-12-03) `text` is a plain string (a varstring shows its pointer digits); `bVar` args are BOOL (0/1).

### _0xA20398536B7F1134 (0xA20398536B7F1134)
- **Listed:** `void _0xA20398536B7F1134(Any p0, Any p1, Any p2, Any p3, Any p4, Any p5)`
- **Verified:** `void AddEntryRatingRow(int entryType (confirmed: 10), Hash entryId (confirmed), int rowIndex (confirmed: loop index 0-7), const char* goalText (confirmed: a pointer to a 64-char buffer), const char* scoreText (confirmed: a string such as "45%"), int p5 (inferred: always 1))`
- **Name:** unnamed -> `AddEntryRatingRow` (the `mission_rating_entry` widget has exactly `GoalText` and `ScoreText`).
- **Does:** Adds one goal/score row to a rated entry's details (up to 8 rows).
- **Struct layout:** `p3` points into `Global_1878314.f_1[i /*9 slots*/]`: slots 0-7 (64 bytes) are the goal text buffer (checked with `IS_STRING_NULL_OR_EMPTY_OR_SPACES(&f_1[i])`), slot 8 an int percentage (read as `.f_8 >= 0` to build "N%"). The native only reads the string at the start; the percent slot is used by the script, not passed.
- **Evidence:** `long_update.c:6314` `UILOG::_0xA20398536B7F1134(10, GET_HASH_KEY(&f_42), iVar1, &(Global_1878314.f_1[iVar1 /*9*/]), uVar6, 1)`; the loop at `:6300-6316`. Calls 0/1.
- **Repo:** not used.
- **Implement in library:** no: one online call site.
- **RedM caveats:** `goalText` as a plain string is unverified.

### _UILOG_SET_CACHED_OBJECTIVE (0xFA233F8FE190514C)
- **Listed:** `void _UILOG_SET_CACHED_OBJECTIVE(const char* p0)`
- **Verified:** `void SetCachedObjective(const char* text (confirmed: the final text of the objective just posted, usually a VAR_STRING-formatted string))`
- **Name:** accurate.
- **Does:** Stores the current objective text. Mission scripts call it each time they post the objective line to the feed. The stored text is read back by `GET_CACHED_OBJECTIVE`/`PRINT_CACHED_OBJECTIVE` (see those). That the pause menu's `Log.CurrentObjective` shows it is inferred (the UI binds `Log.CurrentObjective` as a rich text on the mission details and Log root screens; no script writes that path).
- **Struct layout:** n/a
- **Evidence:** `gang3.c:40533` `if (bParam3) UILOG::_UILOG_SET_CACHED_OBJECTIVE(sVar0); return func_1587(sVar0, iParam1, 0, 0, 1, 1);` (the objective post helper, which also clears feed channel 3 first at `:40524`); `gang3.c:52414` `SET_CACHED_OBJECTIVE(sVar0)` beside `ADD_OR_UPDATE_OBJECTIVE`. Calls 858/1.
- **Repo:** not used. `native-objectives` posts the line but never sets the cache, so the pause menu's current-objective text is not set for our objectives (inferred).
- **Implement in library:** yes: cheap; lets `native-objectives` keep the Log's current objective in step. Needs an in-game check that the pause-menu text changes.
- **RedM caveats:** plain string, confirmed in game (2026-12-03): a varstring is stored as its pointer's digits. The player menu's Log tab did not show the stored text.

### _UILOG_CLEAR_CACHED_OBJECTIVE (0xDFF0D417277B41F8)
- **Listed:** `void _UILOG_CLEAR_CACHED_OBJECTIVE()`
- **Verified:** `void ClearCachedObjective()`
- **Name:** accurate.
- **Does:** Clears the stored objective text, on mission cleanup/force cleanup.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:13554` in the force-cleanup branch before `MARK_ALL_ENTRIES_AVAILABILITY(0, "")`; `gang3.c:14795` `func_45() { UILOG::_UILOG_CLEAR_CACHED_OBJECTIVE(); }`. Calls 451/4.
- **Repo:** not used.
- **Implement in library:** yes: with SET.
- **RedM caveats:** none known.

### _UILOG_HAS_DISPLAYED_CACHED_OBJECTIVE (0xCC48FFBB45B54F71)
- **Listed:** `BOOL _UILOG_HAS_DISPLAYED_CACHED_OBJECTIVE()`
- **Verified:** `BOOL HasDisplayedCachedObjective()`
- **Name:** accurate.
- **Does:** True once the cached objective has been shown on the feed. Scripts use it to decide whether to re-post the objective after a restore/skip: `if (stateReached && !HasDisplayed) post objective`.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:53501` `bool func_1318() { return UILOG::_UILOG_HAS_DISPLAYED_CACHED_OBJECTIVE(); }`, used at `gang3.c:35849` `if (func_120(cParam0, 4) && !func_1318()) func_1290(cParam0, "GNG3_S5_OBJ1", ...)`. Calls 242/0.
- **Repo:** not used.
- **Implement in library:** yes: with the flag pair, for a faithful objective cache.
- **RedM caveats:** result via `Citizen.ResultAsInteger()`.

### _UILOG_CLEAR_HAS_DISPLAYED_CACHED_OBJECTIVE (0xA3108D6981A5CADB)
- **Listed:** `void _UILOG_CLEAR_HAS_DISPLAYED_CACHED_OBJECTIVE()`
- **Verified:** `void ClearHasDisplayedCachedObjective()`
- **Name:** accurate (hash differs from the SET twin only in the last nibble: ...CADB vs ...CADC).
- **Does:** Resets the "displayed" flag, right after a script re-posts an objective to the feed in a path where it wants the check to run again.
- **Struct layout:** n/a
- **Evidence:** `coachrobberies_gang1.c:19763` `func_508(sParam1, 7500, 0, 1, 0, 0, -1, -1, 0); UILOG::_UILOG_CLEAR_HAS_DISPLAYED_CACHED_OBJECTIVE();`; `mob2.c:53465`. Calls 6/0.
- **Repo:** not used.
- **Implement in library:** yes, with the pair; low priority.
- **RedM caveats:** none known.

### _UILOG_SET_HAS_DISPLAYED_CACHED_OBJECTIVE (0xA3108D6981A5CADC)
- **Listed:** `void _UILOG_SET_HAS_DISPLAYED_CACHED_OBJECTIVE()`
- **Verified:** `void SetHasDisplayedCachedObjective()`
- **Name:** accurate.
- **Does:** Marks the cached objective as shown; called each time the script puts the objective on the feed.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:52396` and `:52402` in `func_1290` (post helper); `gang3.c:86391` after `func_953(sParam1, 7500, ...)`. Calls 360/8.
- **Repo:** not used.
- **Implement in library:** yes, with the flag pair.
- **RedM caveats:** none known.

### _UILOG_GET_CACHED_OBJECTIVE (0x15A4461BEB788096)
- **Listed:** `const char* _UILOG_GET_CACHED_OBJECTIVE()` (natives.txt already lists it under this name and this hash; the scripts' call name matches, so no other name or hash is involved. The closest other hash-only native, `0x2A4765812202E671`, also returns a `char*` but is not it, see below.)
- **Verified:** `const char* GetCachedObjective()` (confirmed)
- **Name:** accurate.
- **Does:** Returns the stored objective text. Scripts copy it into their own buffers before they overwrite it (`StringCopy(&buf, GET_CACHED_OBJECTIVE(), 128)`) and some wrap it as a getter.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:86384` `StringCopy(&(cParam0->f_13146), UILOG::_UILOG_GET_CACHED_OBJECTIVE(), 128);`; `gang3.c:100528` `char* func_2964() { return UILOG::_UILOG_GET_CACHED_OBJECTIVE(); }`. Calls 541/0.
- **Repo:** not used.
- **Implement in library:** yes: read-back for tools/debug and for `native-objectives` (what the game thinks is current).
- **RedM caveats:** `Citizen.InvokeNative(0x15A4461BEB788096, Citizen.ResultAsString())`; empty string when nothing cached (not verified).

### _UILOG_PRINT_CACHED_OBJECTIVE (0xE9990552DEC71600)
- **Listed:** `void _UILOG_PRINT_CACHED_OBJECTIVE()`
- **Verified:** `void PrintCachedObjective()`
- **Name:** accurate-ish: "print" most likely means re-post the cached text to the objective feed (inferred; no call shows the feed result).
- **Does:** Re-shows the stored objective, called when a mission state that already had an objective is resumed (state flag 0x80000 set with the state flag 0x2000000).
- **Struct layout:** n/a
- **Evidence:** `gang3.c:40153` `if (func_121(cParam0, func_33(cParam0), 33554432) && func_8(cParam0, 524288)) UILOG::_UILOG_PRINT_CACHED_OBJECTIVE();`. Calls 215/0.
- **Repo:** not used. Would show on the feed's objective channel (see `docs/spec/objectives.md`).
- **Implement in library:** yes: a one-call "show the current objective again" if the cache is set; needs an in-game check of what it displays.
- **RedM caveats:** none known.

### _UILOG_SET_PENDING_DETAILS_ID (0x136A027CF37B0A4F)
- **Listed:** `Any _UILOG_SET_PENDING_DETAILS_ID(int p0, Hash p1)`
- **Verified:** `void SetPendingDetailsId(int kind (inferred: always 1 in 2124 of 2125 calls, even for type 3 entries), Hash entryId (confirmed))`. The return is never read (the listed `Any` is probably void).
- **Name:** accurate-ish (the "pending details" the Log opens). Wrapper: `SetLogDetailsTarget`.
- **Does:** Tells the Log which entry to open when the player takes up the "Hold ~INPUT_FEED_INTERACT~ for details" prompt of the "Log Updated" toast. Always called just before that toast. Maps to the `to_details`/`to_mission_details` links and `Log.CurrentDetailsContext`.
- **Struct layout:** n/a
- **Evidence:** `player_menu.c:3761` `UILOG::_UILOG_SET_PENDING_DETAILS_ID(1, iVar6)` right after choosing the toast `COL_ALL_LOG_UPDATED` / `COL_CTX_PLAYER_LOG`; `gang3.c:32547` `(1, iVar0)` after the treasure hunter entry is built. Calls 2124/1 (1572 use `iVar6`, 387 `iVar0`).
- **Repo:** not used.
- **Implement in library:** yes: makes the feed's details prompt open a custom entry.
- **RedM caveats:** the prompt flow is the feed's (`PLAYER_MENU` app link), see `docs/spec/feed.md`; not tested.

### _0x2A4765812202E671 (0x2A4765812202E671)
- **Listed:** `Any _0x2A4765812202E671()`
- **Verified:** `const char* ???()` (inferred from use: returns a string written to the player menu's footer).
- **Name:** unnamed -> unknown. Do not name from this evidence.
- **Does:** One call in the online `player_menu`: its result is passed to the footer-text writer (`DATABINDING_WRITE_DATA_STRING` + color `COLOR_WHITE`) for one player-menu page (case 3 of the page switch). Whether the page is the Log is unknown.
- **Struct layout:** n/a
- **Evidence:** `player_menu.c` (online) `:8627` `sVar0 = UILOG::_0x2A4765812202E671(); func_70(sVar0, joaat("COLOR_WHITE"));`, `func_70` at `:3221` writes `Global_1940239.f_1556.f_44.f_5`; page switch at `:1820`. Calls 0/1.
- **Repo:** not used.
- **Implement in library:** no: unknown role.
- **RedM caveats:** unknown.

### _UILOG_ADD_TOTAL_TAKE_ENTRY (0x60C59968E8E87E6B)
- **Listed:** `void _UILOG_ADD_TOTAL_TAKE_ENTRY(Hash p0, Hash p1, const char* p2, const char* p3, Hash p4)`
- **Verified:** `void AddTotalTakeEntry(Hash textureName (confirmed), Hash textureDictionary (confirmed), const char* header (confirmed: a VAR_STRING), const char* body (confirmed: a VAR_STRING with the amount), Hash style (confirmed: KTOTALTAKEENTRYNORMAL or KTOTALTAKEENTRYGANGSAVINGS))`
- **Name:** accurate. Matches `total_take_entry` bindings `Texture, TextureDict, Header, Body, Type` (the `Type` hash selects a color via the registry `sidemenu/total_take_entry_conversion`).
- **Does:** Adds one row to the mission-complete "Total Take" list in the Log (a member's cut or the gang savings cut).
- **Struct layout:** n/a
- **Evidence:** `gang3.c:34681` `ADD_TOTAL_TAKE_ENTRY(joaat("HEADSHOT_ARTHUR"), 1997120069, VAR_STRING(2, "MISSION_COMPLETE_TAKE_ARTHUR"), VAR_STRING(2, "MISSION_COMPLETE_TAKE_AMOUNT", iVar3), joaat("KTOTALTAKEENTRYNORMAL"))`; `gang3.c:34666` gang savings with `joaat("HUD_TOASTS")`. Calls 1430/0 (858 NORMAL, 572 GANGSAVINGS).
- **Repo:** not used.
- **Implement in library:** yes: a "mission take" card is a distinct piece of UI; needs a test of how the rows reach the screen (when the summary is set).
- **RedM caveats:** the amount line is a varstring with `~1$~` (a dollar amount fill); the gang entry is the only one with the second style seen.

### _UILOG_SET_TOTAL_TAKE_SUMMARY (0xD106B211EF1B8F04)
- **Listed:** `void _UILOG_SET_TOTAL_TAKE_SUMMARY(const char* p0, const char* p1)`
- **Verified:** `void SetTotalTakeSummary(const char* totalTakeText (confirmed: "Total Take ~1$~"), const char* totalGangSavingsText (confirmed: "Total Gang Savings ~1$~"))`
- **Name:** accurate.
- **Does:** Sets the two summary lines under the Total Take entries; called after the entries.
- **Struct layout:** n/a
- **Evidence:** `gang3.c:34783` `SET_TOTAL_TAKE_SUMMARY(VAR_STRING(2, "MISSION_COMPLETE_TAKE_TOTAL", iParam1), VAR_STRING(2, "MISSION_COMPLETE_TAKE_TOTAL_GANG", func_1227()))`. Calls 286/0.
- **Repo:** not used.
- **Implement in library:** yes, with ADD_TOTAL_TAKE_ENTRY.
- **RedM caveats:** varstrings; no native in UILOG clears the take list (gap).

### _UILOG_POST_NOTIFICATION (0x49E58FE6EF40B987)
- **Listed:** `int _UILOG_POST_NOTIFICATION(Any* data)`
- **Verified:** `void PostNotification(struct* data (confirmed, see layout))`. The listed `int` return is never used in any script (all 381 calls are statements).
- **Name:** accurate: it adds an item to the Log's notification list (`Log.Notifications.List`, widget `notification_item`), alongside the feed toast the script posts next. Wrapper: `PostLogNotification`.
- **Does:** Stores a notification in the Log's Notifications section. The story posts it for the RPG core level-ups ("Health Increased", "Level 5", icons `TOAST_RPG_LEVEL_*`), and the generic online toast helper posts every toast through it.
- **Struct layout:** 6 slots (48 bytes), as the scripts fill it:
  - `+0` (f_0) `const char*` title (a VAR_STRING; the online helper runs it through a colorizer `func_514/817(text, COLOR_PURE_WHITE)`)
  - `+8` (f_1) `const char*` body
  - `+16` (f_2) hash of the icon texture dictionary (e.g. `TOAST_RPG_LEVEL_HEALTH`; confirmed via the online helper where `iParam3` is also fed to the feed's dictionary slot) (inferred order)
  - `+24` (f_3) hash of the icon texture name (the story passes `GET_HASH_KEY(textName)`)
  - `+32` (f_4) notification kind (int): 1 in 377 story posts; online helper 1, 4, 5, 6; -1 in 7; a variable in 26
  - `+40` (f_5) detail/link id (int): 1, 2, 3 for health, stamina, deadeye (`func_2705`), -1 or a hash (e.g. `-1134602452`) elsewhere; likely picks what the "accept" selectable opens (`notification_item` has `acceptSelectable.FlowOp.Link`)
- **Evidence:** `gang3.c:83204` `sVar10.f_0 = sVar7; .f_1 = sVar1; .f_3 = iVar9; .f_2 = iVar8; .f_4 = 1; .f_5 = func_2705(iParam0); UILOG::_UILOG_POST_NOTIFICATION(&sVar10);`; `startup_mp.c:54112-54120` the same struct filled from `(title, body, iParam2, iParam3, iParam4, ..., iParam10)`; `net_main_offline.c:127044`. Calls 377/4.
- **Repo:** not used. `NativeLib.Feed` toasts do not add a Log notification.
- **Implement in library:** yes after a test: a Log notification entry is plausible for a "toast with details" feature; slot meanings f_4/f_5 are partly guessed.
- **RedM caveats:** needs a pointer to a 48-byte buffer: `Citizen.InvokeNative(0x49E58FE6EF40B987, buffer)` with a 48-byte buffer (the repo's `blob_pack` style); slots 0 and 1 hold string pointers in the scripts, which a Lua-built blob cannot easily provide, so this needs an in-game proof; do not pass a smaller blob (see Native pitfalls on blobs).

### _0xDA0A30153FCC0FFD (0xDA0A30153FCC0FFD)
- **Listed:** `void _0xDA0A30153FCC0FFD()`
- **Verified:** `void ???()` no args (confirmed).
- **Name:** unnamed -> `ShutdownLog` (inferred: called at framework shutdown, right after `_GAME_FRAMEWORK_MANAGER_SHUTDOWN`).
- **Does:** Called once in `startup_sp` and `startup_mp` as part of the session teardown. Presumably tears down the Log system's state.
- **Struct layout:** n/a
- **Evidence:** `startup_sp.c:121` `MISC::_GAME_FRAMEWORK_MANAGER_SHUTDOWN(); UILOG::_0xDA0A30153FCC0FFD();`; `startup_mp.c:683` same. Calls 1/1.
- **Repo:** not used.
- **Implement in library:** no: shutdown only.
- **RedM caveats:** do not call.

---

## Gaps & open questions

- **No in-game test exists for any UILOG native.** Every behavior above is from scripts and UI XML; the first use of each should be a small `/demos` round (in line with "Native pitfalls": check a name's RedM global or use `Citizen.InvokeNative(hash, ...)`).
- **Entry type 2** is never added by a literal call and only removed/checked; its meaning is unknown. Types 5, 6, 9 never appear. There is no confirmed list of what each type shows in the Log or which tab a type lands in; whether a custom resource's entry with type 3 (checklist) or type 1 (mission, which has replay/strand logic) is better is untested.
- **ADD_ENTRY_HASH:** the position's use (map pin? sort?) and the last int (`flags`, 0 in most calls) are unknown. `Dormant`/`Locked` mapping of states 1/2 and the reason text of the availability natives (always `""`) are inferred.
- **ADD_OR_UPDATE_OBJECTIVE:** the exact UI effect of `p5` and `p6`, and what a `0` objective id (the header line of recipes) does.
- **UPDATE_ENTRY_SUBHEADER vs `0x763637F9B838B0A7`:** both set a single progress string; whether they write the same field (`MissionDetails`) is unknown.
- **Cached objective:** the link to `Log.CurrentObjective` and the pause menu's objective text is inferred; `PRINT_CACHED_OBJECTIVE` is likely a feed re-post but no call shows the result. Whether `native-objectives` should set the cache is an open design question for in-game testing.
- **POST_NOTIFICATION:** slot order of dictionary/texture (+16/+24) is read from two call sites that appear to disagree on the naming of the variables (consistent with dictionary at +16 once traced through `startup_mp.c:46827`), and the meaning of `f_4`/`f_5` and the `color`/`transition` bindings of `notification_item` is unverified. The return value is unused.
- **`0x2A4765812202E671`** (returns a string for a player-menu footer) and **`0xDA0A30153FCC0FFD`** (shutdown) have no usable meaning beyond what is above.
- **Dictionary `1997120069` (0x7709A245)** is the dictionary of inventory-item art in the Log; its name is not in `_strings.txt`.
- **Total Take:** there is no UILOG native to clear the list; how it is reset between missions is unknown.
- `natives.json` has no comments for these natives, and the repo's `docs/notes/ui-fields` mentions the Log widgets only in a plan (`plan.md` D14, invite details), not the entries.
