# native-bounties

Status: **built**; tested in-game on 2026-11-29 (BB1-BB25 and round 2, BB27-BB41) and
2026-11-30 (the camera, BB43-BB46, and the sounds, BB42); see [In-game answers](#in-game-answers).
What's left is a comparison with Red Dead Online by eye, under [Unverified](#unverified).

`native-bounties` shows the game's bounty board (`mp_bounty_board/bounty_board_flow`): the wanted
posters and legendary bounty posters Red Dead Online hangs on its boards beside the sheriff
offices. The core is UI only: one handle per poster with a key per datastore field, showing the
board (the flow block and its state machine), and the board's browse prompts as events that carry
the focused poster. It starts no bounty. `example-bounties` hangs Red Dead Online's kind of
bounties on a board at Valentine and applies each prompt as the game does.

## The game's UI

- The flow file (`Flows/0x71F0EF31`, `bounty_board_flow`, hash of
  `mp_bounty_board/bounty_board_flow`) has one entry point, `bounty_board`, to
  `bounty_board_scene`, and one exit, `exit` (by `back`). Its resource loader streams the scene
  `mp_bounty_board/bounty_board`, the templates `bounty_poster`, `legendary_poster` and
  `advert_poster`, and the texture dictionary `BOUNTY_TARGET_ELEMENTS` (the lines and stars).
- `mp_bounty_board/bounty_board` (`MV_BountyBoard`, `UIOBJECT_SCENE_GENERIC`) renders with
  `uiRenderTargetModelBehavior` to the render target `mpbountyposter_ct` on the model
  `mp005_p_mp_bountyposter01x`: the board is drawn on the props, not on the screen. Its canvas
  holds three 820 x 1228 grids: `GRD_Poster0` (left), `GRD_Poster1` (right, `left` 1228) and
  `GRD_Poster2` (rotated -90, at 204, 1024). Each instances `bounty_poster` (`PosterN`) and
  `legendary_poster` (`LegendaryPosterN`), bound to
  `ScriptDatastoreRoot.bounty_board_data.PosterN` and `.legendaryPosterN`; the third also
  `advert_poster` (`AdvertPoster2`) on `.advertPoster2`.
- `template_bounty_poster` reads, relative to its poster:

  | Field | Type | Element | What it does |
  | --- | --- | --- | --- |
  | `isVisible` | bool | the poster | `Visible` |
  | `type` | int | the poster and every element | `Style`: `POSTER_TEMPLATE_1`-`5` for 1-5 (default 1), and each element's position style and font (`$catalog4` or `$wantedPostersGeneric`) by type |
  | `header` | string | `TXT_Poster_Header` `RawText` | the top line |
  | `price` | string | `TXT_Poster_Reward` `RawText` | the reward line |
  | `txd`, `tex` | hash | `IMG_Poster_Mugshot` `TextureDictionary`, `Texture` | the picture |
  | `name` | string | `TXT_Poster_BountyName` `RawText` (rich text) | the name |
  | `body` | string | `TXT_Poster_BodyText` `RawText` (rich text) | the text |

  The six `BOUNTY_LINE` dividers are fixed.
- `template_legendary_poster` (hidden at first) reads `isVisible`, `txd` and `tex`
  (`IMG_Legenary_Poster`, filling the poster) and `setDifficulty`: `IMG_Star1` always shows, and
  `IMG_Star2`-`5` show when `setDifficulty` is at least 2-5.
- `template_advert_poster` is in no archive of the game: the flow's resource loader names it,
  but no file holds it (checked across every RPF), and the bounty poster texture dictionary
  (`mp005_p_mp_bountyposter`) holds only the paper, the back and the render target. So
  `AdvertPoster2` draws nothing, and the slot shows the poster's blank sheet (seen in-game,
  BB31). The game's scripts write only its `isVisible`.

Every field the templates read has a key. The scripts also write `isDiffVisible` and
`difficulty` on a wanted poster and `header` on a legendary poster, which no template reads (no
screen binds `difficulty` or `isDiffVisible`, and the legendary template binds only `isVisible`,
`txd`, `tex` and `setDifficulty`); they have keys too (U11), documented as not shown (seen
in-game: BB31, BB32). A legendary bounty's name has to be in its picture.

## The game's scripts

Red Dead Online's `net_gun_for_hire_offline` runs the board for the bounty hunter missions'
launcher (`func_143` and on):

