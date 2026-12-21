# native-camera

Status: **built** and tested in game: the in-game test set ran on 2026-11-29
([in-game-results.md](../notes/in-game-results.md)). What it showed is under
[In-game answers](#in-game-answers).

`native-camera` shows the game's camera display: the camera roll line and the four photo mode
lines the HUD shows while the player holds a camera. The core is UI only: one handle with a key
per datastore field, and `visible`, which turns the game's camera HUD context on. It takes no
photos and opens no camera. `example-camera` raises a camera as a show.

## The game's UI

The lines aren't in a flow block: they're part of the always-loaded HUD scene, `hud/hud`, in its
top stack (before the wanted panel):

- `SP_PlayerCamera_UI`, shown by HUD visibility slot `HUD_VISIBILITY_SLOT_PLAYER_CAMERA_MODE_UI`:
  `TXT_CameraRollCapacity` (style `HUD_PHOTO_MODE_TEXT`), `RawText` bound to
  `ScriptDatastoreRoot.playerCamera.cameraRollCapacityLabel`.
- Inside it, `SP_PhotoMode_UI`, shown by slot `HUD_VISIBILITY_SLOT_PHOTO_MODE`:
  `TXT_PhotoModeLabel0` to `3` (same style), `RawText` bound to `photoModeLabel0` to `3`.

Every field has a key (`roll`, `label1` to `label4`). According to femga's HUD context list
(rdr3_discoveries, `databindings/hudcontexts`), `HUD_CTX_PLAYER_CAMERA_MODE` and
`HUD_CTX_IN_PHOTO_MODE` both show `PHOTO_MODE` and `PLAYER_CAMERA_MODE_UI`, and hide or fade
most other slots (ammo, money, honor, wanted, feeds, radar, reticle).

## The game's scripts

- `camera_item` (story mode and Red Dead Online): makes `playerCamera` with
  `cameraRollCapacityLabel` and `photoModeLabel0`-`3` (`" "`), writes the roll as
  `"%i / %i"` (photos taken, room) or `"- / -"`, and the labels as `" "`; turns
  `HUD_CTX_PLAYER_CAMERA_MODE` on when the camera comes up and off when it goes; removes the
  container at the end. It also requests `MINIGAMES/MINIGAMES_PRELOADER_FLOW`, enters it at
  `DOMINOS_SET_1` and creates state machine `1459179713` (the "camera flow" of the unbuilt UI
  note). That flow block holds the minigames' table HUD, and nothing in it reads `playerCamera`,
  so the core doesn't load it. The lines show without it in game.
- `net_advanced_camera` (Red Dead Online's advanced camera): the same container; the roll from
  `_GET_CURRENT_NUMBER_OF_LOCAL_PHOTOS` / `_GET_MAX_NUMBER_OF_LOCAL_PHOTOS`, or `" "` when hidden;
  `photoModeLabel0` `CAM_PM_HUD_FILTSTYLE` ("Filter") `": "` and the filter's name
  (`CAM_PM_F_*`), `photoModeLabel1` `CAM_PM_HUD_FILTINTEN` ("Intensity") `": "` and the
  intensity in percent, or `" "` with no filter. It turns the context on each frame
  (`_ENABLE_HUD_CONTEXT_THIS_FRAME`).

## The API

- `NativeCamera.GetDisplay()`: the one handle. `display:Set(key, value)`, `display:Set({ ... })`,
  `display:Update({ ... })`, `display:Get(key)`, `Set<Key>`/`Get<Key>`, `NativeCamera.unset`.
- Keys: `visible` (the HUD context, default false), `roll` (`cameraRollCapacityLabel`), `label1`
  to `label4` (`photoModeLabel0` to `3`). Texts; an empty one is written as `" "`, as the game
  writes it.
- The container is made at start with every default, as `native-wanted` does, and removed when
  the core stops.
- `NativeCamera.AddEventHandler("start", handler)`. The display has no player actions.
- The last resource to set a key wins; a resource that stops gives its keys back. When the core
  restarts, each API of a resource without a hard dependency on it gives its keys again. A
  resource with a hard dependency (such as `example-camera`) stops with the core, and RedM
  doesn't start it again: it gives its keys again once it's started.
- `Config.hudContext` (`HUD_CTX_PLAYER_CAMERA_MODE`). `/native_camera` prints the state.

## The example

`example-camera` keeps its own roll (`Config.rollCapacity`, photos taken this session), writes
it as the game does, and writes the filter and intensity lines as the advanced camera does (the
intensity only with a filter). `/camera` raises and lowers it, `/camera snap`, `/camera filter`
and `/camera clear` change the lines.

## In-game answers

From the in-game set of 2026-11-29 (CA1-CA12):

- `HUD_CTX_PLAYER_CAMERA_MODE` alone shows the roll and the photo mode lines on RedM, without the
  game's camera and with no flow block. `HUD_CTX_IN_PHOTO_MODE` isn't needed.
- The roll sits at the top right of the screen, just under the RedM build watermark. The filter
  and intensity lines show under it.
- While the lines show, the radar goes. With a revolver drawn and aimed there's no reticle and no
  ammo counter. The lines stay.
- The lines hide while the pause menu or the map is open, and come back with the same roll after
  they close.
- The lines go as native-camera stops. Restarting it also stops `example-camera`, which has a hard
  dependency on it; once the example is started again, the display stays down (the example starts
  fresh) until `/camera`.
- Stopping `example-camera` takes the lines away and brings the radar back, with every key on
  default.
