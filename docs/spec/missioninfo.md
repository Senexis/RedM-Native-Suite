# native-missioninfo

Status: **built** and tested in game: the runs MI1-MI26, MI28-MI39 and MI40-MI47 were on
2026-11-29, round 4 (MI48, MI49) and round 5 (MI46) on 2026-11-30
([in-game-results.md](../notes/in-game-results.md)); what they showed is under
[In-game answers](#in-game-answers). Open points are under [Open questions](#open-questions).

`native-missioninfo` shows the game's mission info screen, the side menu Red Dead Online shows
while the players of a story mission wait for it to start. The core is UI only: one screen
handle with a key per datastore field the screen's scenes read, Open and Close, and an event per
prompt. It starts no mission and keeps no lobby. `example-missioninfo` shows a briefing and a
lobby countdown on it.

## The game's UI

The app is `mp_mission_info` (`LAUNCH_UIAPP_BY_HASH_WITH_ENTRY(MP_MISSION_INFO,
MP_MISSION_INFO_SCREEN)`). Its flow, `mp_mission_info_flow` (`Flows/mp_mission_info_ymt.xml`),
loads `mp_lobby_textures`, `menu_textures`, `pausemenu_textures` and the lobby templates, then
hosts three scenes, one inside the other:

1. `sidemenus/host_lobby` (`SIDEMENU_HOST`, at `LEFT_HAND_MAIN`): the frame. Its left menu host
   `LM_MENU_HOST` binds `Visible` to `lobby_data.lm_host_visibility`; its right panel
   `RM_MENU_HOST` binds `Visible` to `lobby_data.rm_host_visibility` and holds, top to bottom:
   - `SPCurrency` (`Visible` = `currency_visibility`): the `gold_price` and `cash_price` templates
     bound to `playerInfo.wallet.goldBalance` and `.cashBalance`, code data no script writes.
   - `AMMO_STACK` (`Visible` = `ammo_visibility`): `AMMO_IN_CLIP` and `AMMO_IN_RESERVE`, each
     `RawText` and `Style` bound to the ints `ammo_in_clip` and `ammo_in_reserve` through
     `AmmoDisplayValueConversion` (`UI_AMMO_INFINITE`, `UI_AMMO_NO_DISPLAY`, and
     `UI_AMMO_PERCENTAGE` for the reserve) and a style dictionary (0 is the red "attention" style).
   - `TIMER_WaitingForPlayers` (`game_start_timer` template): `Enabled` =
     `game_start_timer_enabled`, `Visible` = `game_start_timer_visible`, `TIME` `RawText` =
     `game_start_timer_time`, `LABEL` `Text` = `game_start_timer_text` (a text key).
   - `TIMER_TeamLock`: the same, with `teams_lock_timer_enabled`, `_visible` and `_time`; its
     label is fixed in the file (`TEAMS_LOCK_TIMER`).
   - `PLAYER_COUNT` (`list_item_team`): `team_name` and `team_member_count`, both `RawText`.
   - `NOMINATED_LOBBY_QUEUE` (`nom_lobby_queue`): `nominated_queue_visible` and
     `nominated_queue_text`. `mp_mission_info_flow` loads the template as `lobby/nom_lobby_queue`,
     but the file is `sidemenu/lobby/nom_lobby_queue` (`widgets.rpf\0x3BFEFB22.ymt`, which is
     `joaat("sidemenu/lobby/nom_lobby_queue")`), as `pm_flow_lobby_launcher` loads it. So the
     queue line can't show in this app (MI19).
2. `sidemenus/player_menu/sidemenu_pm_lobby` (`MENU_DIVIDER`): the header
   (`lobby_header_item`, `RawText` = `lobby_data.main_title`), a divider (which draws nothing in
   this app, see open question 3) and the footer
   (`lobby_footer_item`, `RawText` = `lobby_data.main_footer`).
3. `sidemenus/player_menu/mp/lobby/lobby_game_details` (`LOBBY_GAME_DETAILS`, screen
   `game_details`, with the side menu's enter and exit animations):
   - the sub header (`lobby_sub_header`, `RawText` = `lobby_data.sub_title`);
   - `details_photo` (432 x 242): `TextureDictionary` = `lobby_data.details_photo_dictionary`,
     `Texture` = `lobby_data.details_photo_image`;
   - `jobDescription` (432 wide, at most 420 high, shrunk to fit): `RawText` =
     `lobby_details_data.job_description`;
   - `playerCountRequirement`: `RawText` = `lobby_details_data.playercount_requirement`;
   - two hotkeys on the `MAIN_LOBBY_HOST` channel: `NET_UGC_LOBBY_UI_EVENT_VIEW_PROFILE`
     (`IB_GAMERCARD`, `HintVisible` = `lobby_player_data.show_gamercard_visible`) and
     `NET_UGC_LOBBY_UI_EVENT_READY_UP` (`StartEnabled` = `lobby_data.ready_up_enabled`,
     `HintVisible` = `ready_up_visible`, `RawHintText` = `ready_up_text`);
   - a Back hotkey (`IB_BACK`) on the grid that follows the flow link `back`, which the scene's
     link map doesn't have (it has only `exit`).

   The flow has no input context and no feedback context. The lobbies menu's launcher
   (`pm_flow_lobby_launcher`) wraps the same scenes in `input_context_switch` (`LOBBY_MENU`) and
   `feedback_context` (`SIMPLE_GAME_MENU`). Without them the app takes no input, so its hotkeys
   draw no hints and never fire: Ready Up, View Profile and Back all do nothing (MI4, MI12-MI15).
   No game script pushes `NET_UGC_LOBBY_UI_EVENT_READY_UP`.

## The game's scripts

`net_mission_intro_story_gvo` (Red Dead Online's story mission intro) runs it as a small state
machine (`func_76`): it makes `lobby_data` with `rm_host_visibility` false, `main_title`,
`sub_title`, `details_photo_image`, `details_photo_dictionary` and `dsFooter` (which no UI file
reads), and `lobby_details_data` with `job_description` and `playercount_requirement`; then
writes the mission's name, its type (`PM_SCR_MPPRG_COOP` "Story Missions" for a story mission,
else `UGC_MST_*` by subtype), `PLAYER_RANGE` ("~1~-~2~ Players") and, once the cloud answers, the
description. The picture is the texture `image` in a streamed `map_card_story_*` dictionary
(`clay2_rhodes`, `gunvout_1`, `outlaw_1`, ...), written only after `HAS_STREAMED_TXD_LOADED`. The
app shows and hides with the intro's **Show Info** / **Hide Info** prompt
(`INTERACT_TARGET_SHOW_INFO`, `INPUT_GAME_MENU_EXTRA_OPTION`), with the sound `show_info` from
`RDRO_COOP_Matchmaking_Sounds`; the script closes the app (`_CLOSE_UIAPP_BY_HASH`) and removes the
container when it's done. The right panel's fields come from `net_mc_vs_mission_intro`, the
versus lobby, which adds them with these defaults: `lm_host_visibility` true, `currency_visibility`
and `ammo_visibility` false, `ammo_in_clip` and `ammo_in_reserve` 0, `game_start_timer_visible`
true and `_enabled` false, `game_start_timer_text` `GAME_START_TIMER`, the lock timer the same,
`ready_up_enabled` and `ready_up_visible` true, `ready_up_text` "TEST", `team_name` and
`team_member_count` ("~1~/~2~"); and `lobby_player_data.show_gamercard_visible` false. While its
lobby shows it enables the HUD context `HUD_CTX_IN_LOBBY` (and `HUD_CTX_IN_STABLES`), and disables
them when it ends (`func_433`, `func_39`); the story intro sets no HUD context.

The story intro's own prompts (`func_195`): its options `FLOW_CAMP_O1` on
`INPUT_GAME_MENU_ACCEPT`, `FLOW_CAMP_O2` on `INPUT_GAME_MENU_OPTION` and `FLOW_CAMP_O3` on
`INPUT_GAME_MENU_CANCEL`, and **Show Info** (`INTERACT_TARGET_SHOW_INFO`) on
`INPUT_GAME_MENU_EXTRA_OPTION`, each registered through the shared prompt helper (`func_369`, which
sets attribute 18 on every prompt), given type 6 and put in the prompt group `selection_screen`
(`0xE4A3BF92`) once registered; `func_37` shows that group every frame with
`_UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME` and the mission's name (`BLIP_ID_TEXT_KEY_PAIRING`). The
helper is given mode 4 and `SHORT_TIMED_EVENT` for the options and mode 0 for Show Info (which
modes those are wasn't read; the core makes plain presses). No control context is
set. While the screen shows, the intro closes it only through Show Info or when it ends
(`func_100`, from state 6 of `func_76`); the checks it makes before it offers the prompts
(`func_85`) are the player injured, dead or dying, falling, the death camera, and posse and
matchmaking state, not aiming or mounting.

## Core API

```lua
local screen = NativeMissionInfo.GetScreen()
screen:Set({ title = "...", subtitle = "...", image = { dict, texture }, description = "...", players = "..." })
CreateThread(function() local ok, reason = NativeMissionInfo.Open({ interrupts = ... }) end)
NativeMissionInfo.AddEventHandler("readyUp", function(event) event.screen:SetReadyText("Not Ready") end)
NativeMissionInfo.Close()
```

Keys: `title`, `subtitle`, `image`, `description`, `players`, `footer`, `menuVisible`,
`readyVisible`, `readyEnabled`, `readyText`, `profileVisible`, `sideVisible`, `walletVisible`,
`ammoVisible`, `ammoClip`, `ammoReserve`, `startTimerVisible`, `startTimerEnabled`,
`startTimerText`, `startTimerTime`, `lockTimerVisible`, `lockTimerEnabled`, `lockTimerText`,
`lockTimerTime`, `teamName`, `teamCount`, `queueVisible`, `queueText`. Defaults follow the game's
scripts, except the prompts (hidden until set) and the side panel (hidden). `lockTimerText`
replaces `TEAMS_LOCK_TIMER` with `AddTextEntry`. Every U12 setter form; the last resource to set a
key wins; a resource that stops gives its keys back and closes the screen it opened; the API gives
the keys again when the core restarts. The keys are kept while the screen is closed; the three
containers exist only while it's open and are removed when it closes. Events go to the resource
that opened the screen: `opened`, `closed` (reason, interrupt), `readyUp`, `profile`, and the API's
`start`. Back closes the screen (`Config.closeOnBack`), as do the `"menu"` interrupts with
`mounted` and `aiming` on (`aiming` is native-lib's check for `IS_PED_SHOOTING`,
`IS_PLAYER_FREE_AIMING`, or locked on with a weapon; off in both presets). The pause menu stops
the app but leaves it active, and the game runs it again by itself about 0.6 s after the menu
closes; the app session stays open while the app is active, so the screen holds over it.

The screen takes no input, so the core draws **Ready Up** and the profile prompt itself, as the
story intro draws its options: script prompts on `Config.readyControl`
(`INPUT_GAME_MENU_ACCEPT`) and `Config.profileControl` (`INPUT_GAME_MENU_OPTION`), plain presses
in `selection_screen` with no attributes (with the intro's attribute 18 a disabled prompt hid
instead of graying, MI43), shown every frame under the `title` while one of them
shows. `readyVisible`, `readyEnabled` and `readyText` drive Ready Up; `profileVisible` the profile
prompt, whose text is `IB_GAMERCARD` (the screen's own profile hotkey). A press sends `readyUp` or
`profile` to the owner, the same events as the screen's hotkeys would. They are made when the
screen opens and deleted when it closes.

The lobby panel sits over the free-roam HUD's top right (gold, cash, clock) and nothing the core
can set hides that: a known limitation. The game's own lobby shows in its lobby scene, away from
the free-roam HUD; the HUD contexts it sets (`HUD_CTX_IN_LOBBY`) and every other one tried
(`HUD_CTX_IN_GUARMA_AND_BROKE`, the library's wallet hiding, `HUD_CTX_IN_MINIGAME`,
`HUD_CTX_FISHING`, `HUD_CTX_INSPECT_ITEM`, `HUD_CTX_IN_CATALOGUE_SHOP_MENU`,
`HUD_CTX_MP_OUTLAW_MISSIONS_MENU`, `HUD_CTX_PLAYER_CAMERA_MODE`) leave them showing in RedM
(MI44, MI49). The game's HUD component natives are these context natives under their earlier
names (`_HIDE_HUD_COMPONENT` is `_ENABLE_HUD_CONTEXT`). The core sets no HUD context.

`lobby_data` and `lobby_player_data` are the lobbies menu's roots too (`pm_flow_lobby`); the two
apps never show together.

## The example

`example-missioninfo`: `/missioninfo` toggles a story mission briefing (no side panel, no
prompts), `/missioninfo lobby` adds the panel, both prompts with a start timer from 60 s, a lock timer 5 s
before it, the posse's count, wallet and ammo, and answers **Ready Up** (Not Ready, 2/4, the
timer drops to 10 s); the profile prompt writes the player's name into the footer; the screen
closes when the timer runs out. It writes a key only when it changes. `/missioninfo set <key>`
holds a key over the briefing until the screen closes (`long` is a long built-in text), `clear`
gives one to the core's default until then, and `reset` gives one back to the briefing's value.
F8 prints why the screen closed. Texts are the example's own.

## In-game answers

From the in-game set of 2026-11-29 (MI1-MI26):

- The screen shows in free roam: the side menu at the left with every field. The radar shows
  through the bottom of the panel.
- It takes no controls. Walking, the camera and the weapon wheel all work, and the panel stays up
  behind the wheel. Back (Backspace) closes it at once through `Config.closeOnBack`, which reads
  the control itself; the app's own Back hotkey does nothing (see above).
- The `map_card_story_*` pictures swap live. A dictionary that doesn't exist blanks the picture,
  with the core's warning. A texture name the dictionary doesn't have leaves the old picture, with
  no warning: `pausemenu_textures` has `tick`, not `menu_icon_tick`.
- The texts are plain `RawText`. Color markup shows as text and the text stops at the next `~`, as
  in native-wanted (WN13). `game_start_timer_text` is the only label field; MI36 tries markup
  there.
- The right panel shows the wallet, the ammo, both timers and **Posse 1/4**. The ammo uses the
  HUD's styles: the clip large, the reserve small and raised, like dollars and cents. `ammoClip`
  -1 shows nothing and 0 a red 0; `ammoReserve` -1 and -2 hide the reserve.
- `startTimerEnabled` false grays the timer, `Visible` false hides it; the wallet, the ammo and
  the whole panel hide one by one. `lockTimerText` through `AddTextEntry` works: the label showed
  the example's **Posse Locks**, not **Teams Lock In**.
- No prompt shows, and no key sends a ready or profile event (no input context). The queue line
  doesn't show (the template path).
- The screen closes itself when the example's timer runs out (`script`), on Back (`back`), when
  native-missioninfo stops (the example stops too, a hard dependency) and when the example stops.
  Firing a gun closes it; the reason logged was `script`, which only a `Close` call gives, so
  round 2 prints the reason and the interrupt in F8.
- The pause menu stopped the app and the session took it as closed. The session now holds over
  the pause menu while the app stays active, and the game runs it again by itself.

From round 2 (MI28-MI39):

- A picture fills the box whatever its size: `pausemenu_textures/mission_image` (512 x 256) fills
  it, and `tick` (80 x 80) is stretched to the whole box. `details_photo` binds only a dictionary
  and a texture, so the widget draws any texture at its 432 x 242 and nothing the core writes
  changes that; documented.
- The long description shows whole at the same size, grows the box and pushes the player count
  down, inside the panel at 1936 x 1119.
- `title` and `menuVisible` change live; `reset` gives the briefing's value back.
- The pause menu: the screen comes back within 2 s with no closed line, and the timers keep
  counting under it (MI31, MI37).
- The example writes each timer once a second. `startTimerVisible`, `lockTimerText` (and its
  clearing to the game's **Teams Lock In**) work.
- `startTimerText` takes no markup either: `~COLOR_RED~Red~s~ Start` showed as text, cut at the
  left, no red. The label is plain text; documented.
- The lobby panel's lines sit over the HUD's top right (wanted box, money, clock): round 3 set
  `HUD_CTX_IN_LOBBY` while the panel showed, as the versus lobby does; it hid nothing (see below).
- Neither firing a gun nor mounting closed the screen. The `"menu"` preset has `mounted` off, and
  `combat` needs a ped near in combat with the player (the people shot at fled). There was no
  check for aiming or firing; native-lib now has `aiming`, and the core turns `mounted` and
  `aiming` on.

From round 3 (MI40-MI47):

- The prompts show at the bottom right: **View Profile [Space]**, **Ready Up [Enter]**, a divider
  and the mission's name, nothing else in the group. Enter sends `readyUp` (the example's Not
  Ready, Waiting for the posse, 2/4, the timer to 0:09, and back), Space sends `profile` (the
  player's name in the footer) and does nothing else. The game menu controls read in free roam
  with no control context.
- `readyEnabled` false made Ready Up disappear instead of graying, and its key did nothing; the
  prompts do not take attribute 18. `readyVisible` false hides it, View Profile stays.
- `HUD_CTX_IN_LOBBY` hides nothing in RedM: the gold, the cash and the clock stay under the
  panel's timers.
- Aiming closes the screen with `interrupt (aiming)`, mounting with `interrupt (mounted)`, and the
  screen won't open mounted (`mounted`). Firing from the hip wasn't judged (the gun was holstered).

From round 4 (MI48, MI49):

- Without attribute 18 a disabled Ready Up stays, grayed (text and key icon), and its key does
  nothing.
- With the wallet hidden through native-lib (`HUD_CTX_IN_GUARMA_AND_BROKE`) and six more HUD
  contexts on at once, the gold "0.00", the cash "$0.00" and the clock still showed under the panel
  (`HUD_CTX_MP_OUTLAW_MISSIONS_MENU` only added the capitale icon). The core's HUD context and
  wallet hiding, and the example's `/missioninfo hud` test command, are gone; the overlap is
  documented as a limitation.

From round 5 (MI46):

- A single shot from the hip (the Cattleman in hand, 6 to 5 in the clip) left the screen open. The
  open screen checks the player's state every 100 ms, and `IS_PED_SHOOTING` holds for the frame of
  the shot only, so the check missed it. native-lib now reads a shot every frame while a UI is
  open, as it reads the damage events: `IS_PED_SHOOTING`, or the ammo of the weapon in hand
  dropping. With that (488a9086) one hip shot closes the screen at once with
  `closed: interrupt (aiming)`.

## Open questions

1. The prompts: **answered** by Senexis: the core draws them as script prompts, as the story
   intro draws its options, and sends their presses as events. They work (MI40-MI42).
2. Keep the queue line's two keys, or drop them?
3. No line over the footer ("Rhodes, New Hanover"): **answered**, game behaviour, kept as is.
   `sidemenu_pm_lobby` places an unbound `HorizontalDivider`, but the `mp_mission_info` flow
   registers no `core/horizontal_divider` template (the lobby's flow does), so the game's own
   mission info draws none either. Nothing in the datastore reaches it.