- It requests the flow with `_UIFLOWBLOCK_REQUEST(joaat("MP_BOUNTY_BOARD/BOUNTY_BOARD_FLOW"))`,
  waits for `_UIFLOWBLOCK_IS_LOADED`, enters it at `bounty_board`, and creates the state machine
  `-1436556974` (`0xAA5FE152`, name unknown) unless it exists. On cleanup it destroys the state
  machine.
- It adds `bounty_board_data`, then for each slot `PosterN` (`isVisible`, `isDiffVisible`,
  `type`, `difficulty`, `price`, `body`, `header`, `name`, `tex`, `txd`) and `legendaryPosterN`
  (`isVisible`, `tex`, `txd`, `header`, `setDifficulty`), and `advertPoster2` (`isVisible`).
- A mission's poster gets `name`, `body` and `header` from its data, `price` from its difficulty
  (`REWARD $`, `REWARD $$` or `REWARD $$$`, as a literal string), `type` from its data (0 to 5),
  and `txd`/`tex` from its data once that streamed dictionary has loaded
  (`REQUEST_STREAMED_TXD`, `HAS_STREAMED_TXD_LOADED`); `isVisible` last.
- The third slot shows a mission poster, a legendary bounty (its `txd`/`tex` and
  `setDifficulty` 1-5, with the poster hidden), a second kind of poster, or the advert, turned by
  the player.
- `net_gun_for_hire_online` makes the board's prompts on the board's target group
  (`_UI_PROMPT_GET_GROUP_ID_FOR_TARGET_ENTITY`): `GFH_EXIT` (`INPUT_GAME_MENU_CANCEL`),
  `GFH_TAKE_POSTER` "Choose Bounty Poster" (`INPUT_GAME_MENU_ACCEPT`), `GFH_READ` "Read"
  (`INPUT_GAME_MENU_OPTION`), `GFH_MOVE_RIGHT` "Next" (`INPUT_GAME_MENU_RIGHT`), `GFH_MOVE_LEFT`
  "Previous" (`INPUT_GAME_MENU_LEFT`), `GFH_MOVE_UP` and `GFH_MOVE_DOWN` "Change Poster"
  (`INPUT_GAME_MENU_UP` and `DOWN`) and `GFH_LEGENDARY` "Legendary Bounties"
  (`INPUT_GAME_MENU_EXTRA_OPTION`). Next and Previous move the selected poster by one and play
  `NAV_RIGHT` / `NAV_LEFT` with `_PLAY_SOUND_FROM_ITEM` on soundset `0x1CD83E9A` (name unknown).
  The way to the board is `GFH_INTERACT_BOUNTY_BOARD` "Bounty Board" on `INPUT_CONTEXT_X` (R on PC).
  Each is registered by `func_337` / `func_522` (`func_242`): priority 3, transport mode 0,
  attribute 18, standard (press) mode, then joined to the target group. The script turns no
  control off while the player browses and leaves `INPUT_FRONTEND_PAUSE` alone, so Esc opens the
  pause menu at the board; Exit is Backspace. native-bounties registers its prompts the same way
  (ungrouped).
- While the player browses, the offline script (`func_161`) turns the entity mask on
  (`ENABLE_ENTITYMASK`), plays `MP_BountySelection` (`ANIMPOSTFX_PLAY`, again whenever it isn't
  running), and adds the selected poster's prop with
  `_ADD_ENTITY_TO_ENTITY_MASK_WITH_INTENSITY(prop, 2, 1.0)`, moving it to each new selection; it
  takes them off when the player leaves (`DISABLE_ENTITYMASK`, `ANIMPOSTFX_STOP`, and
  `_ANIMPOSTFX_SET_TO_UNLOAD` on cleanup). native-bounties makes the same calls. In-game the
  focused poster turns brighter and whiter and the minimap fades a little; no other screen
  effect shows (BB33).
