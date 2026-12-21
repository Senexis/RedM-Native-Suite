# native-wanted

Status: **built** and tested in game: rounds 1 and 2 ran on 2026-11-29
([in-game-results.md](../notes/in-game-results.md)). What they showed is under
[In-game answers](#in-game-answers). Round 3 in [testing/wanted.md](../testing/wanted.md)
retests the flash (now cleared a frame later) and checks that the warning keeps the texts it
first shows. Open points are under [Open questions](#open-questions).

`native-wanted` shows the game's wanted display: the law's messages at the top right of the
screen (WITNESS over Investigating, WANTED over the bounty, Law Searching, the cooldown drain)
and the bounty hunter warning. The core is UI only: one handle per message and one for the
warning, with a key per datastore field. It never touches the law (no wanted level, witnesses,
bounty or law response), as Senexis asked on 2026-10-30. `example-wanted` plays Red Dead
Online's steps on it as a show.

## The game's UI

- `hud/hud` instances the `Wanted` widget (`hud/wanted`, `PAN_Wanted`, right and top aligned) in
  the top right stack, before the ability card indicator, `money_ammo` and the camp cash. Its
  HUD visibility slot is `HUD_VISIBILITY_SLOT_WANTED`.
- `PAN_Wanted` instances `wanted_message_template` three times, bound by context to
  `ScriptDatastoreRoot.wanted.firstMessage`, `.secondMessage` and `.thirdMessage`. The three
  have no position of their own, so they take the same spot.
- `hud/wanted_message_template` (408 x 130, hidden at first) reads, all relative to its message:

  | Field | Type | Element | What it does |
  | --- | --- | --- | --- |
  | `showMessage` | bool | the panel | `wanted_message_enter` on true, `wanted_message_exit` on false |
  | `showWarningAnimation` | bool | `OBJ_Background` (`wantedBackground`) | `wanted_warning_flash` when it turns true: the background's color from `COLOR_BLACK` to `COLOR_WHITE` in 0.1 s (`WANTED_WARNING_FLASH_FADE_IN`) and back in 0.4 s (`_FADE_OUT`), with the sound `Wanted_Spotted` (`HUD_Wanted_Sounds`) |
  | `showShortWantedCooldown` | bool | `PAN_CooldownAnimContainer` | `wanted_cooldown_short_enter` / `_exit` |
  | `showLongWantedCooldown` | bool | `PAN_CooldownAnimContainer` | `wanted_cooldown_long_enter` / `_exit` |
  | `upperLocText` | label | `TXT_UpperText` (`HUD_WANTED_UPPERTEXT`) `Text` | the title, by text key |
  | `upperText` | raw | `TXT_UpperText` `RawText` | the title, any string (no script writes it) |
  | `upperTextStyle` | int | `TXT_UpperText` and `RECT_DrainingElement` (`hud_textures/HUD_WANTED_BG`) `Color` | 0 `COLOR_WHITE` (the default), 1 `COLOR_RED`, 2 `COLOR_REDDARK` |
  | `showKnownPulse` | bool | `TXT_UpperText` | `wanted_known_pulse`, looping while true |
  | `showUnknownPulse` | bool | `TXT_UpperText` | `wanted_unknown_pulse`, looping while true |
  | `lowerText0`-`3` | label | `TXT_LowerText0`-`3` (`HUD_WANTED_SUB_TEXT`) `Text` | the four lines, by text key |
  | `lowerRawText0`-`3` | raw | `TXT_LowerText0`-`3` `RawText` | the four lines, any string (the scripts write only `lowerRawText0`) |
  | `switchLowerTextToIndex` | int | `STACK_LowerText` | `wanted_lowertext_movement` scrolled to 0, 0.33, 0.66 or 1 for 0-3 |

  The divider (`hud_textures/WANTED_LOCATION_DIVIDER`) and the wipe mask (`wantedWipeOff`) are
  fixed. The title and the lines are plain texts (`UIText` with a style), with no rich text.
- `hud/wanted_bounty_hunter_warning` (408 x 130, center and bottom aligned, in
  `PAN_LocationBountyContainer` with the location bar, so at the top center) reads only
  `ScriptDatastoreRoot.wanted.showBountyHunterMessage` (its `Visible`, and
  `bounty_hunter_warning` when it turns true). Its texts are fixed in the file, with no field
  bound to them: `TXT_UpperText` `LAW_UI_HUNTED` (`HUD_HUNTED_UPPERTEXT`, `IsRichText`) and
  `TXT_LowerText` `LAW_UI_BOUNTY_HUNTERS` (`HUD_TEXT_SUB_HEADER`), with the skull
  `hud_textures/wanted_bounty_hunters` in red, on `feed_location/HUD_LOCATION_BG`.

- `hud/money_ammo` (`PLAYER_MONEY_AMMO`, in the same top right stack) has `PAN_BountyCash`
  between the cash and the ammo: `IMG_BountyCash` (`hud_textures/BOUNTY_INK`, 256 x 48, black)
  and `TXT_BountyCash` (`$title`, `HUD_BOUNTY_TEXT_ATTENTION`, `COLOR_HUD_TEXT_ATTENTION`, a drop
  shadow), both hidden at first. Both bind `Visible` to `ScriptDatastoreRoot.BountyCash.State`,
  and the text's `RawText` to `ScriptDatastoreRoot.BountyCash.Text`. In game (2026-12-01, D6)
  `State` 0 hides the line and 1 to 3 show it alike: red text top right under the cash. The core
  writes it as the `bounty` handle (`visible` as `State` 1 or 0, `text`), and adds the container
  at start with the line hidden. Whether a game script writes `BountyCash` is unchecked (needs
  the scripts).

Every field above has a key, except the label fields: each label has a raw sibling drawn into
the same text, and raw wins when both are set ([game-ui.md](../notes/game-ui.md#text)), so the
core writes the raw fields and never adds the label ones. The warning's two texts get keys that
replace the UI file's text keys with `AddTextEntry` (as native-satchel does for its title), and
write the game's texts back when they're cleared or their resource stops. In game the warning
keeps the texts it first shows in a session, so only texts set before that show, and neither a
change nor the game's texts written back show after it (see [In-game answers](#in-game-answers)).
In debug mode the core warns on a warning text written after the warning has shown since it
started.

## The game's scripts

Red Dead Online's `net_main_offline` (`func_686`, `func_2244`) makes the container with
`_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH("", "wanted")`, `showBountyHunterMessage` false, and
the three messages with `showMessage` false, `upperLocText` `LAW_UI_WANTED_M` or
`LAW_UI_WANTED_F` (by the player's gender; both read WANTED in English), `upperTextStyle` 0,
every line `""`, `switchLowerTextToIndex` 0 and every animation false. Story mode has no script
for it.

`short_update.func_110` runs the law's display as a state machine (its state in
`Global_1939089.f_75.f_59`):

| State | Message | What it writes |
| --- | --- | --- |
| 1, a witness | 1 | `upperLocText` `LAW_UI_WITNESS`, `showMessage`; sound `Witness` (`HUD_Wanted_Sounds`). With active witnesses: `lowerText1` the crime's text (the crime hash's own label, such as `CRIME_MURDER`), line 1; else `lowerText0` `LAW_UI_INVESTIGATING`, line 0 |
| 2, reported | 2 | `lowerText0` `LAW_UI_CRIME_REPORTED`, line 0, the others hidden; `showKnownPulse` for a known suspect, else `showUnknownPulse` |
| 3, investigating | 2 | `LAW_UI_INVESTIGATING`, then every 2 s line 1 with the suspect's name or `LAW_UI_UNKNOWN_SUSPECT` (pulses swapped to match), then `LAW_UI_MOVE_ALONG` or `LAW_UI_INVESTIGATING` again |
| 4, interrogating | 2 | `LAW_UI_INTERROGATING`, `showUnknownPulse` |
| 5, spotted | 3 | `showWarningAnimation` true then false, `lowerText0` the name (`POSTER_PL_GENERIC` "Outlaw"), line 0; sound `Wanted_Spotted`; after 4 s `lowerText1` the crime, line 1; after 4 more s state 6 |
| 6, wanted | 3 | `func_451`: the bounty in `lowerText0` (`LAW_UI_NO_BOUNTY`, `LAW_UI_DEAD_OR_ALIVE(_F)`) or `lowerRawText0` (`LAW_UI_BOUNTY_CASH`, "BOUNTY ~1$~"), so into line 0 while line 1 (the crime) shows; then line 0, which scrolls back up to the bounty, and another flash once the law has lost sight of the player |
| 7, searching | 3 | `showKnownPulse`, `lowerText1` `LAW_UI_LAW_SEARCHING`, line 1; a radius blip `BLIP_STYLE_WANTED_RADIUS` with `BLIP_MODIFIER_WANTED_PULSE_5` |
| 8, cooldown | all | `showShortWantedCooldown` (without a law response, 10 s) or `showLongWantedCooldown` (35 s) on every message |
| 9, 0 | all | every `showMessage` false |
| 10, bounty hunters | | `showBountyHunterMessage` true for 4 s |

`func_444` sets `upperTextStyle` on all three: 1 (red) once the law knows the player or
responds, 2 (dark red) otherwise. `func_449` mirrors every field to the companion app
(`COMPAPP`), which the core skips.

## Core API

```lua
local message = NativeWanted.GetMessage(1)   -- 1-3, the same spot
message:Set({ visible = true, title = "WITNESS", color = "darkRed", line1 = "Investigating" })
message:SetLine(2)                            -- scrolls
message:Flash()                               -- showWarningAnimation true, false
local warning = NativeWanted.GetWarning()
warning:Set({ visible = true, title = "HUNTED", text = "Bounty Hunters" })
local bounty = NativeWanted.GetBounty()
bounty:Set({ visible = true, text = "$12.50" })
```

Message keys: `visible`, `title` (default the game's WANTED by gender), `color` (`"white"`,
`"red"`, `"darkRed"`), `line1`-`line4`, `line` (1-4), `knownPulse`, `unknownPulse`,
`shortCooldown`, `longCooldown`. Warning keys: `visible`, `title`, `text`. Bounty line keys: `visible`, `text`. Every U12 setter form;
the last resource to set a key wins; a resource that stops gives its keys back; the API gives
the keys again when the core restarts; the core stopping hides everything and gives the warning
texts back, and leaves the container. One event: `start`.

## The example

`example-wanted` plays the states above as steps with the game's waits and sounds, texts of its
own (`locales/en.lua`) and `/wanted`. It leaves out what comes from the law itself: the radius
blip, interrogating and move along. Spotted runs states 5 and 6 as one step: a flash, WANTED
over Outlaw, after 4 s the crime, after 4 more s back up to the bounty. The game's script writes
the flash true and false in one frame, which the HUD never plays, and plays `Wanted_Spotted`
itself, once as state 5 starts; the core's flash does play, with that sound, so the example
plays no sound of its own for it and doesn't flash at the bounty (each flash sounds again).
Round 3 heard the sound start several times for one `/wanted spotted`: the flash's, the
example's, and the bounty's flash (WN32 retests). Its config's
`warningTitle` and `warningText` set the warning's texts as it starts. `/wanted bountyline
[dollars|off]` shows the bounty line with the amount (the config's `bountyDollars` by default)
or hides it.

`message:Flash()` writes `showWarningAnimation` true and, a frame later, false: the HUD reads the
field once a frame, so true and false in one frame never played (round 2).

## In-game answers

From the in-game sets of 2026-11-29 (round 1 WN1-WN19, WN3 not needed; round 2 WN20-WN27, WN21
not needed):

- The messages show at the top right of the screen, as the core writes them, with nothing more
  needed: the HUD already reads the container. The warning shows at the top center, where the
  location bar shows: HUNTED in red with the red skull before Bounty Hunters, for the 4 s the
  example holds it.
- A message slides in; WITNESS over Investigating scrolls to the crime 2 s later. Crossing from
  one message to the next (WITNESS to WANTED) is smooth, with no flicker.
- The unknown pulse pulses the title between white and dark red, the known pulse between white
  and bright red.
- The cooldown empties the title's red from left to right, leaving it gray. The short drain takes
  9-10 s, the long one 33-35 s, and each ends as the message hides (10 s and 36 s).
- The bounty never showed: the example wrote it into the first line while the second showed, and
  left it there. The game's script writes it into line 0 too, then scrolls back up to it; the
  example now does the same, and round 2 showed it: WANTED over Outlaw, the crime about 3 s
  later, the bounty (BOUNTY $12.50, No Bounty, Dead or Alive) about 7 s in, and the whole horse
  theft show down to Law Searching and the drain, gone at about 45 s.
- No background flash was seen in frames every 450 ms (round 1), nor every 100-500 ms around
  either flash (round 2); the sound couldn't be judged. The core wrote the field true and false
  in the same frame; it now writes false a frame later (round 3).
- Color markup doesn't work in a line: `~COLOR_RED~red~s~ and plain` showed `~COLOR_RED` as text,
  cut off at the next `~`. The title is the same kind of text. Through the label fields instead
  (`upperLocText` and `lowerText1` with an `AddTextEntry` key, the raw fields taken out), both the
  title and the line went blank (round 2 WN25). So the messages take no markup; the probe is gone.
- A long title and a long line are clipped on both sides (they're centered in the panel), not
  shrunk.
- The warning keeps the texts it first shows in a session. Round 1 set them after the warning
  had shown (WN10, WN18): the game's HUNTED and Bounty Hunters kept showing, though the trace
  showed them written. Round 2 set them by restarting example-wanted, with no warning shown
  before in that round: WATCH OUT and Pinkertons showed, and kept showing after a death and
  respawn. Set back to `false` and restarted, they stayed, though the core writes the game's
  texts back. As with the shop's texts ([game-ui.md](../notes/game-ui.md#text)), `AddTextEntry`
  doesn't repaint a text the UI already shows, and the warning is never built again.
- RedM's game code doesn't drive the container (WN20): with example-wanted stopped, a shot in
  Valentine's main street got the player shot dead by a stagecoach guard within 4 s, with no
  wanted message of the game's own (no WITNESS, WANTED or bounty, no red on the minimap). Story
  mode has no script for it, as above; nothing fights the core's writes.
- Stopping native-wanted takes the message down; example-wanted stops with it (a hard
  dependency, which RedM doesn't start again). Stopping example-wanted takes its keys back to
  their defaults. No F8 error in any of them.
- The panel hides under the pause menu and comes back after it. The game's idle camera (no input
  for a while) hides it too.

## Open questions

1. Does the flash play now that the core writes false a frame later (WN28-WN29)? Its sound did
   (round 3, the spotted sound several times); WN32 checks it now plays once.
2. Does the warning keep its first texts as round 3 expects (WN30-WN31), and does a rejoin give
   the game's back? If a rejoin doesn't, the warning's `title` and `text` keys should go.
3. `/wanted bountyline 25`: the red line `$25.00` under the cash at the top right;
   `/wanted bountyline off` hides it. Does a game script write `BountyCash` (needs the scripts)?
