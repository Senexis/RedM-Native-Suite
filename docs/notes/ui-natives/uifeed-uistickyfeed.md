# UIFEED and UISTICKYFEED natives (27 + 8)

Research for the RedM Lua UI library (repo `/home/dev/RedM-Native-Suite`, read-only). Sources: the repo's
recorded in-game results and `docs/spec/feed.md`, the decompiled scripts (`Scripts/script_rel`, story, and
`Scripts/script_mp_rel`, online; `_aggregate.c` and `backup/` excluded), `UI/Widgets/hud/feeds/*`, nativedb
and natives.txt. Script call counts are matching source lines (a call inside a wrapper counts once, however many
callers the wrapper has). "story/online" = script_rel / script_mp_rel. Slot numbers are 0-based (`f_N`, byte
offset N*8); the repo's docs count 1-based, so repo slot K = `f_(K-1)`.

## Namespace overview

UIFEED is the game's HUD message feed. UISTICKYFEED is the same idea for modal alerts that stay until a
script clears them. Neither uses a databinding: every post native takes two pointers to arrays of 8-byte
slots (a **data** struct, a **display** struct) plus one or more boolean-ish trailing arguments, and returns an
int **feed message id** (0 = the game refused the post, nothing shows). The id is then used with the
state, clear and find natives. Each kind of message lives on a **feed channel** (an int, `eUIFeedChannel`);
each channel is hosted by one widget in `UI/Widgets/hud/feeds/*` (`kFeedChannel_Help`, `_Location`,
`_Objective`, `_Subtitle`, `_Ticker`, `_Toast`, `_TransactionFeed`, `_Transportation`, `_MissionName`,
`_ReticleMessage`, `_Shards`, `_ScoretimerMessage`, `_VoiceChat`; sticky: `kStickyFeedChannel_Toast`).
Channel numbers as the scripts use them (and the repo's `Enums.FeedChannels`): 1 help, 2 location, 3
objective, 4 subtitle, 5 ticker, 6 toast, 7 transaction, 8 transportation, 9 mission name, 10 reticle message,
11 shards, 12 score timer message, 13 voice chat. The scripts also loop over channel 0 (`net_ugc_intro_flow.c:332-338`
clears 0..13 except 1, 4, 11, 13), so 0 exists but is unnamed. Sticky channels the scripts query: 1 (status alert) and 2
(warning); the repo's enum also has 3 to 5.

**Message states** (from `_UI_FEED_GET_MESSAGE_STATE` and the sticky twin; the names come from the repo, the scripts
only compare numbers): 0 initializing, 1 queued, 2 waiting to show, 3 entering, 4 showing, 5 exiting, 6 complete.
Script idioms: `state == 4` is "is on screen" (581 uses), `state <= 4` "still shows or waits" (268),
`state == 6`/`!= 6` "gone/not gone" (an id of 0 is treated as state 6, `bathing.c:5349-5354`), and the
death/mission-fail alert fades the screen in once `sticky state >= 3` (`respawn_persistence.c:275`,
`respawn_dump_body.c:1012`).

**Shared struct shapes** (every post native but the sticky ones starts with data struct D; the decompiler shows
smaller structs than the game reads, so allocate the full sizes below; undersized structs crash, see caveats):

- **D (data, 13 slots).** `f_0` duration in ms (-2 = the feed's own, -1 until cleared on some, 450 on every
  transaction, 4000/5000/8000/10000 on others). `f_1`/`f_2` sound set and sound name, **char\*** string pointers
  (0 = none; the repo's objective tests confirm: a nonzero int there throws `exception at address`).
  `f_3` an int flags value; every wrapper writes it from a parameter. Toasts: 1 only on story Mission Complete
  toasts (repo calls it `immediate`, never confirmed); objective: bit 1 = faster fade, bit 2 = no sound
  (in-game OB19-OB36, `render.lua:36-38`, offset 24). `f_4` UI app hash, `f_5` app entry hash, `f_6` interaction
  text char\* (toast kinds only), `f_7`/`f_8` never written, `f_9` UI event channel hash, `f_10` databinding entry
  (int), `f_11` event hash, `f_12` event int. Written in `fme_archery.c:29928-29939`, `startup_tlg.c:35850-35856`.
- **Toast display T (8 slots).** `f_0` priority flag (1 on invite toasts), `f_1` title char\*, `f_2` text char\*,
  `f_3` 0, `f_4` icon dictionary hash, `f_5` icon texture hash, `f_6` icon color hash, `f_7` 1 (0 for ped headshots).
- **Dual-layer display DL (10 slots):** as T to `f_5`, then `f_6` background dictionary, `f_7` background
  texture, `f_8` background color hash, `f_9` 1 (`fme_archery.c:29960-29977`).
- **Transaction display TX (7 slots):** `f_1` text char\*, `f_2` icon dictionary as a **char\*** (not a hash),
  `f_3` icon texture hash, `f_4` negative flag, `f_5` color hash, `f_6` 0 (`laramie1.c:31832-31846`).
- **Line display (2 or 3 slots)** for help, objective, ticker, mission name, one-text shard: `f_1` = text char\*.
  Two-text shard `f_1`,`f_2`; three-text shard `f_1`..`f_3`; game update, voice chat: `f_1` text, `f_2` color hash;
  reticle message: `f_1` text, `f_2` 0/1 (simple/special template); location shard: `f_1` place, `f_2` line under it.
- **Sticky alert data A (19 slots):** `f_0`/`f_1` sound set/name char\*, `f_2` int (0, or 4 on the story's
  mission-fail alert), then four 4-slot buttons: text hash at `f_3`, `f_7`, `f_11`, `f_15` (accept, back, option,
  option-alt, as the UI event types `UI_STICKY_FEED_BUTTON_TYPE_ACCEPT/_BACK/_OPTION/_OPTION_ALT` name them),
  held flag at `f_6`, `f_10`, `f_14`, `f_18` (1 on every button of the mission-fail alert); the two slots between are
  always 0. Proof: `braithwaites2.c:24448-24470` (`sVar1.f_3 = "Retry Checkpoint"`, `.f_3.f_3 = 1`, `f_7 = Cancel
  Mission`, `f_11 = Restart Mission`, `f_15 = Skip Checkpoint`, each with held 1). The decompiler's `struct<16>`
  there is wrong; `f_18` is the last slot.
- **Sticky displays:** warning 4 slots (`f_0` 0, `f_1` 0 or 2, `f_2` title, `f_3` text; `shop_train_station.c:91746-91756`,
  `startup.c:3955-3958`); error 3 (`f_0` 0, `f_1` title, `f_2` text; `braithwaites2.c:35111-35119`); death 2 (`f_0` 0,
  `f_1` title; `braithwaites2.c:35123-35130`).

The decompiler prints `sVar0 = -2;` before the field writes in every wrapper. Whether that fills the whole
struct (so unwritten slots read -2) is **unknown**; the repo writes 0 to unwritten slots and that works in game.

**Channel to widget facts used below** come from the in-game rounds Feed 1-4 (`docs/notes/in-game-results.md`,
rows 235, 236, 261, 273): toasts at the top left, help notices at top left, shards top center, mission name
bottom right, reticle messages near the center, transactions at the right, warning full screen.

## Counts

| | story | online |
| --- | --- | --- |
| UIFEED natives called | 16 of 27 | 25 of 27 (not 0x18D6869FBFFEC0F8, 0x0FD07141AD048AAE) |
| UISTICKYFEED natives called | 8 of 8 | 7 of 8 (no death alert) |

---

### _UI_STICKY_FEED_CREATE_ERROR_MESSAGE (0x9F2CC2439A04E7BA)
- **Listed:** `int _UI_STICKY_FEED_CREATE_ERROR_MESSAGE(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int sticky message id (0 = refused); `Any* p0` = alert data struct A (19 slots) (confirmed); `Any* p1` = error display struct (3 slots) (confirmed); `BOOL p2` = trailing flag, always true/1 (inferred; effect unknown).
- **Name:** accurate. It posts the "status alert" kind (title + text, blocking).
- **Does:** shows a full-screen modal alert with a title, a text and up to four buttons; it stays until a script clears it. Return value is the id for state/clear/update. Buttons arrive as UI events on `STATUS_ALERT_FEED` (event `ITEM_SELECTED`, id in slot y, button type in slot z; `startup.c:6102,6153-6170`) and as the `INPUT_STICKY_FEED_*` controls.
- **Struct layout:** p0 = A (see overview). p1: `+0` int 0; `+8` title char\*; `+16` text char\*.
- **Evidence:** `laramie1.c:32634` `iVar3 = UISTICKYFEED::_UI_STICKY_FEED_CREATE_ERROR_MESSAGE(uParam0, &vVar0, bParam4)`; `braithwaites2.c:35111-35119` (display built from int, title, text); `startup.c:6102` (the online/story startup alert reads its events on STATUS_ALERT_FEED). Calls: 197 story (198 files) / 28 online.
- **Repo:** yes, `native-lib/client/feed.lua:734` by hash `0x9F2CC2439A04E7BA` in `Feed.PostAlert` with `style = "error"`. Display packed `{0, title, text}`, flag 1. Matches. In game: the error alert's OK passes (FD22).
- **Implement in library:** yes (done); the only way to raise a blocking alert.
- **RedM caveats:** InvokeNative with two buffer strings, `Citizen.ResultAsInteger()`; string slots need var-string pointers; button text slots are hashes of text keys (a literal shows blank).

### _UI_STICKY_FEED_CREATE_DEATH_FAIL_MESSAGE (0x815C4065AE6E6071)
- **Listed:** `int _UI_STICKY_FEED_CREATE_DEATH_FAIL_MESSAGE(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int sticky id; `p0` data struct A (confirmed); `p1` display struct of 2 slots (confirmed); `p2` trailing flag, always 1 (inferred).
- **Name:** accurate (the story's "DEAD" screen; in the mission-fail path `REPLAY_T_DEAD`).
- **Does:** the death-screen alert: a large title ("DEAD") with buttons and no body text.
- **Struct layout:** p0 = A. p1: `+0` int 0; `+8` title char\*.
- **Evidence:** `braithwaites2.c:24474` `func_749(&sVar1, "REPLAY_T_DEAD", 0, 1)` into `:35123-35130`; `laramie1.c:32645`. Calls: 196 story (197 files) / 0 online. Every call passes a sound (`DEATH_FAIL_RESPAWN_SOUNDS`/`TITLE_SCREEN_ENTER` or `HUD_PENALTY_SOUNDSET`/`HUD_FAIL`).
- **Repo:** yes, `feed.lua:739` by hash, `style = "death"`. Matches. In game: DEAD with no text, Back prints and it goes (FD23); audio recording shows one sound as it shows (Feed 4).
- **Implement in library:** yes (done); story-only in the scripts but works in RDO per the in-game test.
- **RedM caveats:** as the error alert.

### _UI_STICKY_FEED_CREATE_WARNING_MESSAGE (0x339E16B41780FC35)
- **Listed:** `int _UI_STICKY_FEED_CREATE_WARNING_MESSAGE(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int sticky id; `p0` data struct A (confirmed); `p1` display struct of 4 slots (confirmed); `p2` trailing flag, 1 (inferred).
- **Name:** accurate.
- **Does:** the full-screen "WARNING"/"ALERT" screen with title, body and buttons (jail leave prompt, profanity check, shop confirmation, etc). Buttons arrive on `WARNING_FEED` events (`net_main_offline.c:7510-7570`) and the same input controls.
- **Struct layout:** p0 = A. p1: `+0` int 0; `+8` int (0, or 2 on the jail warning, `startup.c:3956`); `+16` title char\* (e.g. `SG_HDNG` "ALERT"); `+24` text char\*.
- **Evidence:** `shop_train_station.c:91746-91756`; `startup.c:3958` (`CREATE_WARNING_MESSAGE(&sVar0, &sVar19, true)` with `sVar19.f_1 = 2`); `net_main_offline.c:7510`. Calls: 24 story (25 files) / 68 online (62 files).
- **Repo:** yes, `feed.lua:749` by hash, default alert style; display `{0, 0, title, text}`. Matches. In game: black full-screen alert, WARNING in capitals, buttons bottom right (FD20); accept/back/option/optionAlt all answer (FD21, FD52, FD53).
- **Implement in library:** yes (done).
- **RedM caveats:** as the error alert. Held buttons need a ~1.6 s hold (the game's, not in UI data).

### _UI_STICKY_FEED_UPDATE_MESSAGE (0xBC6F454E310124DA)
- **Listed:** `void _UI_STICKY_FEED_UPDATE_MESSAGE(int msgId, Any* p1, BOOL p2)`
- **Verified:** void; `int msgId` = sticky id (confirmed); `Any* p1` = error-shape display struct (3 slots) (confirmed); `BOOL p2` = flag, 1 (inferred).
- **Name:** accurate.
- **Does:** rewrites the title and text of a live alert. The one script caller builds the error-shaped display, matching the DB comment that it only updates error/death alerts. Warnings are not known to update.
- **Struct layout:** p1: `+0` int; `+8` title char\*; `+16` text char\*.
- **Evidence:** `fm_mission_controller.c:124277-124284` (`vVar0.x = iParam3; f_1 = title; f_2 = text` then the call); caller `:77980` passes `0, 1`. 0 story / 1 online (2 files, one wrapper).
- **Repo:** yes, `feed.lua:775` by hash in `Feed.UpdateAlert`. Matches. In game: countdown alert 5 to 1 works (FD48).
- **Implement in library:** yes (done); countdown alerts.
- **RedM caveats:** returns nothing; whether it works on a warning is untested (the repo docs say it doesn't).

### _UI_STICKY_FEED_CLEAR_MESSAGE (0x00A15B94CBA4F76F)
- **Listed:** `void _UI_STICKY_FEED_CLEAR_MESSAGE(int msgId)`
- **Verified:** void; `int msgId` = sticky id (confirmed).
- **Name:** accurate.
- **Does:** takes the alert off the screen. Scripts call it right after reading their answer (`short_update.c:9046` on `INPUT_STICKY_FEED_ACCEPT`), and zero their stored id afterwards.
- **Struct layout:** n/a.
- **Evidence:** `short_update.c:9044-9047`; `respawn_dump_body.c:1651`; `short_update.c:457`. Calls: 41 story (35 files) / 293 online (64 files).
- **Repo:** yes via the Lua global `UiStickyFeedClearMessage` (`feed.lua:646`). Matches.
- **Implement in library:** yes (done).
- **RedM caveats:** none known.

### _UI_STICKY_FEED_IS_CHANNEL_ACTIVE (0xC5C395C60B542A3C)
- **Listed:** `BOOL _UI_STICKY_FEED_IS_CHANNEL_ACTIVE(int stickyFeedChannel)`
- **Verified:** returns BOOL; `int stickyFeedChannel` (confirmed; the scripts only pass 1 and 2).
- **Name:** accurate.
- **Does:** true while the given sticky channel shows a message. Scripts use channel 1 as a "player is blocked by a status alert" test (animal-attack events, 38 uses) and channel 2 in the camp butcher table.
- **Struct layout:** n/a.
- **Evidence:** `nb_animal_attack.c:11128` `|| UISTICKYFEED::_UI_STICKY_FEED_IS_CHANNEL_ACTIVE(1)`; `shop_camp_butchertable.c:10924` (channel 2). 36 story (33 files) / 9 online (8 files).
- **Repo:** yes by hash, `feed.lua:793` (`Feed.IsStickyChannelActive`, enum `StickyFeedChannels`). Matches; enum values 3 to 5 are not seen in any script.
- **Implement in library:** yes (done).
- **RedM caveats:** `Citizen.ResultAsInteger()` then compare (the repo uses `Util.IsTrue`).

### _UI_STICKY_FEED_IS_ALERT_SCREEN_ACTIVE (0xF8806EC3FF840FDC)
- **Listed:** `BOOL _UI_STICKY_FEED_IS_ALERT_SCREEN_ACTIVE()`
- **Verified:** returns BOOL; no params (confirmed).
- **Name:** accurate.
- **Does:** true while any alert screen (warning/status/death) shows. Scripts fade the screen back in if an alert is up while it is faded out (`net_main_offline.c:7537-7542`, `startup.c:6132`), and skip other UI while true (`short_update.c:5345`).
- **Struct layout:** n/a.
- **Evidence:** `net_main_offline.c:7537`; `short_update.c:5345`; `net_ugc_global_loader.c:2142`. 1 story / 10 online.
- **Repo:** yes via global `UiStickyFeedIsAlertScreenActive` (`feed.lua:781`). Matches; in game "Any alert showing: true" (FD48).
- **Implement in library:** yes (done).
- **RedM caveats:** BOOL via `Util.IsTrue`.

### _UI_STICKY_FEED_GET_MESSAGE_STATE (0x07954320D77F6A3D)
- **Listed:** `int _UI_STICKY_FEED_GET_MESSAGE_STATE(int msgId)`
- **Verified:** returns int message state (same enum as `_UI_FEED_GET_MESSAGE_STATE`); `int msgId` (confirmed).
- **Name:** accurate.
- **Does:** returns the alert's state; scripts compare `>= 3` (has started to show) before fading in after a death/fail alert.
- **Struct layout:** n/a.
- **Evidence:** `respawn_persistence.c:275`; `respawn_dump_body.c:1012`; `fme_king_of_the_rails_offline.c:512` (`>= 3`). 2 story (2 files) / 29 online (22 files).
- **Repo:** yes by hash, `feed.lua:635` (`Feed.IsAlertShowing`: state `<= 4`). Matches the numbers.
- **Implement in library:** yes (done).
- **RedM caveats:** none (not a float, no struct).

### _UI_FEED_POST_HELP_TEXT (0x049D5C615BD38BAD)
- **Listed:** `int _UI_FEED_POST_HELP_TEXT(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int feed id (channel 1); `p0` data D (confirmed; the scripts' `f_0` duration 10000 etc., `f_1..f_3` 0); `p1` line display (confirmed); `p2` trailing flag, 1 (599 wrapper calls, plus 2 literal `true`) (inferred).
- **Name:** accurate.
- **Does:** posts a short tip/notice at the top left. Returned id can be found again by its text key and cleared.
- **Struct layout:** p0: D (f_0 duration ms; the wrapper writes only f_0..f_3). p1: `+0` unset; `+8` text char\* (a text-key string such as `"BATH_STAMINA_UP"`).
- **Evidence:** `bathing.c:3168-3180` (`func_70("BATH_STAMINA_UP", 10000, 0, 0, 0, 1)` at `:1365`); `coachrobberies_note.c:174`; `shop_honor_mp.c:12012`. 443 story (444 files) / 155 online.
- **Repo:** yes, `feed.lua:497` by hash in `Feed.PostHelp` (7-slot data, 3-slot display, flag 1) and a `State.notices` text-to-id map. Matches. In game: shows at the top left (FD46). Not shown while a shop is open (`game-ui.md` "Not over an open shop").
- **Implement in library:** yes (done).
- **RedM caveats:** the repo found smaller structs crash (the ticker, same layout); use `Citizen.ResultAsInteger()`; text must be a var string.

### _UI_FEED_POST_LOCATION_SHARD (0xD05590C1AB38F068)
- **Listed:** `int _UI_FEED_POST_LOCATION_SHARD(Any* duration, Any* data, BOOL p2, BOOL p3)`
- **Verified:** returns int feed id (channel 2); first arg is the data struct D (confirmed; the DB name `duration` is wrong, it is the whole data struct); second is the display struct (the DB name `data` is wrong) (confirmed); `p2` `p3` booleans: scripts pass (0, 1) in every wrapper (inferred; effect unknown).
- **Name:** accurate (the place-name card shows in the location feed), parameter names misleading.
- **Does:** shows the place-name picture/name on entering a town, plus a line under it.
- **Struct layout:** data: D (`f_0` duration, e.g. 4000). Display: `+0` unset; `+8` location char\*; `+16` line char\*.
- **Evidence:** `dairyfarm.c:3672` (wrapper `func_121`, `vVar13.f_1 = sParam0; f_2 = sParam1`, called `func_121(sVar1, sVar2, 4000, 0, 0, 0, 0, 1)` at the caller); `vanhorntradingpost.c:5764`. 107 story / 97 online (all via 204 wrapper statements).
- **Repo:** yes, `native-location/client/bar.lua:113` by hash `0xD05590C1AB38F068` with `(0, 1)`. Matches; cleared with `UiFeedClearHelpTextFeed(id, false)` (`bar.lua:89`).
- **Implement in library:** yes (done in native-location; could move into `NativeLib.Feed`).
- **RedM caveats:** data struct needs the full 13 slots (comment `bar.lua`); result as integer.

### _UI_FEED_POST_OBJECTIVE (0xCEDBF17EFCC0E4A4)
- **Listed:** `int _UI_FEED_POST_OBJECTIVE(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int feed id (channel 3); `p0` data D (confirmed); `p1` line display (confirmed); `p2` boolean, true in the repo, bParam from wrappers (inferred).
- **Name:** accurate.
- **Does:** posts the current objective line (the sidebar "go to the bath" text); the host also draws the step breadcrumb from databindings separately. Scripts post it after `UI_FEED_CLEAR_CHANNEL(3, ...)`.
- **Struct layout:** data: `f_0` duration (-1 until cleared; repo uses -1), `f_1`/`f_2` sounds (must be 0 or valid char\*; nonzero ints throw), `f_3` flags (1 fast fade, 2 no sound). Display: `+8` text char\*.
- **Evidence:** `laramie1.c:52466-52468` (wrapper with `func_1312(text, dur, 0, 0, 1, 1)`); `shop_honor_mp.c:93515`; repo `render.lua:62-80`. 407 story (408 files) / 54 online.
- **Repo:** yes, `native-objectives/client/render.lua:80` by hash `0xCEDBF17EFCC0E4A4`, `p2 = true`. Matches. In game OB1-OB36.
- **Implement in library:** yes (it is in a resource; a `Feed.PostObjective` would belong in the lib).
- **RedM caveats:** `data:Buffer()` blob; flags slot as Int32 at offset 24; `UiFeedGetMessageState` states up to 4 still show (OB results).

### _UI_FEED_POST_FEED_TICKER (0xB2920B9760F0F36B)
- **Listed:** `int _UI_FEED_POST_FEED_TICKER(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int feed id (channel 5); `p0` data D (confirmed); `p1` line display (confirmed); `p2` flag (inferred, 1).
- **Name:** accurate. The DB comment "text on right of the screen" is right: in game (2026-12-03) it shows at the middle right of the screen, for a fixed 3.1 s unless the duration is -1.
- **Does:** a one-line ticker ("Dutch equipped to X").
- **Struct layout:** data: D (`f_0` duration; `f_1..f_3` ints 0). Display `+8` text char\*.
- **Evidence:** `short_update.c:35631` wrapper `func_1101` (`sVar0.f_0 = iParam1` ...); `startup.c:15224`. 3 story / 45 online.
- **Repo:** yes, `feed.lua:510` by hash; **does not return the id** (native returns int, the Lua wrapper drops it). The in-game results note the ticker crashed every weapon-locker equip until it used 7-slot data and 3-slot display structs.
- **Implement in library:** yes (done); return the id.
- **RedM caveats:** undersized structs crash (confirmed in game, WL).

### _UI_FEED_POST_SAMPLE_TOAST (0x26E87218390E6729)
- **Listed:** `int _UI_FEED_POST_SAMPLE_TOAST(Any* p0, Any* p1, BOOL p2, BOOL p3)`
- **Verified:** returns int feed id (channel 6); `p0` data D (confirmed); `p1` toast display T (confirmed); `p2`,`p3` booleans, 1,1 in virtually all calls (one 0 as second) (inferred, effect unknown).
- **Name:** misleading. "SAMPLE" suggests a test native; it is the game's standard toast (1047 calls). Proposed: `UiFeedPostToast`.
- **Does:** the top-left toast: icon, title, text, optional prompt line that launches a UI app or sends a UI event.
- **Struct layout:** D (13 slots, see overview; `f_4`/`f_5` app and entry, `f_6` interaction text, `f_9..f_12` event channel/entry/hash/int). T (8 slots).
- **Evidence:** `fme_archery.c:29922-29946`; `laramie1.c:31986`; `startup.c:7677`. 823 story (429 files) / 224 online (88 files).
- **Repo:** yes, `feed.lua:322` by hash (`Feed.PostToast`). Matches. In game: shows top left, queues about 5-6 s each, app toast shows "Hold [F1] to open" (FD12-FD13, FD50).
- **Implement in library:** yes (done).
- **RedM caveats:** needs the full 13/8-slot buffers; the title/text/interaction are var strings; hashes as Int64.

### _0xAFF5BE9BA496CE40 (0xAFF5BE9BA496CE40)
- **Listed:** `int _0xAFF5BE9BA496CE40(Any* p0, Any* p1, BOOL p2, BOOL p3, Hash collectableCategory)`
- **Verified:** returns int feed id (channel 6); `p0` D; `p1` T; `p2`,`p3` true,true (inferred); `Hash collectableCategory` = a collectables category such as `WEEKLY_COLLECTABLES` (confirmed: scripts pass `joaat("WEEKLY_COLLECTABLES")` at `startup_tlg.c:26542`).
- **Name:** unnamed -> `UiFeedPostCollectorToast` (toast that opens the collector's bag on a category).
- **Does:** a toast with app `COLLECTORS` and entry `COLLECTORS_BAG_DETAILS`, prompt "Hold ~INPUT_FEED_INTERACT~ to view details"; the category hash says which collectable family it refers to.
- **Struct layout:** D with `f_0` 8000, `f_1` `"Mission_Complete_Sounds"`, `f_2` `"Mission_Complete_Enter"`, `f_3` 0, `f_4` `joaat("COLLECTORS")`, `f_5` entry hash, `f_6` text char\*. T: `f_0` 0, `f_1` title, `f_2` text, `f_3` 0, `f_4`,`f_5` icon dict/texture, `f_7` 1.
- **Evidence:** `startup_tlg.c:35842-35864`; callers `:26542`, `:33708`. 0 story / 3 online (4 files; the copies in `startup_tlg.c` and `startup_mp.c`).
- **Repo:** yes, `feed.lua:304` by hash, `collection` option. Matches.
- **Implement in library:** yes (done); online-only.
- **RedM caveats:** the category must be a hash, not a string.

### _UI_FEED_POST_SAMPLE_TOAST_WITH_APP_LINK (0x38838A646FB30AAE)
- **Listed:** `int _UI_FEED_POST_SAMPLE_TOAST_WITH_APP_LINK(Any* p0, Any* p1, BOOL p2, BOOL p3, BOOL p4)`
- **Verified:** returns int feed id (channel 6); `p0` D; `p1` T; `p2`,`p3` true; `p4` = bool, passed 0 (confirmed as a boolean, not a hash: `startup_tlg.c:28093` passes `0`) (confirmed).
- **Name:** misleading in part. Every toast can carry an app link; this variant is only used by the naturalist trade-in toasts (the "Animal Field Guide Updated" toasts). Proposed: `UiFeedPostCompendiumToast`.
- **Does:** a toast that links to a naturalist app tab; what `p4` changes is unknown.
- **Struct layout:** D with `f_4` app hash, `f_5` entry int, `f_6` text; T as the toast.
- **Evidence:** `startup_tlg.c:37501-37523` (`UI_FEED_POST_SAMPLE_TOAST_WITH_APP_LINK(&sVar0, &sVar13, true, true, bParam6)`); caller `:28093`. 0 story / 2 online (3 files).
- **Repo:** yes, `feed.lua:311` by hash, `appLink`; third flag default 0. Matches; the notes' claim of a naturalist-tab hash at the end is wrong (it is a bool).
- **Implement in library:** yes (done).
- **RedM caveats:** as a toast.

### _UI_FEED_POST_SAMPLE_NOTIFICATION (0xC927890AA64E9661)
- **Listed:** `int _UI_FEED_POST_SAMPLE_NOTIFICATION(Any* p0, Any* p1, int p2, int p3)`
- **Verified:** returns int feed id (channel 6); `p0` D; `p1` dual-layer display DL (10 slots) (confirmed); `p2`,`p3` are booleans in practice (1,1), not ints (inferred).
- **Name:** misleading; it is a dual-layer texture toast (an icon over a background). Proposed: `UiFeedPostDualLayerToast`.
- **Does:** the ability-card style toast: foreground icon over a card background.
- **Struct layout:** D (13). DL: `f_0` priority, `f_1` title, `f_2` text, `f_3` 0, `f_4` icon dict hash, `f_5` icon texture hash, `f_6` background dict hash, `f_7` background texture hash, `f_8` background color hash, `f_9` 1. The only script card: icon dictionary `370323314` with `ABILITY_CARDS_ICON_*` and background `ABILITY_CARDS_BACKGROUND` (per the repo's spec; hash unnamed).
- **Evidence:** `fme_archery.c:29960-29977`; `startup.c:13874`; `startup.c:12801` (story). 2 story (1 file) / 86 online (44 files).
- **Repo:** yes, `feed.lua:283` by hash, `background` option. Matches. In game: shows the combat fist on a gold card (FD15, FD49).
- **Implement in library:** yes (done).
- **RedM caveats:** the toast template only has an always-scrolling enter animation, so the repo writes the text twice (spec).

### _UI_FEED_POST_RANKUP_TOAST (0x3F9FDDBA79117C69)
- **Listed:** `int _UI_FEED_POST_RANKUP_TOAST(Any* p0, Any* p1, int p2, int p3)`
- **Verified:** returns int feed id (channel 6); `p0` D; `p1` toast display with `f_3` = badge text; `p2`,`p3` are booleans (value 1,1) (inferred; `startup.c:12414` `... , 0, 1, 1`).
- **Name:** accurate in spirit; the badge can be any text. Proposed: keep, or `UiFeedPostBadgeToast`.
- **Does:** a toast with a coloured badge holding the rank text ("Rank Up / Increased to 5").
- **Struct layout:** D (13). Display T with `f_3` = badge text char\* (instead of 0); `f_6` icon color is never set by scripts.
- **Evidence:** `startup.c:13960-13982`; callers `:12414`. 0 story / 43 online.
- **Repo:** yes, `feed.lua:347` by hash. Matches. In game: **5** on a blue badge (FD18); audio shows one sound only (Feed 4). The repo puts the icon color in `f_6`; unconfirmed in game.
- **Implement in library:** yes (done).
- **RedM caveats:** as a toast.

### _0x18D6869FBFFEC0F8 (0x18D6869FBFFEC0F8)
- **Listed:** `int _0x18D6869FBFFEC0F8(Any* p0, Any* p1, BOOL p2, BOOL p3)`
- **Verified:** returns int feed id (channel 6); `p0` D; `p1` T; `p2`,`p3` booleans (inferred).
- **Name:** unnamed -> `UiFeedPostTipToast` (only the story's shop-robbery tips use it).
- **Does:** a toast variant; what it shows differently from a plain toast is unknown (the repo's spec says it is used with `robbery_tip_wipe_on`).
- **Struct layout:** D (`f_0..f_2` from params, `f_3` flags, `f_4` app, `f_5` entry, `f_6` text); T as a toast with `f_7` 1.
- **Evidence:** `event_area_appleseed_stg1.c:27872-27888` (wrapper `func_877`); 17 story calls / 0 online.
- **Repo:** yes, `feed.lua:317` by hash, `tip`. Untested in game.
- **Implement in library:** yes (done), low priority; story-only.
- **RedM caveats:** as a toast.

### _UI_FEED_POST_SAMPLE_TOAST_RIGHT (0xB249EBCB30DD88E0)
- **Listed:** `int _UI_FEED_POST_SAMPLE_TOAST_RIGHT(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int feed id (channel 7); `p0` D; `p1` transaction display TX (7 slots) (confirmed); `p2` flag, 1 (0 in a few) (inferred).
- **Name:** misleading; it is the transaction feed ($12.50, "Lost 5 Arrows"), shown at the right. Proposed: `UiFeedPostTransaction`.
- **Does:** shows a transaction line: text, an icon (style chosen by the icon dictionary string), red when negative, in a colour.
- **Struct layout:** D: `f_0` 450 ms, `f_1`/`f_2` sound set/name (e.g. `Transaction_Feed_Sounds`/`Transaction_Positive`), `f_3` int 0. TX: `+8` text, `+16` dictionary char\*, `+24` texture hash, `+32` negative flag, `+40` color hash, `+48` 0 (quality stars; never set in scripts).
- **Evidence:** `laramie1.c:31828-31846`; `herb_moccasin_flower_orchid.c:4723`; `bathing.c:8235`. 561 story / 144 online.
- **Repo:** yes, `feed.lua:375` by hash, `Feed.PostTransaction`. Matches. In game: icons and "Lost 5 Arrows" in red (FD7-FD11).
- **Implement in library:** yes (done).
- **RedM caveats:** the dictionary is a string pointer, not a hash.

### _UI_FEED_POST_MISSION_NAME (0x2024F4F333095FB1)
- **Listed:** `int _UI_FEED_POST_MISSION_NAME(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int feed id (channel 9); `p0` D; `p1` line display; `p2` flag 1 (inferred).
- **Name:** accurate.
- **Does:** shows the mission title at the bottom right at mission start.
- **Struct layout:** D; display `+8` text char\*.
- **Evidence:** `laramie1.c:50622-50634`; `fm_mission_controller.c:167537`. 231 story (232 files) / 1 online.
- **Repo:** yes, `feed.lua:444` by hash. Matches ("The Iron Horse", 2-4 s, FD5).
- **Implement in library:** yes (done).
- **RedM caveats:** none beyond the struct sizes.

### _UI_FEED_POST_RETICLE_MESSAGE (0x893128CDB4B81FBB)
- **Listed:** `int _UI_FEED_POST_RETICLE_MESSAGE(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int feed id (channel 10); `p0` D; `p1` 3-slot display (confirmed); `p2` flag (1; 0 in races per the spec) (inferred).
- **Name:** accurate.
- **Does:** short text near the reticle ("Photogenic +10", "+5 s"). `f_2` 0 = simple template, 1 = special (races' points).
- **Struct layout:** display `+8` text, `+16` int template flag.
- **Evidence:** `fme_wildlife_photographer.c:22545-22558` (calls with 1000, 3000 ms at `:16864,16874`). 0 story / 7 online.
- **Repo:** yes, `feed.lua:460` by hash. In game: small text near the center (FD6).
- **Implement in library:** yes (done).
- **RedM caveats:** none.

### _UI_FEED_POST_ONE_TEXT_SHARD (0x860DDFE97CC94DF0)
- **Listed:** `int _UI_FEED_POST_ONE_TEXT_SHARD(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int feed id (channel 11); `p0` D; `p1` 2-slot display `{unset, text}` (confirmed); `p2` flag 1 (inferred).
- **Name:** accurate.
- **Does:** a top-center shard with one heading ("SUPPLY TRAIN").
- **Struct layout:** D; display `+8` heading char\*.
- **Evidence:** `fme_wreckage.c:20373-20385` (called `func_932(text, func_304(), sound, set, 0, 1)` at `:13490`). 0 story / 23 online.
- **Repo:** yes, `feed.lua:415` by hash. In game: shows at top center (FD1).
- **Implement in library:** yes (done).
- **RedM caveats:** none.

### _UI_FEED_POST_TWO_TEXT_SHARD (0xA6F4216AB10EB08E)
- **Listed:** `int _UI_FEED_POST_TWO_TEXT_SHARD(Any* p0, Any* p1, BOOL p2, BOOL p3)`
- **Verified:** returns int feed id (channel 11); `p0` D; `p1` 3-slot display `{unset, heading, line}`; `p2`,`p3` true,true (inferred).
- **Name:** accurate.
- **Does:** heading plus one line under it ("SUPPLY TRAIN" / "Event Over").
- **Struct layout:** display `+8` heading, `+16` line.
- **Evidence:** `fme_wildlife_photographer.c:16252-16265` (`func_836(..., 0, 1, 1)` at `:10631`); `fme_wreckage.c:18445`. 0 story / 25 online.
- **Repo:** yes, `feed.lua:410` by hash. In game: FD2.
- **Implement in library:** yes (done).
- **RedM caveats:** none.

### _UI_FEED_POST_THREE_TEXT_SHARD (0x02BCC0FE9EBA3529)
- **Listed:** `int _UI_FEED_POST_THREE_TEXT_SHARD(Any* p0, Any* p1, BOOL p2, BOOL p3, BOOL p4)`
- **Verified:** returns int feed id (channel 11); `p0` D (with `f_0` 7500 or 4500 ms in `net_fetch`); `p1` 4-slot display (heading, two lines); three booleans, all 1 (inferred).
- **Name:** accurate.
- **Does:** heading plus two lines (bounty announcements: "Your posse won").
- **Struct layout:** display `+8` heading, `+16` line 1, `+24` line 2.
- **Evidence:** `net_fetch.c:32474-32488`; callers `:12114` (7500 ms), `:96153` (4500 ms). 0 story / 27 online.
- **Repo:** yes, `feed.lua:404` by hash. In game: FD1's third frame, gone between 6 and 10 s.
- **Implement in library:** yes (done).
- **RedM caveats:** none.

### _UI_FEED_POST_GAME_UPDATE_SHARD (0x8D1249BD28791878)
- **Listed:** `int _UI_FEED_POST_GAME_UPDATE_SHARD(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int feed id (channel 12, score timer message); `p0` D; `p1` 3-slot display `{unset, text, color hash}` (confirmed); `p2` flag (inferred).
- **Name:** accurate.
- **Does:** a line under the score timer ("RIVAL TOOK THE LEAD"). Gives id 0 unless a score-timer HUD scene is loaded.
- **Struct layout:** display `+8` text char\*, `+16` color hash.
- **Evidence:** `fme_wildlife_photographer.c:16514-16527` (`func_847(text, color, -2, 0, 0, 0, 1)` at `:10958`); `fme_wreckage.c:18092`. 0 story / 23 online.
- **Repo:** yes, `feed.lua:433` by hash. In game: id 0 outside events (FD4); with native-hud's timer it shows, id 786491 (Feed 4).
- **Implement in library:** yes (done).
- **RedM caveats:** needs a native-hud HUD on screen (`mp_hud/central_info_scene`), else the post refuses.

### _UI_FEED_POST_VOICE_CHAT_FEED (0xC48152BC6B3E821C)
- **Listed:** `int _UI_FEED_POST_VOICE_CHAT_FEED(Any* p0, Any* p1, BOOL p2)`
- **Verified:** returns int feed id (channel 13); `p0` D (`f_0` -1 in the one call); `p1` 3-slot display `{unset, name, color}`; `p2` flag, 0 in the one call (`net_main_tlg_offline.c:90193` passes `..., -1, 0, 0, 0, 0`) (inferred).
- **Name:** accurate.
- **Does:** a speaker icon with the talker's name. Refused (id 0) while the voice chat setting is off (the channel's post condition is `audio.voice.voiceChatEnabled`).
- **Struct layout:** display `+8` name char\*, `+16` color hash.
- **Evidence:** `net_main_tlg_offline.c:130078-130091`; caller `:90193`. 0 story / 2 online (3 files).
- **Repo:** yes, `feed.lua:475` by hash. Untested with the setting on (FD45 needs it by hand).
- **Implement in library:** yes (done).
- **RedM caveats:** depends on the player setting.

### UI_FEED_CLEAR_CHANNEL (0xDD1232B332CBB9E7)
- **Listed:** `void UI_FEED_CLEAR_CHANNEL(int feedChannel, BOOL p1, BOOL p2)`
- **Verified:** void; `int feedChannel` (confirmed); `BOOL p1` true in all but one call (`feud1.c:37248` false) (inferred); `BOOL p2` false in ~85% of calls, true when a script moves on from an objective or a shard (e.g. `(3, true, true)` 438x, `(11, true, true)` 9x, `(7, true, true)` 2x) (inferred).
- **Name:** accurate.
- **Does:** removes the current and queued messages of a channel. Exact meaning of `p1`/`p2` is unknown; in game, `(true, false)` removed a toast with nothing queued after it (FD51).
- **Struct layout:** n/a.
- **Evidence:** `coachrobberies_note.c:109` (`UI_FEED_CLEAR_CHANNEL(1, bParam0, false)`, called `func_5(1)`); `net_ugc_intro_flow.c:332-338` (all channels 0..13 but 1, 4, 11, 13 with `(true, true)`); `braithwaites2.c:41786`. 3653 story (574 files) / 295 online (79 files).
- **Repo:** yes via global `UiFeedClearChannel` (`feed.lua:573`, `native-objectives/render.lua:62`, `native-catalog/book.lua:1178-1179`). Matches.
- **Implement in library:** yes (done).
- **RedM caveats:** pass 1/0 or booleans; both work.

### _UI_FEED_CLEAR_ALL_CHANNELS (0x6035E8FBCA32AC5E)
- **Listed:** `void _UI_FEED_CLEAR_ALL_CHANNELS()`
- **Verified:** void, no params.
- **Name:** accurate (the DB comment "Hides Toast Notifications" understates it).
- **Does:** clears every channel. Used in cutscene/intro cleanup (`rcm_beechers12.c:3667`, `mp_intro.c:12188`).
- **Struct layout:** n/a.
- **Evidence:** the two lines above. 19 story (9 files) / 5 online (4 files).
- **Repo:** yes by hash, `feed.lua:578`. Not individually tested.
- **Implement in library:** yes (done).
- **RedM caveats:** also clears our own objective and location messages.

### _UI_FEED_CLEAR_HELP_TEXT_FEED (0x2F901291EF177B02)
- **Listed:** `void _UI_FEED_CLEAR_HELP_TEXT_FEED(int feedMessage, BOOL p1)`
- **Verified:** void; `int feedMessage` = a feed id (confirmed); `BOOL p1` false in 928 calls, true in 59 (all from a databinding-driven clear in FME scripts, e.g. `fme_wildlife_photographer.c:18425`) (inferred).
- **Name:** partly misleading: the id is read from help-text posts and from find results, but the repo also uses it to clear a location shard (`bar.lua:89`) and toasts (`Feed.Remove`). Whether the native takes any channel's id is **unknown** from the scripts; proposed `UiFeedClearMessage` only after an in-game check.
- **Does:** removes one feed message by id.
- **Struct layout:** n/a.
- **Evidence:** `bathing.c:1703-1706` (find, then clear); `beat_duel_boaster.c:5790`; `fme_wildlife_photographer.c:18421-18425`. 573 story (357 files) / 417 online (180 files).
- **Repo:** yes via global `UiFeedClearHelpTextFeed` (`feed.lua:519`, `bar.lua:89`); used as `Feed.Remove` for every kind. In game: `Feed.Remove` on an objective took state 3 as done (OB).
- **Implement in library:** yes (done).
- **RedM caveats:** the repo guards with `state <= 4` first.

### _0x6D85126F6CCF02C9 (0x6D85126F6CCF02C9)
- **Listed:** `void _0x6D85126F6CCF02C9(int feedChannel, int p1, BOOL p2)`
- **Verified:** void; `feedChannel` (confirmed, 10 = reticle message); `p1` int 7 (inferred); `p2` true (inferred).
- **Name:** unnamed -> unknown; `UiFeedSetChannelValue` as a placeholder.
- **Does:** unknown. The three calls all pass `(10, 7, true)` and come at the end of cleanup, before/next to `UI_FEED_CLEAR_CHANNEL(10, true, false)` (`fm_deathmatch_controller.c:44220-44221`; also `net_main_offline.c:36836`, `net_main_tlg_offline.c:34936` in the startup path).
- **Struct layout:** n/a.
- **Evidence:** the three lines. 0 story / 3 online (4 files).
- **Repo:** yes, `feed.lua:595` by hash. Untested.
- **Implement in library:** no, one script pattern and unknown meaning; keep as a raw wrapper at most.
- **RedM caveats:** none known.

### _0x4E88A65968A55C78 (0x4E88A65968A55C78)
- **Listed:** `int _0x4E88A65968A55C78(Any* p0, BOOL p1)`
- **Verified:** returns int feed message id (0 if none); `p0` = a 2-slot struct `{unset, text-key char*}` (confirmed); `BOOL p1` = true in every call (inferred).
- **Name:** unnamed -> `UiFeedFindHelpText` (finds a posted notice by its text key; the channel searched is not proven).
- **Does:** gives the id of the message that shows or waits with that text; scripts then clear it (`bathing.c:1697-1707`) or test if it still shows (`:2485`). In game: a notice posted as a literal var string was not found (FD46: id 0), so it matches the text key (label), not the displayed string. `BATH_GOTO_BATH` is passed to it but never posted by `POST_HELP_TEXT` in the bathing script, so the channel could be objective or help (unproven).
- **Struct layout:** `+0` unset; `+8` text char\* (a key like `"BATH_GOTO_BATH"`).
- **Evidence:** `bathing.c:1697-1703`; `shop_travelling_salesman.c:20951-20957`; `fm_deathmatch_controller.c:49099` (`sVar0.f_1 = func_2194(); ... _0x4E88A65968A55C78(&sVar0, true)`). 129 story (84 files) / 8 online (5 files).
- **Repo:** yes, `feed.lua:613` by hash, `Feed.FindHelp` (answers from its own text-to-id map first). Matches.
- **Implement in library:** yes (done).
- **RedM caveats:** text must be the game text key; struct must be 2 slots.

### _0x0FD07141AD048AAE (0x0FD07141AD048AAE)
- **Listed:** `int _0x0FD07141AD048AAE(Any* p0, BOOL p1)`
- **Verified:** returns int feed message id; `p0` 2-slot struct `{unset, text-key}`; `p1` true (inferred).
- **Name:** unnamed -> `UiFeedFindMessage`. Its caller checks a speech line's text (`RE_AA_MTN_V2_THANK_F`, a "THANK" dialogue key copied at `beat_animal_attack.c:4379`) and removes a blip when that text is no longer showing, so it may search the subtitle channel (inferred, not proven).
- **Does:** as the help-text find, for another feed. Used once.
- **Struct layout:** `+8` text key char\*.
- **Evidence:** `beat_animal_attack.c:8552-8557`; `:3343` (`!func_262(&(sLocal_229.f_34), 1)` guarding `REMOVE_BLIP`). 1 story / 0 online.
- **Repo:** yes, `feed.lua:623` by hash. Untested.
- **Implement in library:** no, one story script; keep raw.
- **RedM caveats:** none.

### _UI_FEED_GET_MESSAGE_STATE (0x59FA676177DBE4C9)
- **Listed:** `int _UI_FEED_GET_MESSAGE_STATE(int feedMessage)`
- **Verified:** returns int state 0..6; `feedMessage` id (confirmed).
- **Name:** accurate.
- **Does:** state of a message; 0 id returns a bad/complete value, so scripts guard `id != 0`.
- **Struct layout:** n/a.
- **Evidence:** `laramie1.c:17719` (`iVar0 != 0 && ... == 4`); `bathing.c:5352`; `short_update.c:9666` (`> 5`). 1118 story (505 files) / 271 online (97 files).
- **Repo:** yes via global `UiFeedGetMessageState` (feed, objectives, location). Matches. In game: states up to 4 still show; 3 counts as done for timed objectives.
- **Implement in library:** yes (done).
- **RedM caveats:** none.

### UI_FEED_GET_CURRENT_MESSAGE (0xC17F69E1418CD11F)
- **Listed:** `int UI_FEED_GET_CURRENT_MESSAGE(int feedChannel)`
- **Verified:** returns int feed id of the message the channel shows (0 = none); `feedChannel` (confirmed).
- **Name:** accurate.
- **Does:** what the channel is showing now. Heavily used for "is an objective/help/mission name up" (channels 1, 9, 3, 6). `net_main_offline.c:2108` reads channel 6 before `input_feed_interact`.
- **Struct layout:** n/a.
- **Evidence:** `laramie1.c:17711` (`func_441(UI_FEED_GET_CURRENT_MESSAGE(3))`); `net_main_offline.c:2108`; `short_update.c:16058`. 2250 story (517 files) / 243 online.
- **Repo:** yes via global `UiFeedGetCurrentMessage` (`feed.lua:562`). In game: toast channel 6 printed 393266 (FD51); the channel name `TOASTS` gave 0 until fixed (FD47).
- **Implement in library:** yes (done).
- **RedM caveats:** none.

### _0xB7223B91CD6B7E07 (0xB7223B91CD6B7E07)
- **Listed:** `BOOL _0xB7223B91CD6B7E07(int feedChannel)`
- **Verified:** returns BOOL; `feedChannel` (confirmed, only 11 = shards passed).
- **Name:** unnamed -> unknown; the scripts use it as "may the next shard replace this one" (`net_fetch.c:60264`: hold back while the previous shard is in state 0/2/3/4/5, the channel gives false, and the 4500 ms timer has not elapsed). `UiFeedIsChannelReady` is a guess.
- **Does:** unknown boolean about a channel.
- **Struct layout:** n/a.
- **Evidence:** `net_fetch.c:60264,60268`; `:50853-50860` (the "still active" helper). 0 story / 2 online (both `net_fetch`).
- **Repo:** yes, `feed.lua:586` by hash (`Feed.IsChannelReady`, flagged unconfirmed).
- **Implement in library:** no, unclear semantics and one caller.
- **RedM caveats:** BOOL via `ResultAsInteger`.

---

## Gaps & open questions

1. **`STICKY_FEED_CLEARED` is read by scripts.** `docs/spec/feed.md` says no script reads it. Its hash is -445432096 (joaat of `STICKY_FEED_CLEARED` = 3849535200 = -445432096). It appears as a raw `case -445432096:` in `startup.c:4014`, `script_rel/startup.c:6165`, `startup_mp.c:2124,8996,9132`, `startup_tlg.c:2117,9032,9168`, `net_main_offline.c:7565`, `net_main_tlg_offline.c:7128`, `net_ugc_global_loader.c:2165` and `net_char_creator.c:17080`: event x = hash, y = the alert id, the script zeroes its stored id. This contradicts the repo note; the repo's `STICKY_FEED_CLEARED` handler is right.
2. **Data slot `f_3`** is a flags int written by every wrapper (objective: 1 fast fade, 2 no sound; toast: 1 on Mission Complete). What the other bits do, and whether it means `immediate` for toasts, is unconfirmed.
3. **The trailing booleans** (`p2`/`p3`/`p4`): all scripts pass 1 (location shard `0,1`; voice chat 0). No script varies them, so what 0 changes is unknown (rank-up and notification declare them as `int`, but pass 1).
4. **`UI_FEED_CLEAR_CHANNEL` `p1`/`p2`** semantics unknown. Channel 0 is cleared by a loop but has no widget name.
5. **`sVar0 = -2;`** in every wrapper (fill or not) and whether unwritten slots read -2.
6. **0x6D85126F6CCF02C9, 0xB7223B91CD6B7E07, 0x0FD07141AD048AAE:** meanings unknown; each has 1 to 3 callers.
7. **`_UI_FEED_CLEAR_HELP_TEXT_FEED`** is used for any feed id in the repo; the scripts only show help/find ids. No in-game log isolates toast or location-shard clearing.
8. **Which channel `_0x4E88A65968A55C78` searches** (the bathing text is never posted as help text in that script).
9. **Death alerts have 0 online scripts**, so their use in RDO depends only on the in-game pass (FD23).
10. **Sticky alert `f_2`** (4 on the mission-fail alert, 0 otherwise) and the two always-0 slots per button.
11. **Sticky channels 3, 4, 5** (`WARNING_SIDE_MENU`, `TOAST`, unnamed) are never queried by scripts; `StickyFeedChannels` names come from the community enum only. The one XML sticky widget is `kStickyFeedChannel_Toast`.
12. **`Feed.PostTicker` drops the returned id** while the native returns one.
