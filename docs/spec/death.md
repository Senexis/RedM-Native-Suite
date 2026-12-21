# native-death

Status: **built and tested**; three in-game runs on 2026-11-29 (see
[In-game answers](#in-game-answers)) passed the screen's texts, picture, prompts, respawn and
cleanup, for samples and a real death. Still open in [testing/death.md](../testing/death.md):
real causes and a second player's kill, a restart of native-death under the example, the
pause menu, and the game's prompt and respawn timings (the prompts wait for the screen,
Respawn fills 15 s after it shows).

`native-death` shows Red Dead Online's death screen: the frozen, turned and inked frame of the
moment the player died, with **Killed by** over the killer's name and posse, the cause, and the
kill and death tally, and the death prompts under it (Respawn, Toggle Respawn, Parley, Press
Charges, Feud). The core is UI only: one handle for the screen with a key per datastore field,
and one handle per prompt with a key per thing its game prompt shows. A used prompt is an event
carrying the screen and the prompt. It never notices a death, shows the screen by itself or
respawns anyone. `example-death` plays Red Dead Online's rules on it.

## The game's UI

- Flow block `mp_death_screen_flow` (`Flows/mp_hud/mp_death_screen_flow`): entry point
  `mp_death_screen`, which loads the animation `hud/mp_death_screen_rotation` and the scene
  `mp_hud/mp_death_screen` in a `StateUIObjectStreamedSceneHost` (`HideSceneOnAttachment`).
  Its exit link is `exit`.
- The scene (`MV_MpDeathScreen`) reads, all `PATH_ABSOLUTE` under `ScriptDatastoreRoot.mpDeathScreen`:

  | Field | Type | Element | What it does |
  | --- | --- | --- | --- |
  | `showScreen` | bool | `RECT_Background`, `PAN_Container` `Visible`; `mpDeathScreenRotationAnimation` trigger | the screen, and its turn when it turns true |
  | `labelAction` | string | `TXT_Action` `RawText` | **Killed by** |
  | `labelOpponent` | string | `TXT_OpponentName` `RawText` | the killer |
  | `labelPosse` | string | `TXT_PosseName` `RawText` | the killer's posse |
  | `labelDeathCause` | string | `TXT_DeathCause` `RawText` | the cause |
  | `showOpponentLines` | bool | the two `DIVIDER_LINE`s around the killer | |
  | `showPosseLines` | bool | the two around the posse | |
  | `showDeathCauseLines` | bool | the two around the cause | |
  | `showKillDeathRatio` | bool | `STACK_KillDeathRatio` `Visible` (hidden at first) | the tally |
  | `labelPlayerKills`, `labelPlayerDeaths` | int | `TXT_PlayerKills`, `TXT_PlayerDeaths` `RawText` | the tally's two numbers |
  | `showHelpTextClone` | bool | `GRID_HelpTextClone` `Visible` (hidden at first) | a help text box (`persistent_assets/HELP_TEXT_BG`) |
  | `labelHelpTextClone` | string | `TXT_HelpText` `RawText`, rich text | its text |

  The picture behind is `IMG_FreezeFrame`, texture `DeathScreen/Backbuffer`: a frame the game
  captures, not a field. No script requests the `DeathScreen` dictionary; the kill cam's photo
  fills it (in-game: a real death showed the right tintype picture, a sample without a kill cam
  showed stripes, the texture's leftover memory).
- `GRD_Text`, which holds every text, starts at `Alpha=0`. Only the animation
  `mp_death_screen_rotation`, triggered by `showScreen` (`BindingSetup`), fades it in
  (`DEATH_SCREEN_TEXT_FADE_IN`, `TextAlphaSolver` 0 to 100) while it turns and scales the
  picture. A `showScreen` that doesn't trigger the animation shows the picture with no text.
- The scene has no prompts: the script adds them (below). The scripts also make `variationId` (int, 0), which the scene doesn't
  read; it has a key anyway (U11).
- The HUD slot `MP_DEATH_SCREEN` is hidden by several HUD contexts (femga's HUD context list).

## The game's scripts

Red Dead Online's `net_main_offline` (`func_1124`, `func_2865`) requests the flow block once a
session by a hash held in a global (`Global_1102813.f_3520.f_20`) that no decompiled script sets,
enters it at an entry hash from the same global, creates state machine `-2083910058` on it, and
then makes the container (`func_2865`: `_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH("",
"mpDeathScreen")` and one `_DATABINDING_ADD_DATA_*` per field, keeping each entry): `showScreen`
false, `labelAction` `DEATH_SCREEN_KILLED_BY`, the other
strings `""`, the numbers 0, `showKillDeathRatio` and `showHelpTextClone` false, the three line
toggles true and `variationId` 0. From then on it writes each entry in place
(`_DATABINDING_WRITE_DATA_BOOL` / `_STRING` / `_INT` on the kept handle: `func_1131`, `func_1120`,
`func_4800`) and never adds a field again. It never destroys the machine. (`-470163491`, listed with it in
the old note, is `CORONA/CORONA_TITLE_FLOW`'s machine.)

Since the hash isn't readable, native-death requests `mp_hud/mp_death_screen_flow` first (the
game requests its other foldered flows by path: `MP_BOUNTY_BOARD/BOUNTY_BOARD_FLOW`,
`CORONA/CORONA_TITLE_FLOW`, `CATALOG/CATALOG_PRELOADER_FLOW`), then `mp_death_screen_flow`, 5
seconds each, and enters `mp_death_screen`. **(unverified: which name loads, if either)**

On a death (`func_4802`), the script fills:

- `labelAction`: `DEATH_SCREEN_KILLED_BY` (`_HT` for a bounty target, `_F` for a woman), or `""`
  with all three line toggles false when there is no person to blame: an animal (a legendary one
  is named in the cause instead), the player themselves, or nobody.
- `labelOpponent`: a player's name with their crew tag in brackets; for a ped, its character name
  override, else `DEATH_SCREEN_KILLER_STRANGER` (**Stranger**).
- `labelPosse`: the killer's posse name (`NETWORK_GET_GANG_ID`).
- `labelPlayerKills`, `labelPlayerDeaths`: two per-player counts (`Global_1051202`), with
  `showKillDeathRatio` when either is above 0.
- `labelDeathCause`: by the weapon: guns and bows `DEATH_SCREEN_DEATH_CAUSE_SHOT` (`HEAD_SHOT`
  for a headshot, `BEAT_DOWN_WEAPON` when beaten with it) with `~1~` the label
  `DEATH_SCREEN_<_GET_WEAPON_NAME>`; big animals `MAULED`; kit and lanterns `CLUBBED`; small
  animals `BITTEN`; horses and deer `TRAMPLED`; fire `BURNED`; dynamite `BLEW_UP`; `FALL`
  (`FALL_LASSO` lassoed, `FALL_SUICIDE` alone, `FALL_PVP`); `POISON`; `TOXIC_MOONSHINE`; unarmed;
  run over (`TRAMPLED_DEATH`); a cut-off block names `HIT_CAR`, `BLED_OUT`, `DROWING`, `CRUSHED`,
  `STRUCK` and `STABBED`. A weapon the item database doesn't know gets the "to death" line; a
  missing weapon label, or anything else, `DEATH_SCREEN_DEATH_RANDOM_1` to `12` (`_F` for a
  woman). Out of bounds and "gave up" (`DEATH_SCREEN_DEATH_RESPAWN`) have lines of their own.
- `showHelpTextClone`: a copy of the help text, for 10 seconds.

The show: `_CREATE_KILL_CAM` on the killer (or the player); when `_0x6DFD37E586D4F44F` turns
true `showScreen` turns true and the ink effect `MP_DeathInk_Color00`-`10` (by the killer's
color) plays while `_IS_CAM_PHOTOFX_RUNNING`; when `_0x80D7A3E39B120BC4` turns true, or after 20
seconds (`func_1167`), `showScreen` turns false and the death screen ends (`func_1121(4, 0)`);
the prompts, which came with the screen, stay (see [the timings](#the-timings)). The game never ends the kill cam itself (`_CREATE_KILL_CAM` is
the only kill cam native it calls) and never stops the ink when the cam is done: its reset
(`func_1120`) stops and unloads all eleven ink effects (`ANIMPOSTFX_STOP`,
`_ANIMPOSTFX_SET_TO_UNLOAD`), turns the native below off and writes the fields back. While the screen shows
(flag 512) `func_1131` calls `GRAPHICS::_0xD9BC98B55BCFAA9B(true)` every frame (unless a global,
`g1107192`, is set), and `(false)` when it hides it or resets (`func_1120`). Its name and what it
does aren't known; it goes with the screen and its picture. The respawn state (`func_212`) sets
the control context `OnlineDeathCamera` in slot 4 every frame (`_SET_CONTROL_CONTEXT(4,
0x9B1E6811)`; `OnlineSpectatorCamera` while spectating).

The prompts (`func_4818` to `func_4839`, `func_6228`, `func_5351`) are registered in group
`2072763408`, made active every frame with `_UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME(group,
VAR_STRING(10, "PLAYER_STRING", ""), 1, 0, 0, 0)` (`func_4813`; `func_4828` passes a spectated
player's name in their color while spectating), unless one of three flags
(`g1102813.f_26.f_3487`-`3489`, `func_6224`) is set. The group has no sub text: nothing else is
set on it. Each prompt (`func_6228` through `func_7043` and `func_5351`): priority 1, transport
mode 0, attribute 18, its mode, then attribute 10 (13 too when asked), and the group
(`func_7044`, `_UI_PROMPT_SET_GROUP(prompt, group, 0)`):

| Prompt | Control | Text | Mode |
| --- | --- | --- | --- |
| Respawn | `INPUT_MULTIPLAYER_DEAD_RESPAWN` | `SPEC_CAM_SPWN_CLOSE`, `SPEC_CAM_SPWN_CAMP`, `SPEC_CAMP_SPWN_CAMPFLAG` | hold auto fill (`_UI_PROMPT_SET_HOLD_AUTO_FILL_MODE`), times from server tunables |
| Toggle Respawn | `INPUT_MULTIPLAYER_DEAD_SWITCH_RESPAWN` | `SPEC_CAM_TOGGLE` | press; cycles Respawn's text: close, camp, camp flag |
| Parley | `INPUT_MULTIPLAYER_DEAD_PARLEY` | `PARLEY_PROMPT` | standardized hold, `LONG_TIMED_EVENT` |
| Press Charges | `INPUT_MULTIPLAYER_DEAD_PRESS_CHARGES` | `PRESS_CHARGES_PROMPT` | standardized hold, `LONG_TIMED_EVENT` |
| Feud | `INPUT_MULTIPLAYER_DEAD_FEUD` | `GF_FEUD_POSSE_FEUD` (or `FEUD_PROMPT`) | standardized hold, `LONG_TIMED_EVENT` |

Parley hides while Respawn or Feud is held, Press Charges while any of the others is, Feud while
Respawn or Parley is. Other prompts on the same controls belong to spectating (Spectate, Join
New Match, Cancel, Exit SCTV, Switch Players, Hide HUD) and aren't part of the death screen.
The `INPUT_MULTIPLAYER_DEAD_*` controls are listed only under the `OnlineDeathCamera` mapping
context (`update_1.rpf\common\data\control\settings.meta`), so they work only while it is set.
The texts `SPEC_CAM_SPWN_CLOSE`, `SPEC_CAM_SPWN_CAMP`, `SPEC_CAM_TOGGLE` and
`SPEC_CAMP_SPWN_CAMPFLAG` are in the `PLYST` text block, which net_main_offline loads
(`func_5621`); `GF_FEUD_FEUD`, `GF_FEUD_POSSE_FEUD` and the parley hint
`PARLEY_GENERIC_CHALLENGED_DEATHSCREEN_MEMBER_HELP` are in `GFMP` (net_gangfeud_manager). The
`DEATH_SCREEN_*` texts, `PARLEY_PROMPT` and `PRESS_CHARGES_PROMPT` are global.

### The timings

From net_main_offline (build 1491); the full trail is in
[notes/death.md](../notes/death.md).

- **When the prompts show: with the screen.** The respawn state (`func_212` state 3,
  `func_1151`) makes the prompts on the first frames after the death (`func_2901`), but every
  frame `func_2902` hides them (`func_6236` with `func_6224()`, which deletes the game prompt)
  while flag `f_3488` is set, and `func_1151` sets it (`func_1173`) while the death screen is on
  its way and doesn't show yet: bit 131072, which `func_212` keeps while the death screen runs
  (flags 2 and 4, `func_1051`), and not flag 512, which `func_1131` sets the frame
  `_0x6DFD37E586D4F44F` turns true and `showScreen` is written true. So the prompts come the
  frame the screen shows (the kill cam's photo: about 1.2 s on a real death in round 2), or when
  the death screen gives up after 20 s (`func_1167`), and stay after it hides. There is no fixed
  delay. native-death does the same with the prompt key `screenWaitMs` (default 20000).
- **The respawn timer: 15 s from when Respawn shows.** Respawn is made in auto fill mode
  (`func_6228`, mode 6) with `func_7043(..., g1901671.f_81.f_16, .f_17, ...)`, passed on as
  `_UI_PROMPT_SET_HOLD_AUTO_FILL_MODE(prompt, f_17, f_16)`. `func_79` reads them from the
  `net_spec_cam` server settings, with defaults: `f_16` =
  `USE_CONTEXT_RESPAWN_IF_UCM_AUTO_FILL_THEN_HOLD_TIME` 570, `f_17` =
  `USE_CONTEXT_RESPAWN_IF_UCM_AUTO_FILL_THEN_FILL_TIME` 15000 (both forced back to the default
  outside 100-30000). A mode's own pair (`g1102813.f_26.f_3491`, `.f_3492` while `f_3490`) can
  replace them. The prompt is made afresh when it unhides, so the 15 s count from when it shows:
  the player respawns about 1.2 + 15 s after dying when they touch nothing, or 570 ms into a
  hold. The game's other filling prompts use the same `(570, 15000)` (`func_6228`).
  native-death's `holdMs` and `autoFillMs` default to them.
- Not for free roam: a non-auto-fill Respawn uses `..._IF_NOT_UCM_...` 570 and 4000 with
  `LONG_TIMED_EVENT`, and modes that respawn by themselves (`func_212`'s `l3`) wait
  `TIME_TO_WAIT_SPECTATOR_HOLD_ON_BODY` (4000) on the body.

## The API

```lua
local screen = NativeDeath.GetScreen()          -- the screen
local respawn = NativeDeath.GetPrompt("respawn") -- respawn, switchRespawn, parley, pressCharges, feud
screen:Set({ opponent = "Wade", cause = "Shot" })
respawn:Update({ autoFillMs = 10000, visible = true })
NativeDeath.AddEventHandler("respawn", function(event) ... event.screen, event.prompt end)
NativeDeath.GetState() -- "loading", "ready", "failed", "stopped"
```

Screen keys: `visible`, `action`, `opponent`, `posse`, `cause`, `kills`, `deaths`,
`ratioVisible`, `helpText`, `helpTextVisible`, `opponentLines`, `posseLines`, `causeLines`,
`variation`, `promptTitle`. Prompt keys: `visible`, `enabled`, `text`, `control`, `mode`
(`"press"`, `"hold"`, `"autoFill"`), `holdType`, `holdMs` (570), `autoFillMs` (15000),
`screenWaitMs` (20000). A prompt whose `visible` turns true while the screen's `visible` is
false waits, unregistered, until the screen's turns true or `screenWaitMs` is over (0 shows it
at once), and is then made in the order the prompts show in, so an auto fill counts from then,
as the game's. Every handle takes
U12's forms. native-death makes the container once the flow block is entered (keys set before
are kept and written then), adds each field once and writes it in place after, as the game does,
and removes the container when it stops. While `visible` is true it calls
`_0xD9BC98B55BCFAA9B(true)` every frame, and `(false)` once it turns false. While a prompt shows
it sets `OnlineDeathCamera` in control context slot 4 every frame. In RedM a group made active
with an empty title shows a divider under the prompts with nothing under it (round 2), so the
prompts join the group and the group is made active only while `promptTitle` has a text;
without one they show by themselves, and a title that comes or goes makes them again
(round 3: no divider, and they show and respond, alive and dead, in the same order).
It loads `PLYST` and `GFMP`
when it starts and gives the prompts that show their texts again once they load. The last
resource to set a key wins; a stopped resource's keys go back to their
defaults; the API gives its keys again when native-death restarts. A completed prompt sends its
event once, and a hold or auto fill prompt is made again so it can be used again.

## The example

`example-death` checks for the player's death every 250 ms, reads the killer
(`GET_PED_SOURCE_OF_DEATH`), the weapon (`GET_PED_CAUSE_OF_DEATH`) and a headshot
(`GET_PED_LAST_DAMAGE_BONE`, bone 21030), fills the screen by the rules above, runs the kill cam
and the ink, shows Respawn (auto fill), Toggle Respawn (nearby or the config's camp) and, for a
player's killer, Parley, Press Charges and Feud with the parley hint, and respawns with
`NETWORK_RESURRECT_LOCAL_PLAYER` behind a fade. The prompts' timings are native-death's
defaults (they wait for the screen; Respawn fills in 15 s from then or a 570 ms hold); the
example sets none of them. Respawning is the example's job (native-death never respawns, and
the example turns `spawnmanager`'s auto spawn off when it starts and again on every death, since
`basic-gamemode` turns it back on when the map starts and spawnmanager then respawns the player
about 2 s after dying): if the player is still dead `respawnFallbackMs` (30 s) after the screen
showed, it respawns them nearby itself. It prints when it respawns the player and how long after
the screen showed, and when something else brought the player back. A death while a sample
shows takes the sample down and shows afresh. It counts the tally itself (the player's deaths
to each player, and other players who died with the player as their source of death). Knives,
hatchets, drowning, bleeding and the lasso are mapped to the cut-off block's lines by guess.
`/death show` shows sample deaths without dying, on a kill cam of the player
(`sampleKillCam`) so the picture is a photo; a sample stays when the cam is done. The example
prints when the kill cam's photo was ready (or that it took none) and when the screen hid. The
ink stays until stopped, so the example stops every ink color, as the game's reset does,
whenever the screen hides, when it stops and when it starts.

## In-game answers

From the first run on 2026-11-29 (round 1's DS3 and DS9 only):

- `/death show` (alive, no kill cam) showed the screen with horizontal stripes for its picture:
  the `DeathScreen/Backbuffer` texture holds no frame until a kill cam's photo fills it. The
  sample now runs the kill cam on the player **(unverified: whether `_CREATE_KILL_CAM` takes a
  photo for a living player)**.
- `/death kill` showed the right tintype picture, so a flow block name loads, `showScreen` shows
  the scene and the kill cam's photo is the picture. But no text showed, no prompt showed, the
  player never respawned and health stayed 0.
  - No prompts: the `INPUT_MULTIPLAYER_DEAD_*` controls only work in the `OnlineDeathCamera`
    control context, which the game sets every frame and native-death didn't; and Respawn's and
    Toggle Respawn's texts are in `PLYST`, which wasn't loaded. Both fixed **(unverified)**.
  - No respawn: it followed from the missing Respawn prompt, with `spawnmanager`'s auto spawn
    off. The example now also respawns the player itself after `respawnFallbackMs`.
  - No texts: the likely cause is the text group's fade-in animation, which only a `showScreen`
    change triggers. native-death added every field again on each write (`Bind.Set`) where the
    game adds them once and writes them in place, made the container before the flow block was
    entered, and never called `_0xD9BC98B55BCFAA9B`; it now does as the game does
    **(unverified)**. Also possible: the kill cam was done at once and hid the screen, leaving
    the kill cam's own photo effect; the example now prints when the screen hid.

From round 2 on 2026-11-29 (DS27-DS34, DS5, DS6, DS8, DS22-DS24):

- `mp_hud/mp_death_screen_flow` loads (DS27). The texts fade in with the fields written in place,
  for samples and a real death (DS28, DS31). `_CREATE_KILL_CAM` on a living player took no photo
  in 3 s, and the sample screen showed the live world behind it, no stripes; a real death's photo
  was ready after about 1.2 s and showed the tintype picture (DS28, DS31, DS34).
- The prompts show and respond, alive and dead, with `OnlineDeathCamera` set (DS29, DS31), in
  the order Toggle Respawn, Parley, Press Charges, Respawn, Feud on screen; Respawn filled by
  itself in about 15 s, alive and dead, so `(autoFillMs, holdMs)` is the right order (DS30,
  DS33). Toggle Respawn cycles the text and the camp respawn works (DS32). The parley hint shows
  with the name in red (DS5); Feud hides the killer prompts (DS6); every sample cause line is
  right (DS8).
- Under the prompts a divider showed with nothing under it: the group's empty title. Now the
  prompts are grouped only with a `promptTitle`.
- `stop example-death` hid the screen at once, but the sample's ink stayed (top right) through
  `start example-death`, until a real death's respawn stopped it (DS24): nothing stopped it on
  the stop. The example now stops it on stop and start.
- DS23 expected the sample back after `restart native-death`, but example-death depends on
  native-death, so it stops with it and starts fresh: the screen goes and stays gone. Rewritten
  for round 3.

From round 3 on 2026-11-29 (DS35-DS37):

- No divider under the prompts without a `promptTitle`; the order is unchanged (Toggle Respawn,
  Parley, Press Charges, Respawn, Feud), and they respond as before: Parley on a sample, Toggle
  Respawn and a held Respawn when dead (DS35, DS36).
- `stop example-death` takes the screen, the prompts and the ink down at once; nothing is left
  after `start example-death`, nor after a real death and respawn (DS37).

From round 4 on 2026-11-30 (DS38, DS14, DS16, DS26):

- `restart native-death` over a sample takes the screen, the prompts and the ink down at once,
  with no error; example-death stops with it and stays stopped. Started again, the sample shows
  in full, though the first one's kill cam took no photo in 3000 ms (DS38).
- A real fall says **Fell**, with only Toggle Respawn and Respawn (DS14); a bear says **Mauled
  by a bear**, with no Killed by (DS16).
- Over the pause menu the screen stays under it, and its texts and prompts come back when it
  closes, but the help text box didn't (DS26): the game brings the scene back without the box
  until `showHelpTextClone` changes. native-death now writes it false while the pause menu
  shows and as it closes, then writes it again 250 ms later **(unverified)**.

## Unverified

1. Whether the prompts show the group's divider and title when `promptTitle` has a text (only
   the offline tests check it).
2. What `_0xD9BC98B55BCFAA9B` does, and whether RDO's server overrides the respawn settings'
   script defaults (570 and 15000).
3. How long `_0x80D7A3E39B120BC4` takes on a real death.
4. Whether the help text box comes back after the pause menu (DS26), and what the screen does
   when native-death stops and the example starts it again (DS25).
5. An NPC's kill and a second player's kill: the tally, the killer's prompts and the kill cam on
   another player.
6. That the prompts now come with the screen and Respawn fills 15 s after it (DS39, DS40), and
   what brought the player back "almost right away" before (DS41: spawnmanager is the guess).
