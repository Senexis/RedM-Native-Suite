# The death screen's timings

When Red Dead Online's death prompts show and how long the respawn takes, from the game's
`net_main_offline` script (build 1491, read with CodeX's script tools). The rest of the death
screen's research is in [spec/death.md](../spec/death.md#the-games-scripts). Function and global
names are the decompiler's.

## When the prompts show

There is no fixed delay: the prompts come the frame the death screen shows.

1. On a death `func_2867` sets flag 8 (`func_2866(8)`), fills the screen (`func_4802`) and runs
   `_CREATE_KILL_CAM` (`func_4803`, which also sets flag 4).
2. `func_1131`, every frame while flag 8 is set: when `_0x6DFD37E586D4F44F` turns true (the kill
   cam's photo) it writes `showScreen` true and sets flag 512. When `_0x80D7A3E39B120BC4` turns
   true, or 20 s after the screen started (`func_1167`: `func_2934(g1102813.f_3520.f_16, 20000)`),
   the death screen ends (`func_1121(4, 0)`).
3. The respawn state `func_212` runs alongside. At its top, every frame, it sets bit 131072 while
   the death screen runs (`func_1051`: flags 2 and 4) and clears it otherwise. In its state 3 it
   calls `func_1151`, which first calls `func_1173(!func_2900() && func_1040(131072))`:
   `func_2900` is flag 512, and `func_1173` sets `g1102813.f_26.f_3488` from it. So `f_3488` is
   set while the death screen runs and doesn't show yet.
4. `func_1151` then makes the prompts once (`func_2901`: `func_4818` makes Respawn through
   `func_6228`, and so on by the bits of `g1102813.f_26.f_10`) and updates them every frame
   (`func_2902`: `func_4832` for Respawn, `func_4836` Parley, `func_4838` Press Charges,
   `func_4839` Feud). Each update is `func_6236(text, control, mode, prompt, hide, ...)` with
   `hide = func_6224()`, which is `f_3487 || f_3488 || f_3489`. While `hide` is true it deletes the
   game prompt (`func_4808`); once it turns false it makes it again (`func_6228`). The active group
   (`func_4813`) is skipped by the same test.

So the prompts show the frame `showScreen` turns true, or when the death screen gives up after
20 s, and stay once the screen hides. On a real death the photo was ready after about 1.2 s
(round 2, DS31 and DS34). native-death: prompt key `screenWaitMs`, default 20000.

## The respawn timer

Respawn is a hold auto fill prompt: it fills by itself, or faster when held.

- `func_6228` makes it with mode 6 as `func_7043(text, control, 1, 0, 0, 6, g1901671.f_81.f_16,
  g1901671.f_81.f_17, 10, 2.0, SHORT_TIMED_EVENT, 0)`, and `func_5351` calls
  `_UI_PROMPT_SET_HOLD_AUTO_FILL_MODE(prompt, f_17, f_16)`: fill time first, hold time second.
  While `g1102813.f_26.f_3490` is set a mode's own pair (`f_3491`, `f_3492`) is used instead.
- `func_79` reads the pair from the `net_spec_cam` server settings, with these defaults, each
  forced back to the default outside 100-30000:

  | Field | Setting | Default |
  | --- | --- | --- |
  | `f_81.f_16` | `USE_CONTEXT_RESPAWN_IF_UCM_AUTO_FILL_THEN_HOLD_TIME` | 570 |
  | `f_81.f_17` | `USE_CONTEXT_RESPAWN_IF_UCM_AUTO_FILL_THEN_FILL_TIME` | 15000 |
  | `f_81.f_18` | `USE_CONTEXT_RESPAWN_IF_NOT_UCM_AUTO_FILL_THEN_HOLD_TIME` | 570 |
  | `f_81.f_19` | `USE_CONTEXT_RESPAWN_IF_NOT_UCM_AUTO_FILL_THEN_FILL_TIME` | 4000 |
  | `f_81.f_12` | `TIME_TO_WAIT_SPECTATOR_HOLD_ON_BODY` | 4000 |
  | `f_81.f_13` | `TIME_TO_WAIT_SPECTATOR_KILLCAM_HOLD_ON_BODY` | 8000 |

  `f_18` and `f_19` go to a Respawn made in another mode (`LONG_TIMED_EVENT`), not the death
  screen's. `f_12` is timer 12 (`func_2897`), which `func_212` starts on entering state 3 and
  which respawns the player by itself only in modes that do (`l3`, flags 29 and 30).
- The game's other filling prompts use the same `(570, 15000)` (`func_6228`'s other branch).
- Since the prompt is deleted while hidden and made again when it shows, the 15 s count from
  when the screen shows: touching nothing, the player respawns about 1.2 + 15 s after dying.
  Round 2 measured our Respawn at 14.95 s after it showed (DS30).

Whether Rockstar's server sets these settings to other values isn't in the scripts.
native-death: prompt keys `autoFillMs` (15000) and `holdMs` (570).

## A respawn that comes too soon

RedM's `spawnmanager` respawns a dead player about 2 s after they die while its auto spawn is
on, and `basic-gamemode` turns it on when the map starts (`onClientMapStart`), after
example-death has turned it off. example-death turns it off again on every death, and says
in F8 when the player is alive again without its Respawn prompt **(unverified)**.
