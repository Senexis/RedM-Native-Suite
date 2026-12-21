# UIAPPS, UIEVENTS, UISTATEMACHINE natives (35)

Sources: repo docs (in-game facts), decompiled scripts (`script_rel`, `script_mp_rel`, no `_aggregate.c`), UI XML, alloc8or DB. Call counts are `calls (files story/online)`. Repo line numbers are in `resources/native-lib/client/{app,ui_events,flow}.lua` unless stated.

## Namespace overview

- **UIAPPS (19)**: a "UI app" is a top-level game screen (`SHOP_MENU`, `PLAYER_MENU`, `ABILITIES`, `LEADERBOARDS`, `TRANSLATION_OVERLAY`, `PAUSE_MENU`...), addressed by `joaat(name)`. Natives launch it (optionally at an *entry* hash), ask whether it may launch, query running/active/transitioning, request a *transition* hash (page change inside the app's flow, e.g. `NEXT_SCENE`, `PREV_SCENE`, `HIDE_INFO`) and close it. The `const char*` variants (`IS_UIAPP_RUNNING`, `_CLOSE_UIAPP*`, `LAUNCH_UIAPP_WITH_ENTRY`) take plain strings that the engine hashes; the scripts use them in only a few places, the `_BY_HASH` ones everywhere. Launch results (`eUiLaunchResult`): 0 success, 1 blocked, 2 failed (game-ui.md:13; scripts only ever test `== 0`, `== 1 || == 2`, `!= 0`). "Running" = app loaded; "active" = running and holds input (repo doc comment, App.IsActive); scripts often test `RUNNING || ACTIVE` before closing.
- **UIEVENTS (4)**: a per-channel FIFO of events the UI flow posts to scripts (XML `StateDispatchScriptEvent`, `Channel`, e.g. `GENERIC_SHOP_UI_EVENTS`, with `Type` = `UISCRIPTEVENTTYPE_*`, `HashParameter`; Flows/shops/generic_shop_ui_flow_ymt.xml:1015-1046). Scripts loop `while (IS_PENDING(ch)) { if (PEEK(ch,&ev)) {...} POP(ch); }`. The channel is the hash (`joaat("GENERIC_SHOP_UI_EVENTS")` or an arbitrary hash constant such as 295954112).
- **UISTATEMACHINE (12)**: *flow blocks* (UI flow XML `rage__fwuiFlowBlock`) are requested, polled until loaded, entered at an *entry point* hash (0 = default) and then a *state machine* (hash) is created on the block. Natives then drive it by transitions or exit. Teardown order: destroy state machine, then release the block. Observed in scripts: the block handle returned by `_UIFLOWBLOCK_REQUEST` is passed both as block and as state machine name in some scripts (`UI_STATE_MACHINE_CREATE(*uParam0, *uParam0)`, fme_wildlife_photographer.c:4412), which fits the repo's note that "the name hashes to the block" (spec/inspect.md:47): the handle appears to equal the requested hash (inferred). `_UIFLOWBLOCK_RELEASE` takes a POINTER to the handle (`&(uParam0->f_4)`), unlike every other flow native.
- **Shared struct**: only `UI_SCRIPT_EVENT` (4 x 8-byte fields, 32 bytes): f_0 (0x00) eventType (`eUIScriptEventType`), f_1 (0x08) intParam, f_2 (0x10) hashParam, f_3 (0x18) datastoreParam (databinding id). Used by GET/PEEK_MESSAGE.

---

## UIEVENTS

### EVENTS_UI_IS_PENDING (0x67ED5A7963F2F722)
- **Listed:** `BOOL EVENTS_UI_IS_PENDING(Hash hash)`
- **Verified:** `BOOL EVENTS_UI_IS_PENDING(Hash channel)`. channel (confirmed): the channel name hash.
- **Name:** accurate (old name `_EVENT_MANAGER_IS_EVENT_PENDING`). Wrapper: `IsUiEventPending`.
- **Does:** True while at least one event waits on the channel. Used as the loop condition of every event reader.
- **Struct layout:** n/a
- **Evidence:** generic_shop_ui_events.c:44 `while (UIEVENTS::EVENTS_UI_IS_PENDING(iScriptParam_0) && bVar8)`; shop_camp_butchertable.c:10813 `while (UIEVENTS::EVENTS_UI_IS_PENDING(iLocal_32)) { ...POP_MESSAGE }` (drain-and-drop); 349 calls (248/56 files).
- **Repo:** yes, `EventsUiIsPending` ui_events.lua:33 (via `UiEvents.IsPending`; also Drain/Clear loops). Matches.
- **Implement in library:** yes: already wrapped; basis of Drain/Clear.
- **RedM caveats:** result is 0/1; wrapped with `Util.IsTrue`. Channel must be an unsigned/signed 32-bit hash; fine either way.

### EVENTS_UI_GET_MESSAGE (0xE24E957294241444)
- **Listed:** `BOOL EVENTS_UI_GET_MESSAGE(Hash hash, Any* eventData)`
- **Verified:** `BOOL EVENTS_UI_GET_MESSAGE(Hash channel, UI_SCRIPT_EVENT* outEvent)`. channel (confirmed); outEvent (confirmed pointer; 32-byte struct, size inferred from PEEK).
- **Name:** accurate-ish (inferred: reads the front event AND removes it, i.e. PEEK + POP; unverified, one call). Proposed `PopUiEvent` / `TakeUiEvent` only if confirmed.
- **Does:** Fills the struct with the front event, returns true if one was read. Whether it also pops is unknown; the single script call has no POP after it, but that script's loop pops elsewhere (see butchertable.c:10813 region).
- **Struct layout:** same `UI_SCRIPT_EVENT` as PEEK. Here the script declares only `vector3 vLocal_27` (3 slots) and compares `.z` (offset 0x10 = hashParam) to `-1109607627` / `-1754437828` (shop_camp_butchertable.c:24362-24370), so the 4th field (datastore, 0x18) spills into the next local.
- **Evidence:** shop_camp_butchertable.c:24362 `if (UIEVENTS::EVENTS_UI_GET_MESSAGE(iLocal_32, &vLocal_27))`; channel `iLocal_32 = 295954112` (line 56); 1 call (0/1 files).
- **Repo:** no.
- **Implement in library:** no: only one camp script uses it; PEEK + POP is equivalent and proven.
- **RedM caveats:** needs InvokeNative with a 32-byte buffer (DataView.ArrayBuffer(32)); undefined whether it pops, so do not mix with POP until tested.

### EVENTS_UI_PEEK_MESSAGE (0x90237103F27F7937)
- **Listed:** `BOOL EVENTS_UI_PEEK_MESSAGE(Hash hash, Any* eventData)`
- **Verified:** `BOOL EVENTS_UI_PEEK_MESSAGE(Hash channel, UI_SCRIPT_EVENT* outEvent)`. channel (confirmed); outEvent (confirmed, 32 bytes).
- **Name:** accurate (old `_EVENT_MANAGER_PEEK_EVENT`). Wrapper: `PeekUiEvent`.
- **Does:** Copies the front event of the channel into the struct without removing it; true if read. Callers then `POP_MESSAGE`.
- **Struct layout:** UI_SCRIPT_EVENT: 0x00 int eventType (hash-valued `eUIScriptEventType`, e.g. -722926211, -1151569080, `UISCRIPTEVENTTYPE_NEW_ACTIVITY` in the flow XML); 0x08 int intParam (e.g. palette/list index, `func_6(sVar3.f_1)`); 0x10 Hash hashParam (e.g. `GENERIC_SHOP_UI_PALETTE_FOCUS`, `GENERIC_SHOP_UI_ENTRY`); 0x18 int datastoreParam (databinding entry id, checked with `DATABINDING_IS_ENTRY_VALID(sVar3.f_3)`). The script declares the struct as `sVar3` with f_0..f_3.
- **Evidence:** generic_shop_ui_events.c:46 `if (UIEVENTS::EVENTS_UI_PEEK_MESSAGE(iScriptParam_0, &sVar3))` then `DATABINDING_IS_ENTRY_VALID(sVar3.f_3)`, `switch (sVar3.f_0)`, `sVar3.f_2 == joaat("GENERIC_SHOP_UI_PALETTE_FOCUS")`; flow XML 1027-1031 posts `NEW_ACTIVITY` with HashParameter `GENERIC_SHOP_UI_ENTRY`; 335 calls (248/55).
- **Repo:** yes, by hash `Citizen.InvokeNative(0x90237103F27F7937, channel, buffer:Buffer())` ui_events.lua:44, reads Int32 at 0/8/16/24. Matches the layout exactly.
- **Implement in library:** yes: wrapped; the repo reads kind/int/hash/datastore as above.
- **RedM caveats:** buffer arg, so InvokeNative with `DataView.ArrayBuffer(32)`; result as default (int 0/1) is fine. The hash field read signed then converted (`Util.ToUnsigned`). Do not pass a smaller buffer (writes 32 bytes).

### EVENTS_UI_POP_MESSAGE (0x8E8A2369F48EC839)
- **Listed:** `void EVENTS_UI_POP_MESSAGE(Hash hash)`
- **Verified:** `void EVENTS_UI_POP_MESSAGE(Hash channel)`. channel (confirmed).
- **Name:** accurate (old `_EVENT_MANAGER_POP_EVENT`). Wrapper: `PopUiEvent`.
- **Does:** Removes the front event of the channel. Also used alone in a loop to discard stale events (butchertable.c:10813-10815).
- **Struct layout:** n/a
- **Evidence:** shop_camp_butchertable.c:10813-10815 `while (IS_PENDING(iLocal_32)) { UIEVENTS::EVENTS_UI_POP_MESSAGE(iLocal_32); }`; generic_shop_ui_events (peek then pop per event); 455 calls (248/56).
- **Repo:** yes, `EventsUiPopMessage` ui_events.lua:59/85/103.
- **Implement in library:** yes: wrapped (Pop, Drain, Clear, `App.ClearEvents`).
- **RedM caveats:** none; no return.

---

## UIAPPS

### IS_UIAPP_ACTIVE_BY_HASH (0x25B7A0206BDFAC76)
- **Listed:** `BOOL IS_UIAPP_ACTIVE_BY_HASH(Hash appNameHash)`
- **Verified:** `BOOL IS_UIAPP_ACTIVE_BY_HASH(Hash appName)`. appName (confirmed).
- **Name:** accurate. Wrapper: `IsUiAppActive`.
- **Does:** True while the app is running and holds the input/focus (repo's reading, App.IsActive). Scripts guard `TRANSITIONING` and close calls with it.
- **Struct layout:** n/a
- **Evidence:** shop_honor_mp.c:8233 `if (IS_UIAPP_ACTIVE_BY_HASH(joaat("SHOP_MENU")) && IS_UIAPP_TRANSITIONING_BY_HASH(joaat("SHOP_MENU")))`; laramie1.c:52144 `if (IS_UIAPP_ACTIVE_BY_HASH(joaat("PLAYER_MENU"))) _CLOSE_UIAPP_BY_HASH(...)`; fme_wildlife_photographer.c:9132 `RUNNING || ACTIVE` then close; 570 calls (271/84).
- **Repo:** yes, `IsUiappActiveByHash` app.lua:112, 121; leaderboard screen.lua:321 (`IsRunning or IsActive`).
- **Implement in library:** yes: wrapped (`App.IsActive`, `App.CanTransition`).
- **RedM caveats:** returns 0/1; `Util.IsTrue`.

### IS_ANY_UIAPP_ACTIVE (0xAC959AB99AAF3D9F)
- **Listed:** `BOOL IS_ANY_UIAPP_ACTIVE()`
- **Verified:** `BOOL IS_ANY_UIAPP_ACTIVE()`. No params.
- **Name:** accurate. Wrapper: `IsAnyUiAppActive`.
- **Does:** True if any UI app is active. The intro scripts use it to decide to `_CLOSE_ALL_UIAPPS` before cutscenes.
- **Struct layout:** n/a
- **Evidence:** mp_intro.c:19688 `if (UIAPPS::IS_ANY_UIAPP_ACTIVE()) { UIAPPS::_CLOSE_ALL_UIAPPS(); }`; mp_freemode_tutorial.c:6899; 2 calls (0/2).
- **Repo:** no.
- **Implement in library:** no: `IS_ANY_UIAPP_RUNNING` covers the same need; only two intro scripts use it.
- **RedM caveats:** none known.

### IS_UIAPP_RUNNING_BY_HASH (0x4E511D093A86AD49)
- **Listed:** `BOOL IS_UIAPP_RUNNING_BY_HASH(Hash appNameHash)`
- **Verified:** `BOOL IS_UIAPP_RUNNING_BY_HASH(Hash appName)`. appName (confirmed).
- **Name:** accurate. Wrapper: `IsUiAppRunning`.
- **Does:** True while the app is loaded/running, even if it has no focus (e.g. pause menu over it) or is closing (see CAN_LAUNCH).
- **Struct layout:** n/a
- **Evidence:** net_ugc_end_flow.c:1504 `IS_UIAPP_RUNNING_BY_HASH(joaat("ABILITIES")) || IS_UIAPP_ACTIVE_BY_HASH(...)`; repo game-ui.md:14; 553 calls (34/78).
- **Repo:** yes, `IsUiappRunningByHash` app.lua:105, 122; native-shop uses the string variant (render.lua:2464, card.lua:94, keyboard.lua:99).
- **Implement in library:** yes: wrapped (`App.IsRunning`).
- **RedM caveats:** 0/1 result.

### IS_UIAPP_RUNNING (0xDE4A9B35D028979F)
- **Listed:** `BOOL IS_UIAPP_RUNNING(const char* appName)`
- **Verified:** `BOOL IS_UIAPP_RUNNING(const char* appName)`. appName (confirmed string; engine hashes it; repo calls it in game with `Util.APP` = "shop_menu").
- **Name:** accurate. Same as the by-hash one.
- **Does:** String form of IS_UIAPP_RUNNING_BY_HASH.
- **Struct layout:** n/a
- **Evidence:** shop_harriet.c:12686 `IS_UIAPP_RUNNING("player_menu")`; net_moonshine_property.c:12367 `IS_UIAPP_RUNNING("progress_menu")`; 4 calls (0/2).
- **Repo:** yes: `IsUiappRunning(Util.APP) == 1` in native-shop (render.lua:2464, card.lua:94, keyboard.lua:99). Works in game; note it compares `== 1`.
- **Implement in library:** no: by-hash wrapper covers it; migrate native-shop to `App.IsRunning`.
- **RedM caveats:** string args fine in Lua. Return is 0/1.

### IS_ANY_UIAPP_RUNNING (0xDB30BEC7A7A5CBD3)
- **Listed:** `BOOL IS_ANY_UIAPP_RUNNING()`
- **Verified:** `BOOL IS_ANY_UIAPP_RUNNING()`.
- **Name:** accurate. Wrapper: `IsAnyUiAppRunning`.
- **Does:** True if any UI app runs. Scripts use it as "UI is up" check: gate before closing all apps (`if (!IS_ANY_UIAPP_RUNNING()) return; _CLOSE_ALL_UIAPPS();`) and to refuse starting an interaction (`!bParam7 && IS_ANY_UIAPP_RUNNING()` -> return 0).
- **Struct layout:** n/a
- **Evidence:** satchel_ui_event_handler.c:11928-11932; fme_wildlife_photographer.c:6539-6543; satchel_ui_event_handler.c:19129; 100 calls (6/45).
- **Repo:** no.
- **Implement in library:** yes: cheap gate for "something else holds the screen"; the shop-style resources would use it before launching.
- **RedM caveats:** 0/1 result. Includes the pause menu app and any HUD-ish apps that the game itself launched (not verified which apps count), so test before relying.

### _GET_UIAPP_CURRENT_ACTIVITY_BY_HASH (0x96FD694FE5BE55DC)
- **Listed:** `Hash _GET_UIAPP_CURRENT_ACTIVITY_BY_HASH(Hash appNameHash)`
- **Verified:** `Hash _GET_UIAPP_CURRENT_ACTIVITY_BY_HASH(Hash appName)`. appName (confirmed). Return (confirmed): hash of the app's current activity/entry/state (compared to `joaat("ABILITIES_MENU_LOADOUT")`).
- **Name:** accurate. Wrapper: `GetUiAppCurrentActivity`.
- **Does:** Returns the hash of the page/activity the app is on (the same hashes carried by `NEW_ACTIVITY` events). Abilities scripts switch on it; 0 presumably when none (inferred).
- **Struct layout:** n/a
- **Evidence:** fme_wildlife_photographer.c:46036-46037 `iVar1 = _GET_UIAPP_CURRENT_ACTIVITY_BY_HASH(joaat("ABILITIES")); if (iVar1 == joaat("ABILITIES_MENU_LOADOUT"))`; net_main_offline.c:81079 `return ..._BY_HASH(joaat("ABILITIES"))`; 84 calls (1/43), all for `ABILITIES`.
- **Repo:** no; `native-abilities` tracks the page by events instead.
- **Implement in library:** yes: lets any app wrapper read the current page without event bookkeeping; verify in game for non-ABILITIES apps first.
- **RedM caveats:** returns an unsigned or signed hash; convert with `Util.ToUnsigned` before comparing. Only seen with ABILITIES.

### _CLOSE_UIAPP_BY_HASH (0x2FF10C9C3F92277E)
- **Listed:** `void _CLOSE_UIAPP_BY_HASH(Hash appNameHash)`
- **Verified:** `void _CLOSE_UIAPP_BY_HASH(Hash appName)`. appName (confirmed).
- **Name:** accurate. Wrapper: `CloseUiApp`.
- **Does:** Asks the app to close with its exit flow/animation (the app stays "running" until finished, so a following launch is BLOCKED for ~630-650 ms, game-ui.md:240).
- **Struct layout:** n/a
- **Evidence:** laramie1.c:52144-52146 guarded by `IS_UIAPP_ACTIVE_BY_HASH`; shop_handheld uses the string form; 499 calls (276/80).
- **Repo:** yes, `CloseUiappByHash` app.lua:142 (`App.Close`).
- **Implement in library:** yes: wrapped.
- **RedM caveats:** no return.

### _CLOSE_UIAPP_BY_HASH_IMMEDIATE (0x04428420A248A354)
- **Listed:** `void _CLOSE_UIAPP_BY_HASH_IMMEDIATE(Hash appNameHash)`
- **Verified:** `void ...(Hash appName)`. appName (confirmed).
- **Name:** accurate. Wrapper: `CloseUiAppImmediate`.
- **Does:** Closes with no exit animation; scripts use it before cutscenes/session end, always together with pause menu and ABILITIES.
- **Struct layout:** n/a
- **Evidence:** net_ugc_end_flow.c:1502 `_CLOSE_UIAPP_BY_HASH_IMMEDIATE(joaat("PAUSE_MENU"))`, :1504-1506 same for `ABILITIES`; fme_wildlife_photographer.c:9134; 34 calls (1/28).
- **Repo:** yes, `CloseUiappByHashImmediate` app.lua:140 (on errors / resource stop).
- **Implement in library:** yes: wrapped.
- **RedM caveats:** none.

### _CLOSE_UIAPP (0x818C6CA9B659E8EC)
- **Listed:** `void _CLOSE_UIAPP(const char* appName)`
- **Verified:** `void _CLOSE_UIAPP(const char* appName)` (confirmed).
- **Name:** accurate; string form of `_CLOSE_UIAPP_BY_HASH`.
- **Does:** Closes the app by name with animation.
- **Struct layout:** n/a
- **Evidence:** shop_harriet.c:12731 `_CLOSE_UIAPP("player_menu")`; shop_handheld.c:2104 `_CLOSE_UIAPP("shop_menu")`; 3 calls (0/2).
- **Repo:** yes, `CloseUiapp(Util.APP)` native-shop menu/nav.lua:1109 (works in game, game-ui.md:17).
- **Implement in library:** no: `App.Close` (by hash) covers it; native-shop could switch to it.
- **RedM caveats:** none.

### _CLOSE_UIAPP_IMMEDIATE (0x3015635426D1B17C)
- **Listed:** `void _CLOSE_UIAPP_IMMEDIATE(const char* appName)`
- **Verified:** same shape (string appName, confirmed).
- **Name:** accurate.
- **Does:** Immediate close by name.
- **Struct layout:** n/a
- **Evidence:** winter1.c:18071 `_CLOSE_UIAPP_IMMEDIATE("opening_credits_sequence")`; 1 call (1/0).
- **Repo:** no.
- **Implement in library:** no: story-only single use; by-hash immediate covers it.
- **RedM caveats:** none.

### _CLOSE_ALL_UIAPPS (0xAD7B70F7230C5A12)
- **Listed:** `void _CLOSE_ALL_UIAPPS()`
- **Verified:** `void _CLOSE_ALL_UIAPPS()`.
- **Name:** accurate. Wrapper: `CloseAllUiApps`.
- **Does:** Closes every running UI app with animation. Scripts call it after `if (!IS_ANY_UIAPP_RUNNING()) return;` (session end / mission start).
- **Struct layout:** n/a
- **Evidence:** satchel_ui_event_handler.c:11928-11932; fme_hot_property.c:6270; mp_intro.c:19688-19690; 59 calls (2/44).
- **Repo:** no.
- **Implement in library:** no: would also close other resources' apps and the pause menu; a library function would be a footgun. Offer only as an admin/debug helper.
- **RedM caveats:** none known; closes the pause menu app too.

### _CLOSE_ALL_UIAPPS_IMMEDIATE (0x12769EEB8DBD7A7B)
- **Listed:** `void _CLOSE_ALL_UIAPPS_IMMEDIATE()`
- **Verified:** `void ()`.
- **Name:** accurate.
- **Does:** Same, no animation; used on cutscene/intro starts.
- **Struct layout:** n/a
- **Evidence:** net_cutscene.c:5857; mp_intro.c:12132; net_ugc_end_flow.c:422; 4 calls (0/4).
- **Repo:** no.
- **Implement in library:** no: same reason as `_CLOSE_ALL_UIAPPS`.
- **RedM caveats:** none known.

### LAUNCH_UIAPP_BY_HASH_WITH_ENTRY (0xC1BCF31E975B3195)
- **Listed:** `int LAUNCH_UIAPP_BY_HASH_WITH_ENTRY(Hash appNameHash, Hash entryHash)`
- **Verified:** `int (eUiLaunchResult) LAUNCH_UIAPP_BY_HASH_WITH_ENTRY(Hash appName, Hash entryPoint)`. appName, entryPoint (confirmed). Return (confirmed): 0 success, 1 blocked, 2 failed.
- **Name:** accurate. Wrapper: `LaunchUiAppWithEntry`.
- **Does:** Starts the app at the named entry of its flow. Scripts treat `== 0` as launched and retry otherwise; BLOCKED means another app/still-closing app prevents it (use CAN_LAUNCH first).
- **Struct layout:** n/a
- **Evidence:** shop_honor_mp.c:36648 `LAUNCH_UIAPP_BY_HASH_WITH_ENTRY(joaat("SHOP_MENU"), joaat("GENERIC_SHOP"))`, `if (iVar0 == 0)`; fme_wildlife_photographer.c:28830 `LEADERBOARDS`; one caller checks `iVar21 == 1 || iVar21 == 2`; 213 calls (42/69).
- **Repo:** yes, `LaunchUiappByHashWithEntry` app.lua:39 (`App.Launch`), result mapped by `Enums.AppLaunchResults`. Matches.
- **Implement in library:** yes: wrapped.
- **RedM caveats:** int result; hashes via `joaat` (unsigned fine). Entry hash may be 0 for default (unverified for launch).

### LAUNCH_UIAPP_BY_HASH (0xC8FC7F4E4CF4F581)
- **Listed:** `int LAUNCH_UIAPP_BY_HASH(Hash appNameHash)`
- **Verified:** `int LAUNCH_UIAPP_BY_HASH(Hash appName)`; returns eUiLaunchResult (confirmed by `== 0` tests, `iVar0 = LAUNCH_UIAPP_BY_HASH(joaat("HUB")); if (iVar0 == 0)`).
- **Name:** accurate. Wrapper: `LaunchUiApp`.
- **Does:** Launches at the app's default entry.
- **Struct layout:** n/a
- **Evidence:** net_main_offline.c:77790-77791; net_main_offline.c:57227 `LAUNCH_UIAPP_BY_HASH(joaat("MAP"))`; satchel_ui_event_handler.c:1433 `COLLECTORS`; 70 calls (10/20).
- **Repo:** yes, `LaunchUiappByHash` app.lua:38 and native-business trader_menu.lua:794 (checks `result ~= APP_LAUNCH_SUCCESS`).
- **Implement in library:** yes: wrapped.
- **RedM caveats:** int result.

### LAUNCH_UIAPP_WITH_ENTRY (0x7B2027BAC5C8EC89)
- **Listed:** `int LAUNCH_UIAPP_WITH_ENTRY(const char* appName, const char* entry)`
- **Verified:** `int (eUiLaunchResult) (const char* appName, const char* entry)` (confirmed; `== 0` test in player_menu.c:186).
- **Name:** accurate; string form.
- **Does:** Launch by names. game-ui.md:13 documents `LaunchUiappWithEntry("shop_menu", "generic_shop")` returning 0/1/2.
- **Struct layout:** n/a
- **Evidence:** player_menu.c:186 `if (LAUNCH_UIAPP_WITH_ENTRY("player_menu", sVar3) == 0 || bVar1)`; satchel_ui_event_handler.c:1106 `("player_menu", "mp_moonshine_selection")`; camera_item.c:1856 `("social_club_feed", "launch_to_photos")`; 21 calls (4/16).
- **Repo:** no direct call now (docs mention it; the library uses the hash form).
- **Implement in library:** no: hash form is wrapped; names hash identically.
- **RedM caveats:** int result.

### CAN_LAUNCH_UIAPP_BY_HASH_WITH_ENTRY (0x16F47D434B6086BF)
- **Listed:** `BOOL CAN_LAUNCH_UIAPP_BY_HASH_WITH_ENTRY(Hash appNameHash, Hash entryHash)`
- **Verified:** `BOOL (Hash appName, Hash entryPoint)` (confirmed).
- **Name:** accurate. Wrapper: `CanLaunchUiAppWithEntry`.
- **Does:** True if a launch would not be BLOCKED right now (no conflicting or still-closing app). Scripts gate launches with it.
- **Struct layout:** n/a
- **Evidence:** net_mc_vs_mission_intro.c:30932 `if (CAN_LAUNCH_UIAPP_BY_HASH_WITH_ENTRY(joaat("LOBBIES_MENU"), joaat("DEFAULT_ENTRY")))`; tg_p.c:30343 `if (!...(joaat("TRANSLATION_OVERLAY"), joaat("MINIGAME")))`; 2 calls (0/2).
- **Repo:** yes, `CanLaunchUiappByHashWithEntry` app.lua:30 (`App.CanLaunch`); in-game, a launch right after a close waits ~630-650 ms (game-ui.md:240).
- **Implement in library:** yes: wrapped.
- **RedM caveats:** 0/1 result.

### CAN_LAUNCH_UIAPP_BY_HASH (0xE555EC27D65EDE80)
- **Listed:** `BOOL CAN_LAUNCH_UIAPP_BY_HASH(Hash appNameHash)`
- **Verified:** `BOOL (Hash appName)` (confirmed).
- **Name:** accurate. Wrapper: `CanLaunchUiApp`.
- **Does:** As above, default entry. Shop scripts `if (!CAN_LAUNCH...) return;` before launching.
- **Struct layout:** n/a
- **Evidence:** shop_honor_mp.c:37013 `if (!UIAPPS::CAN_LAUNCH_UIAPP_BY_HASH(iVar0)) return;` followed by `LAUNCH_..._WITH_ENTRY(iVar0, iVar1)`; stage_coach.c:2278 `FAST_TRAVEL_MENU`; 36 calls (7/29).
- **Repo:** yes, `CanLaunchUiappByHash` app.lua:29.
- **Implement in library:** yes: wrapped. Note scripts pair the plain CAN_LAUNCH with a WITH_ENTRY launch; the repo's entry-less check with an entry launch may differ in edge cases (unknown).
- **RedM caveats:** 0/1.

### REQUEST_UIAPP_TRANSITION_BY_HASH (0x7689CD255655BFD7)
- **Listed:** `BOOL REQUEST_UIAPP_TRANSITION_BY_HASH(Hash appNameHash, Hash transitionHash)`
- **Verified:** `BOOL (Hash appName, Hash transition)` (confirmed). Return: true if the app took the request (scripts `if (!REQUEST...(joaat("MAP"), joaat("HIDE_INFO")))`, shop wrappers return it).
- **Name:** accurate. Wrapper: `RequestUiAppTransition`.
- **Does:** Posts a transition key (link name such as `NEXT_SCENE`, `PREV_SCENE`, a scene key, `HIDE_INFO`) to the app's flow. Refused (false) while the app is mid-transition or not ready.
- **Struct layout:** n/a
- **Evidence:** shop_honor_mp.c:39505 `return REQUEST_UIAPP_TRANSITION_BY_HASH(joaat("SHOP_MENU"), joaat("NEXT_SCENE"))`; `...(joaat("MAP"), joaat("HIDE_INFO"))` guarded by `if (!`; 187 calls (25/55).
- **Repo:** yes, `RequestUiappTransitionByHash` app.lua:131. game-ui.md:16 notes the retry on refusal is unverified in game.
- **Implement in library:** yes: wrapped (`App.RequestTransition`).
- **RedM caveats:** 0/1.

### IS_UIAPP_TRANSITIONING_BY_HASH (0x42095B886D30DE66)
- **Listed:** `BOOL IS_UIAPP_TRANSITIONING_BY_HASH(Hash appNameHash)`
- **Verified:** `BOOL (Hash appName)` (confirmed).
- **Name:** accurate. Wrapper: `IsUiAppTransitioning`.
- **Does:** True while the app moves between states; transitions requested then are refused. Shops use it as `ACTIVE && TRANSITIONING` to hold their prompts.
- **Struct layout:** n/a
- **Evidence:** shop_honor_mp.c:8233 `if (IS_UIAPP_ACTIVE_BY_HASH(joaat("SHOP_MENU")) && IS_UIAPP_TRANSITIONING_BY_HASH(joaat("SHOP_MENU")))`; 112 calls (0/29, online only).
- **Repo:** yes, `IsUiappTransitioningByHash` app.lua:123; native-shop input.lua:198 (`== 1`) and nav.lua:62,262.
- **Implement in library:** yes: wrapped (`App.CanTransition`).
- **RedM caveats:** 0/1.

---

## UISTATEMACHINE

### _UIFLOWBLOCK_REQUEST (0xC0081B34E395CE48)
- **Listed:** `Any _UIFLOWBLOCK_REQUEST(Any p0)`
- **Verified:** `int flowBlock _UIFLOWBLOCK_REQUEST(Hash flowName)`. flowName (confirmed: `joaat("CATALOG/CATALOG_PRELOADER_FLOW")`, `joaat("SHOP_BROWSING_MAIN_FLOW")`, raw hashes). Return (confirmed): handle; 0 means failed (legendary_animal_map.c:359-361). Appears equal to the requested hash (inferred; see overview).
- **Name:** accurate. Wrapper: `RequestUiFlow`.
- **Does:** Starts streaming the flow block's resources; poll `_UIFLOWBLOCK_IS_LOADED`.
- **Struct layout:** n/a
- **Evidence:** legendary_animal_map.c:359 `uParam0->f_4 = _UIFLOWBLOCK_REQUEST(uParam0->f_1); if (uParam0->f_4 == 0) return 2;`; fme_wildlife_photographer.c:1473 `*uParam0 = _UIFLOWBLOCK_REQUEST(-434015292)`; 256 calls (38/61).
- **Repo:** yes, `UiflowblockRequest` flow.lua:29. Note: a wrong name hash (`scoretimer_preloader_flow` vs `-119209833`) never loads (hud.md:761).
- **Implement in library:** yes: wrapped.
- **RedM caveats:** int result; the hash is an unsigned Lua number from `joaat` which works.

### _UIFLOWBLOCK_RELEASE (0xF320A77DD5F781DF)
- **Listed:** `void _UIFLOWBLOCK_RELEASE(Any p0)`
- **Verified:** `void (int* flowBlock)`. flowBlock (confirmed POINTER: scripts pass `&(uParam0->f_1211)`, `iParam0` as a reference).
- **Name:** accurate. Wrapper: `ReleaseUiFlow`.
- **Does:** Releases the requested flow block. Scripts clear their own copy afterwards (`uParam0->f_4 = 0`), suggesting the native may not zero it (unknown).
- **Struct layout:** one 8-byte slot holding the block handle (read by the native; whether it is also written is unknown).
- **Evidence:** legendary_animal_map.c:325-326 `_UIFLOWBLOCK_RELEASE(&(uParam0->f_4)); uParam0->f_4 = 0;`; generic: `UI_STATE_MACHINE_DESTROY(-1468895189); _UIFLOWBLOCK_RELEASE(&(uParam0->f_1211));`; fme_wildlife_photographer.c:2965-2966; 251 calls (38/61).
- **Repo:** yes, by hash with `Citizen.PointerValueIntInitialized(block)` flow.lua:56. Matches the pointer shape.
- **Implement in library:** yes: wrapped (`Flow.ReleaseBlock`, `Flow.Release`).
- **RedM caveats:** needs InvokeNative with a pointer (`PointerValueIntInitialized`); no Lua global should be used with a bare integer.

### _UIFLOWBLOCK_IS_LOADED (0x10A93C057B6BD944)
- **Listed:** `Any _UIFLOWBLOCK_IS_LOADED(Any p0)`
- **Verified:** `BOOL (int flowBlock)` (confirmed value; `if (!_UIFLOWBLOCK_IS_LOADED(uParam0->f_4)) return 0;`).
- **Name:** accurate. Wrapper: `IsUiFlowLoaded`.
- **Does:** True once the requested flow's resources have loaded; `ENTER` must wait for it.
- **Struct layout:** n/a
- **Evidence:** legendary_animal_map.c:365; fme_wildlife_photographer.c:4402 and :6857; 494 calls (38/61), the most-called of the group.
- **Repo:** yes, `UiflowblockIsLoaded` flow.lua:36.
- **Implement in library:** yes: wrapped.
- **RedM caveats:** 0/1.

### _UIFLOWBLOCK_ENTER (0x3B7519720C9DCB45)
- **Listed:** `Any _UIFLOWBLOCK_ENTER(Any p0, Any p1)`
- **Verified:** `BOOL (int flowBlock, Hash entryPoint)`. flowBlock (confirmed), entryPoint (confirmed; 0 = default, used 19 times; also `HANDHELD_CATALOG`, `DEFAULT_CATALOG`, `DEFAULT_MP_CATALOG`, `INFO_CARD_ENTRY_POINT`). Return (confirmed): success (`if (!..._ENTER(...)) return false`).
- **Name:** accurate. Wrapper: `EnterUiFlow`.
- **Does:** Enters the loaded flow block at the entry point. Callers then create the state machine.
- **Struct layout:** n/a
- **Evidence:** legendary_animal_map.c:401 `if (_UIFLOWBLOCK_ENTER(f_4, f_2)) {} else return false;`; shop_honor_mp.c: `if (!_UIFLOWBLOCK_ENTER(uParam0->f_1211, func_804(uParam0)))`; inspect.md:50 `_UIFLOWBLOCK_ENTER(block, 0)`; 235 calls (38/61).
- **Repo:** yes, `UiflowblockEnter` flow.lua:47.
- **Implement in library:** yes: wrapped (`Flow.Enter`).
- **RedM caveats:** 0/1; entering a flow whose state machine still runs on the same block corrupts the UI (fishing FI13, in-game-results.md:223).

### UI_STATE_MACHINE_EXISTS (0x5D15569C0FEBF757)
- **Listed:** `Any UI_STATE_MACHINE_EXISTS(Any p0)`
- **Verified:** `BOOL (Hash stateMachine)` (confirmed).
- **Name:** accurate. Wrapper: `DoesUiStateMachineExist`.
- **Does:** True if the state machine is created. Scripts check before create/destroy/exit.
- **Struct layout:** n/a
- **Evidence:** fme_wildlife_photographer.c:2963 `if (UI_STATE_MACHINE_EXISTS(*iParam0))` before destroy; :4410 `if (!UI_STATE_MACHINE_EXISTS(*uParam0)) CREATE`; :15488 `EXISTS(1546991729) && CAN_REQUEST_TRANSITION(1546991729)`; 326 calls (32/55).
- **Repo:** yes, `UiStateMachineExists` flow.lua:97.
- **Implement in library:** yes: wrapped.
- **RedM caveats:** 0/1.

### UI_STATE_MACHINE_CREATE (0x4C6F2C4B7A03A266)
- **Listed:** `Any UI_STATE_MACHINE_CREATE(Any p0, Any p1)`
- **Verified:** `BOOL (Hash stateMachine, int flowBlock)`. stateMachine (confirmed: hash such as `1546991729`, `-102170019`, `-1468895189`; or `joaat("SATCHEL")` style), flowBlock (confirmed: the handle). Return (confirmed): success (`if (CREATE(...)) {} else return false`).
- **Name:** accurate. Wrapper: `CreateUiStateMachine`.
- **Does:** Creates the named state machine on the entered flow block.
- **Struct layout:** n/a
- **Evidence:** legendary_animal_map.c:408; fme_wildlife_photographer.c:15476 `CREATE(1546991729, uParam0->f_3)`; hud.md:763; 167 calls (38/61).
- **Repo:** yes, `UiStateMachineCreate` flow.lua:84; args (machine, block) match.
- **Implement in library:** yes: wrapped.
- **RedM caveats:** 0/1.

### UI_STATE_MACHINE_CAN_REQUEST_TRANSITION (0xF7C180F57F85D0B8)
- **Listed:** `Any UI_STATE_MACHINE_CAN_REQUEST_TRANSITION(Any p0)`
- **Verified:** `BOOL (Hash stateMachine)` (confirmed).
- **Name:** accurate. Wrapper: `CanUiStateMachineTakeTransition`.
- **Does:** True when the machine is idle in a state and accepts a transition/exit request; false while moving.
- **Struct layout:** n/a
- **Evidence:** fme_wildlife_photographer.c:6863 `if (!CAN_REQUEST_TRANSITION(*uParam0)) { func_227(); return false; } REQUEST_TRANSITION(*uParam0, uParam0->f_2)`; :15488; 69 calls (3/37).
- **Repo:** yes, `UiStateMachineCanRequestTransition` flow.lua:105 (guard inside `Flow.RequestTransition` / `RequestExit`).
- **Implement in library:** yes: wrapped.
- **RedM caveats:** 0/1.

### UI_STATE_MACHINE_REQUEST_TRANSITION (0x7EA9C3547E80350E)
- **Listed:** `Any UI_STATE_MACHINE_REQUEST_TRANSITION(Any p0, Any p1)`
- **Verified:** `void (Hash stateMachine, Hash transition)`. stateMachine (confirmed), transition (confirmed: `joaat("TO_FOLDER")`, `EXIT`, `BACK`, a stored hash). Return value is never used by any script (so effectively void; DB `Any` is unverified).
- **Name:** accurate. Wrapper: `RequestUiStateMachineTransition`.
- **Does:** Fires a named transition on the machine. Most callers guard with CAN_REQUEST_TRANSITION; satchel and player_menu callers don't.
- **Struct layout:** n/a
- **Evidence:** satchel_ui_event_handler.c:1022 `REQUEST_TRANSITION(joaat("SATCHEL"), joaat("TO_FOLDER"))`, :1618 `(..., joaat("EXIT"))`; net_main_offline.c:16187 `(joaat("PLAYER_MENU"), joaat("BACK"))`; emotes.md:205 `(255164800, enter_flow)`; 76 calls (3/33).
- **Repo:** yes, `UiStateMachineRequestTransition` flow.lua:115 (after CAN_REQUEST); used by satchel, abilities, map, lobby.
- **Implement in library:** yes: wrapped.
- **RedM caveats:** returns nothing useful; do not branch on it.

### UI_STATE_MACHINE_REQUEST_EXIT (0x6B9FE4F0BA521A19)
- **Listed:** `void UI_STATE_MACHINE_REQUEST_EXIT(Any p0, Any p1)`
- **Verified:** `void (Hash stateMachine, int exitFlags/unknown)`. stateMachine (confirmed); p1 (unknown, always 0 in all 34 script uses, including `*uParam0, 0`).
- **Name:** accurate. Wrapper: `RequestUiStateMachineExit`.
- **Does:** Asks the machine to run its exit path; then scripts poll `_UI_STATE_MACHINE_IS_EXITED`, and destroy.
- **Struct layout:** n/a
- **Evidence:** fme_wildlife_photographer.c:15488-15491 `if (EXISTS(1546991729) && CAN_REQUEST_TRANSITION(1546991729)) { REQUEST_EXIT(1546991729, 0); ...state 4 }`; 30 uses on `1546991729` (HUD central info flow); 27 calls (0/26).
- **Repo:** yes, `UiStateMachineRequestExit(…, 0)` flow.lua:125 (`Flow.RequestExit`), used by native-hud screen.lua:42 and overlays.lua:100.
- **Implement in library:** yes: wrapped.
- **RedM caveats:** no return.

### _UI_STATE_MACHINE_IS_EXITED (0x11E73195E735B25B)
- **Listed:** `BOOL _UI_STATE_MACHINE_IS_EXITED(Hash p0)`
- **Verified:** `BOOL (Hash stateMachine)`. stateMachine (confirmed). Return: scripts treat FALSE as "done exiting" (`if (!_UI_STATE_MACHINE_IS_EXITED(1546991729)) { done = 1 }`), so the value reads inverted from its name (confirmed behavior; semantics true/false cause unknown).
- **Name:** misleading: by script behavior it is true while the machine has NOT finished exiting (DB comment "either EXITED or EXITING" conflicts). Proposed `IsUiStateMachineStillExiting` (or keep the name and document the inversion in the wrapper).
- **Does:** Poll after REQUEST_EXIT; the game proceeds when it returns false (or the machine no longer exists).
- **Struct layout:** n/a
- **Evidence:** fme_wildlife_photographer.c:15499-15501 `case 4: if (!_UI_STATE_MACHINE_IS_EXITED(1546991729)) { *bParam2 = 1;`; same in net_in_world_deathmatch.c:11146, fme_hot_property.c:14720; hud.md:766 notes the repo follows the game; 27 calls (0/26).
- **Repo:** yes, `UiStateMachineIsExited` native-hud screen.lua:49 and overlays.lua:103, waiting for false or machine gone, with a timeout. No wrapper in `Flow`.
- **Implement in library:** yes: add `Flow.IsExiting(machine)` / `Flow.WaitExit` so the inversion lives in one place.
- **RedM caveats:** 0/1 result via `Util.IsTrue`; always combine with `EXISTS` (the machine may already be gone).

### UI_STATE_MACHINE_DESTROY (0x4EB122210A90E2D8)
- **Listed:** `void UI_STATE_MACHINE_DESTROY(Any p0)`
- **Verified:** `void (Hash stateMachine)`. stateMachine (confirmed, by value).
- **Name:** accurate. Wrapper: `DestroyUiStateMachine`.
- **Does:** Destroys the machine. Always before `_UIFLOWBLOCK_RELEASE`.
- **Struct layout:** n/a
- **Evidence:** generic teardown `UI_STATE_MACHINE_DESTROY(-1468895189); _UIFLOWBLOCK_RELEASE(&(uParam0->f_1211)); uParam0->f_1214 = 0;` (92 sites); 206 calls (37/57).
- **Repo:** yes, `UiStateMachineDestroy` flow.lua:90 (`Flow.DestroyStateMachine`, `Flow.Release`).
- **Implement in library:** yes: wrapped.
- **RedM caveats:** no return.

### UI_STATE_MACHINE_DESTROY_AND_CLEAR (0x2738D68D2B4E09E7)
- **Listed:** `void UI_STATE_MACHINE_DESTROY_AND_CLEAR(Any* p0)`
- **Verified:** `void (Hash* stateMachine)`. stateMachine (confirmed pointer to a variable holding the machine hash; scripts pass `&(uParam0->f_3)` or a copy `&uVar0`).
- **Name:** accurate by inference (destroys and zeroes the variable; clearing unverified, since some callers pass a local copy).
- **Does:** Destroy equivalent that takes the hash by pointer. legendary_animal_map calls it without an EXISTS check; fme scripts wrap it in `EXISTS`.
- **Struct layout:** one 8-byte slot with the machine hash (read; probably set to 0 after, inferred).
- **Evidence:** legendary_animal_map.c:322 `UI_STATE_MACHINE_DESTROY_AND_CLEAR(&(uParam0->f_3));` then release `f_4`; fme_wildlife_photographer.c:2963-2966 `uVar0 = *iParam0; ...(&uVar0); _UIFLOWBLOCK_RELEASE(iParam0);`; 25 calls (0/23).
- **Repo:** no.
- **Implement in library:** no: `UI_STATE_MACHINE_DESTROY` with the hash does the same without a pointer buffer.
- **RedM caveats:** pointer arg: InvokeNative with `Citizen.PointerValueIntInitialized`. Not verified in game.

---

## Gaps & open questions

- `EVENTS_UI_GET_MESSAGE`: does it pop? Test: peek count vs. get on a channel.
- `_UI_STATE_MACHINE_IS_EXITED`: exact truth table (the scripts and repo wait for false); test with a machine before, during and after `REQUEST_EXIT`.
- `UI_STATE_MACHINE_REQUEST_EXIT` p1: always 0; unknown purpose.
- `_UIFLOWBLOCK_RELEASE` / `DESTROY_AND_CLEAR`: do they write back (zero) the pointed slot? Needs an in-game read after the call.
- Is the block handle the requested hash? Scripts pass the handle as state machine name (fme_wildlife_photographer.c:4412), strongly suggesting so; not tested.
- `_GET_UIAPP_CURRENT_ACTIVITY_BY_HASH` only seen with `ABILITIES`; value for other apps and when none unknown.
- `IS_UIAPP_ACTIVE` exact definition (focus vs input) is the repo's reading; the scripts only treat it as a gate.
- Which apps count for `IS_ANY_UIAPP_RUNNING` (HUD-launched apps? pause menu?) is unknown.
- `CAN_LAUNCH_UIAPP_BY_HASH` (no entry) vs `_WITH_ENTRY`: scripts pair plain CAN_LAUNCH with WITH_ENTRY launches; whether entry affects the answer is unknown.
- `UISCRIPTEVENTTYPE_*` values (the `eventType` hashes) are not mapped here; see `Enums.UiEventTypes` in the repo.
- Repo mismatch: native-shop uses string `IsUiappRunning`/`CloseUiapp` instead of the library's by-hash wrappers; `UiStateMachineIsExited` is called directly in native-hud, not through `Flow`.