- `net_gun_for_hire_online` frames the board with scripted cameras
  (`CREATE_CAMERA(default_scripted_camera)`, `SET_CAM_FOV` 70, made inactive): the board's view
  (`func_540`, placed by `func_710`), one close view per slot (`func_711` / `func_915`), and a
  second close view of the third slot set to the side (`func_542` / `func_712`, the legendary
  bounty's). Each is placed from a prop's coordinates and heading only (pitch and roll zeroed, so
  a tilted poster still gets a level view): along the prop's front (its +Y) by `front`, its side
  (+X) by `side` and up by `up`, with rotation `0, 0, heading + 180`, looking straight back at the
  prop. The board's view: front 0.612, up 0.226, from the board location's entity
  `f_18133[board][primary or secondary]`, which must face as the posters do (not identified;
  native-bounties uses the middle poster, slot 2). The slots' close views: front 0.349, up 0.235
  from `f_18150[board][slot]`, the slot's poster prop; the third slot's other one also side
  0.086. Opening (`func_445`, `func_447`) turns the player's control off
  (`SET_PLAYER_CONTROL(PLAYER_ID(), 0, 0, 0)`), activates the board's view and, when no script
  camera renders, `RENDER_SCRIPT_CAMS(1, 0, 3000, 1, 0, 0)`: a cut, not a blend. The only blends
  are the board's view to a slot's close view and back (`func_765`, `func_767`) and the board's
  view to the side view and back (`func_777`, `func_456`), each
  `SET_CAM_ACTIVE_WITH_INTERP(to, from, 750, 1, 1)`; there is none from one slot to another, so
  Next and Previous don't move the camera. Closing (`func_102`, `func_426`) deactivates every
  view and calls `RENDER_SCRIPT_CAMS(0, 0, 3000, 1, 0, 0)`, a cut back. The script has no
  `TASK_TURN_PED_TO_FACE_*` or `TASK_GO_STRAIGHT_TO_COORD`: the player isn't walked or turned to
  the board. Which prompt takes the close views wasn't traced (their callers weren't read);
  native-bounties takes them for Read, which shows the poster up close.
- Read launches `translation_overlay` at `generic` and writes the poster's text to
  `Translate.Generic`. Legendary Bounties opens the legendary bounty replay menu
  (`BountyHunterReplayMenu`), a player menu page that isn't part of this resource.
- The poster props are mission objects of type `BOUNTY_POSTER`, one per slot, made from the
  mission's data. `net_gun_for_hire_offline.func_1102` stands each with
  `CREATE_OBJECT_NO_OFFSET` at its data's position plus up to 2 cm of random height
  (`func_1464`), then sets its data's rotation plus up to 1.6 degrees of random tilt
  (`func_1463`).
- The data is `net_gun_for_hire_locations.ymt` (`parseddata_mp.rpf`). Each board location (such
  as `GFH_BOUNTY_BOARD_VALENTINE_SHERIFF`) lists three `BOUNTY_POSTER` props, one model each:
  `mp005_p_mp_bountyPoster01x`, `02x` and `03x`, side by side about 0.4 m apart, left to right.
  At Valentine they stand at -272.8902, 805.1876, 119.816 (01x), -272.4916, 805.2509, 119.8172
  (02x) and -272.1002, 805.3176, 119.8167 (03x), all with rotation 0, 0, 189.
- The board itself is the map piece `mp005_p_mp_bountyboard01x` (a fragment: wooden planks, a
  roof and a wall lamp, 1.67 m wide). Its `MP007_<TOWN>_BOUNTYBOARD` ymap (Valentine, Emerald
  Station, Van Horn; `MP005_*` copies for those and Blackwater, Riggs, Rhodes, Armadillo,
  Benedict and Tumbleweed) places it with its origin on the ground: at Valentine -272.52,
  805.295, 118.425, heading 9.717. Its planks span 1.04-2.43 m above the origin and face the
  model's -Y. It holds no poster prop.
- The three poster models are the same sheet of paper (0.32 x 0.48 m, origin at the bottom
  center, front facing the model's +Y, so a poster faces out from a board at the board's heading
  plus 180). They share the texture dictionary `mp005_p_mp_bountyposter` and its
  `script_rt_MPbountyposter_ct` texture, the render target the scene draws on, and each has its
  own mesh, so each shows its own part of the 2048 x 2048 drawing. So the scene's one
  `RenderToModel` (`01x`) feeds all three, and the board needs all three props to show its three
  slots: 01x shows slot 1, 02x slot 2 and 03x slot 3 (all confirmed in-game).

## The resource

- Handles: `poster1`-`poster3`, `legendary1`-`legendary3`, `advert`, as `NativeBounties.GetPoster`,
  `GetLegendaryPoster` and `GetAdvert`. Poster keys: `visible`, `style` (1-5), `header`,
  `reward` (`price`), `name`, `body`, `image` (`{ dict, texture }`: `txd` and `tex`, written once
  the dictionary loaded), `difficulty`, `difficultyVisible`. Legendary keys: `visible`, `header`,
  `image`, `stars` (`setDifficulty`, 0-5). Advert: `visible`. All forms of U12; last to set wins;
  a stopping resource's keys go back to their defaults; the API sends them again after a restart.
