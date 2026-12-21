# native-location

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)).

`native-location` shows the game's location bar: the place name that slides in at the top
center of the screen with a line under it ("Valentine" over "8:05AM | 71°F"). The core is UI
only: one handle with a key per property the message carries. `example-location` runs Red Dead
Online's own rules for it.

## The game's UI

- `hud/hud` has `PAN_LocationBountyContainer` > `PAN_LocationFeed`, which instances the
  `LocationFeed` widget under the HUD visibility slot `HUD_VISIBILITY_SLOT_FEED_LOCATION` (6). The
  bounty hunter warning (`wanted_bounty_hunter_warning`, slot 47) shares the container.
- `hud/feeds/location_feed` is a `uiTimedFeedControllerSimpleBehavior` on
  `kFeedChannel_Location`, with the template `LocationTemplate` and the animations
  `location_enter` and `location_exit`.
- `hud/feeds/location_template` (408 x 130): a `HUD_BG` background, `IMG_Location` (240 x 60,
  texture dictionary `feed_location`, the texture from the message), the divider
  `hud_textures/WANTED_LOCATION_DIVIDER` and `TXT_LowerText` (`HUD_TEXT_SUB_HEADER`, rich text).
- The template has no data bindings and no other elements: everything it shows comes from the
  message. The texture dictionary, divider, background and style are fixed in the XML, so the
  message's picture and line, and how long it shows, are every property there is. Nothing in the
  UI files is unused by the scripts.

## The message

`_UI_FEED_POST_LOCATION_SHARD` (0xD05590C1AB38F068), as every script posts it (Red Dead Online's
`net_main_offline`, `short_update` and each town script, and story mode's `main`):

| Struct | Slots | Content |
| --- | --- | --- |
| data | 13 (the stack gap before the display struct) | slot 0: the duration, always 4000; slots 1-3: 0 |
| display | 3 | slot 1: the place name (a `char*` texture name in `feed_location`), slot 2: the line (a var string) |

The two flags are always `0, 1`. The place names are texture names, not text keys: `TOWN_VALENTINE`
has no text entry. A posted message can't change: writing a new line into its struct, or clearing and posting it again with any pair of flags, never updated the line in place (throwaway probe, 2026-10-30), so there is no live line. Clearing is `_UI_FEED_CLEAR_HELP_TEXT_FEED(id, false)`; the scripts treat a
message as gone at state 6 (`_UI_FEED_GET_MESSAGE_STATE`).

## Core API

```lua
local bar = NativeLocation.GetBar()
bar:Set({ location = "TOWN_VALENTINE", text = "8:05AM | 71°F", durationMs = 4000 })
bar:Show()        -- posts the message; a showing one goes first
bar:IsShowing()   -- true until state 6
bar:Hide()
```

Keys: `location` (string, default `""`), `text` (text, default `""`), `durationMs` (whole ms above
0, default 4000). Every U12 setter form; the last resource to set a key wins; a resource that
stops gives its keys back and takes the bar it showed off. A message can't change once posted, so
keys apply at the next `Show`. One event: `start`.

## The game's rules (example-location)

From `net_main_offline` (the reveal), `short_update` (districts) and the town scripts
(`valentine` and the rest), read 2026-10-30:

- **The name** (`func_5373`): a forced name (`Global_1893611.f_162`), then a landmark (51
  ellipses, `func_3567` with names from `func_6522`; 10 have no name), then the region (100 of
  140 regions have a name, `func_5373`'s first switch; regions 22, 25 and 68 only after story flag
  44), then the water zone (`_GET_WATER_MAP_ZONE_AT_COORDS`, with Kamassa and San Luis by
  district), first while fishing, then the district (`_GET_MAP_ZONE_AT_COORDS` type 10), then the
  state. Nothing: `DISTRICT_GRIZZLIES`, or nothing at all while fishing.
- **The region** (`func_1064`, `func_2773`): the region volumes come from the game's region files
  (ParsedData `REGIONS`, the volume files `0x889EACC5` " ", `0xCCD33A8F` " - Town" and
  `0x6C2C755E` " - Wanted"), built with `_CREATE_VOLUME_*_WITH_CUSTOM_NAME` and aggregates.
  `tools/gen_regions.lua` writes them into the example. A town or settlement (types 1 and 2) other
  than Sisika names the place only in its town volume.
- **The line** (`func_3566`): the water's kind (Lake, River, Swamp) while fishing at named water;
  else, unless the last bar warned, Wanted Dead or Alive (district or state flag 2), Restricted
  Area (region flag `0x1000000`) or the bounty in the state; else the time (game clock, 12 or 24
  hours) and the temperature at the player (`_GET_TEMPERATURE_AT_COORDS`, rounded, °C or °F).
- **When** (`func_370`, `func_41`, `short_update.func_61`): each frame, slot 6's state 1 (the
  HUD revealed) shows the bar when none shows, state 2 takes it off; after a warning the bar shows
  again once it is gone. A town script shows its town once on entering the town volume (not
  regions 22, 39 and 66). Entering another state while the bounty passes
  `GET_WANTED_LEVEL_THRESHOLD(1)` shows the state; entering a restricted district shows it.

## What the example does differently

| Game | Example |
| --- | --- |
| Region flags, wanted flags and bounties live in the game's law state | `SetBounty`, `SetDeadOrAlive`, `SetRestricted`: the server's law |
| Story flag 44 names Pronghorn, Shepherd's Rise and Beecher's Hope | `Config.showEpilogueNames`, off |
| Regions are tracked by the region scripts' sticky current region and a grid | The last region found while the player stays in it, else every region from the last |
| Volumes named after the regions (`_CREATE_VOLUME_*_WITH_CUSTOM_NAME`) | Unnamed volumes: a second volume with a game script's name is a suspect for the `RDR2+26EDBF7` crash (2026-10-30, after teleporting to Strawberry) |
| Each town's own script, while it runs | One check over the town volumes every `checkIntervalMs` |
| `func_5372`'s gates (cutscenes, menus, a HUD flag) | Not with the screen faded out, the pause menu open or the player dead |
| Story mode's camp line (Supplies, Camp Funds) | Not built: Red Dead Online has no camp line |
| The game's text keys (`TIME_AND_TEMP_*`, `LAW_UI_*`, `REGION_BOUNTY`, `WATER_TYPE_*`) | The example's own English texts that read the same (game text keys are only for the core) |

## In-game answers

1. `_GET_HUD_VISIBILITY_SLOT_STATE(6)` reads 1 while the HUD is revealed and 0 otherwise, never the
   game's 2, so the bar keeps showing again while the HUD stays revealed and isn't taken off when
   it hides; it slides out on its own.
2. `GET_WANTED_LEVEL_THRESHOLD(1)` returns 1, so any bounty makes the player wanted for the state
   crossing warning.
3. Open: whether slots 1-3 of the data struct do anything. The scripts always leave them 0.