- `Show`/`Hide`: the flow block and state machine, held while any resource shows the board.
- `Open(options)`: the eight prompts (standalone, press mode, the game's texts with our own when
  the game has none), the focus over slots that show something (a slot shows its poster, else
  its legendary, else the advert), the entity mask light and `MP_BountySelection` when `entities`
  name the props, the sounds. The advert draws a blank sheet (the game has no template for it);
  a legendary poster shows no text, so its picture carries the name. Events `focus`, `pick`, `read`, `change` (`direction`),
  `legendary`, `close` (`reason`), each with `slot` and `poster`. One browse at a time; only its
  owner changes or closes it. `Close(reason)` takes a word of the owner's own for the close
  event's reason (the example uses `pick`, `read` and `distance`); without one it is `script`.
- The camera (`Config.camera`; the `camera` option: `false`, or the prop the board's view frames
  from, by default the middle slot's prop): with props named, `Open` cuts to the game's board
  view and turns the player's control off; Next and Previous don't move it (from a close view
  they blend back to the board's view); Read blends in 750 ms to the focused slot's close view
  (the side view for a legendary poster) before the `read` event; closing cuts back and gives
  the control back. `Close(reason, { keepCamera = true })` keeps the camera where it is: the
  owner's next `Open` blends back to the board's view, its next `Close` cuts back, and it goes
  when the owner stops. The example keeps it for Read. Until round 3 the browse had no camera:
  the gameplay camera stayed over the player's shoulder (the BB31, BB35 and BB41 screenshots).
- `example-bounties` finds each slot's poster prop within `posterSearchM` of its place in the
  config, or stands it there: the three models at the game's own positions for Valentine. Its
  third slot turns through a bounty and the legendary bounties; it leaves the advert out, and a
  slot with no bounty left shows nothing. Its command takes `done` and `reset`; `here`, `style`
  and `image`, which were for the tests, are gone.

## In-game answers

From the in-game set of 2026-11-29 (BB1-BB25; BB4 and BB12 not needed, BB6 and BB26 not run):

- The flow block loads and enters by name in RedM, with no mission data, and the board draws on
  `mp005_p_mp_bountyposter01x`. `MP007_VALENTINE_BOUNTYBOARD` loads the empty wooden board on
  the brick wall of the sheriff's office; it has no poster prop, so the example stands its own.
- One `01x` prop shows one poster: slot 1 (WANTED, the reward, the picture, the name and the
  text). Each slot needs its own prop; the game's data has three models, one for each slot (see
  [The game's scripts](#the-games-scripts)).
- The prop the example first stood couldn't be seen: it stood 1.5 m above a point already at the
  board's middle, so 0.8 m above the board's roof, and at heading 0, which turns the poster's
  front to the wall. It now stands the three models where the game's data does.
- The picture from an inventory item texture shows. The reward line is each poster's own: slot
  1's bounty is the low one, `REWARD $`.
- The five styles each lay the poster out differently: the order of the header, reward, picture
  and name, and the fonts change.
- The Bounty Board prompt shows at the bottom right within 2.5 m. The board's prompts are all
  labeled with the game's texts: Change Poster (up and down), Previous, Next, Legendary Bounties
  (F), Read (Space), Choose Bounty Poster (Enter) and Exit (Backspace). Next and Previous move
  the focus, wrapping. Change Poster, Legendary Bounties, Read (the translation overlay, then
  back on the same slot), picking, picking again while hunting, turning in and Exit all work.
- Walking away closes the prompts. Read and walking away both reported the reason `script`;
  `Close` now takes the reason (`read`, `distance`).
- Stopping native-bounties takes the posters off with no error. example-bounties stops with it
  (a hard dependency, as expected).

Round 2 (2026-11-29, BB27-BB40; BB34 not judged):

- The three models show the three slots: `01x` slot 1, `02x` slot 2 and `03x` slot 3, each a
  whole upright poster of its own (the third isn't turned or cut). At Valentine they lie flat on
  the wooden board under its roof, left to right, facing the street (south); from the east the
  board looks bare, as the posters face south.
- The styles in the props: style 1 WANTED / reward / picture / name / text; style 2 reward /
  picture / WANTED / name (large serif) / text; style 3 reward / name (small, at the top) /
  picture / DEAD OR ALIVE / text.
- A legendary poster shows its picture over the whole sheet, embossed on white paper, and its
  stars at the top (three for `stars` 3, five for 5). It shows no name, though `header` was set:
  the template has no text element (see [The game's UI](#the-games-ui)).
- The advert shows a blank sheet: the game has no template for it. The example does not use it.
- No poster shows anything for `difficulty` or `difficultyVisible`.
- Browsing lights only the focused poster, brighter and whiter, and the light follows Next and
  Previous. The minimap fades a little while the prompts are open; no other screen effect shows.
  This is what the game's script does (the same calls), so it is settled.
- Read, then Back, returns to the same slot; the close reasons `read`, `pick` and `distance`
  print. Walking 60 m away hides the board (`Shown` false) and walking back shows it again.
  Restarting native-bounties takes the posters off and stops the example; starting the example
  brings them back, with no error. Stopping the example while browsing closes the prompts and
  takes the posters and props away.

Round 3 (2026-11-30, BB42-BB46):

- The board's prompt is on R (`INPUT_CONTEXT_X`) on PC. It cuts (no blend seen) to a level view
  straight at the board with all three posters; Next and Previous move the light, the camera
  still; Read blends in close (done within about 300 ms) under the overlay and Back blends out;
  Exit cuts straight back to the gameplay camera with the player free (BB43-BB46).
- Next and Previous each play one short sound, two different ones (`NAV_RIGHT`, `NAV_LEFT`),
  measured with an audio recording (BB42).

Round 4 (2026-12-02): the board showed only six prompts, Exit and Legendary Bounties missing,
though all eight showed earlier the same day (the `board-legendary` screenshot) with the same
code. The game shows one prompt per control and hides a turned-off control's prompt; the board's
prompts had the default priority, where the game's have 3, so another prompt on
`INPUT_GAME_MENU_CANCEL` and `INPUT_GAME_MENU_EXTRA_OPTION` (the controls native-documents'
Back and journal toggle use) could take them. They now take priority 3, transport mode 0 and
attribute 18. `exports["native-bounties"]:Close()` from the console did nothing: only the
browse's owner may close it; `/native_bounties close` now closes any browse.

## Unverified

- Needs scripts: which of the textures below `net_gun_for_hire_offline` writes for each mission
  and legendary bounty. The textures (found with the game closed, 2026-12-01), each a `.ytd`
  holding one texture of its own name: mugshots `ui_roles.rpf/bounty_target_01`-`40` (mostly
  BC3; `01` is A8, a negative the template draws without a tint, as no colour field is bound:
  unseen), gang sketches `ui_roles.rpf/bounty_target_set_<town>_0`-`3` (840 x 512, names drawn
  on), legendary posters `ui_itemviewer.rpf/bounty_l_target_001`-`010` (and `_003_a`, `_005_a`)
  and `document_poster_legend_bounty_801`-`803` (1368 x 2048, the whole poster with the name).
  CodeX lists both RPFs as not enabled for streaming: whether RedM streams them is an in-game
  check (the board's posters show the art, else the F8 console names the dictionary). The
  example uses `bounty_target_02`-`05`, `bounty_target_set_valentine_0`, `bounty_l_target_001` and
  `document_poster_legend_bounty_801`.

- Needs scripts (research when the game is closed): the focused poster is only a little brighter
  (the entity mask at layer 2, intensity 1.0, as `func_161` sets it), and after Legendary Bounties
  no light was seen on the legendary poster (2026-12-01). The UI files give the board no focus
  field (`bounty_board`, `template_bounty_poster`, `template_legendary_poster` bind only the
  posters' contents and `isVisible`), so the light is all scripts: check whether
  `net_gun_for_hire_online` lights the selection otherwise (another layer or intensity, a
  legendary poster's own handling). Choosing a legendary poster did nothing because the example
  took only bounty posters; it now hunts the legendary bounty (`/bounties_example`, F, then
  Enter: "Bounty accepted: Barbarella Alcazar", and "Pick: slot 3, legendary3." in F8).

- The camera (BB43-BB46): whether the views match Red Dead Online's by eye. A first look
  (2026-11-29, screenshots) showed the cut to the board's view with all three posters, the light
  moving on Next with the camera still, the close view under Read's overlay, the blend back and
  the cut back on Exit; the board's prompts show and work with the player's control off
  (settled).
