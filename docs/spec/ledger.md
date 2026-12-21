# native-ledger

Status: **built** and tested in game: rounds 1 to 4 ran on 2026-11-29
([in-game-results.md](../notes/in-game-results.md)). What they showed is under
[In-game answers](#in-game-answers). The open timeout and the female scene are left, in
[testing/ledger.md](../testing/ledger.md).

`native-ledger` shows the ledger book the story's camps keep (`flow_ledger`, from
[unbuilt-ui.md](../notes/unbuilt-ui.md)): the player walks up to a book on a table, opens it with
the game's anim and reads it, turning the pages. The core is UI only: one handle per part of each
page with a key per datastore field, and events for the prices the player points at and picks. It
never takes money. `example-ledger` keeps a camp's ledger as the story's camps do.

The ledger is the story's: only the `camp_*` scripts in `script_rel` open it. It loads in the Red
Dead Online session that RedM runs. The facts below come from the game's files and the camps'
script; the in-game answers at the end say what the test set showed.

## The game's UI

- The flow block `flow_ledger` (`ledger/ledger_flow`) has no entry points. Its resource loader
  streams the scene `ledger/ledger_root`, the templates `ledger_pages_template`,
  `ledger_full_page_contributions_template`, `ledger_full_page_upgrades_template`,
  `ledger_half_page_upgrades_template`, `ledger_upgrade_entry_template`, `ledger_price_template`
  and `ledger_contribution_template`, and the texture dictionaries `LEDGER_CAMP_LINE_01` to `_04`,
  `LEDGER_CAMP_LINE_CROSSED_01`, `LEDGER_CAMP_LINE_CIRCLED_01`, `LEDGER_CAMP_BOAT`, `_CHICKENS`,
  `_HORSE_STATION`, `_LEATHER_WORKING_TOOLS`, `_MEDICINE`, `_MUNITIONS`, `_PROVISIONS` and
  `_TENT`. Each texture dictionary holds one texture of the same name.
- `ledger_root` (`MV_LedgerContent`) renders to the model `s_campledger01x` through the render
  target `ledger_ct`, with hover messages on, and binds `ModelRT.ScriptEntityIndex` to
  `Ledger.LedgerEntityIndex` and its layout root to `Ledger.LedgerLayoutRoot`. The camps' scripts
  write neither. The layout root defaults to `VB_RtRegions.GRD_RtRegions.PAN_RtSpreadBottom`, so
  the pointer maps onto the bottom sheet. `ledger_price_template` (every `Price`, and each
  `Restock`) has a `Hoverable` behavior whose `Hovered` is bound two way to the price's `Hovered`
  field: the UI writes it while the pointer is over the price, as the catalog's items do, so a
  script writing it changes nothing on screen (in-game, D10). Contribution rows have none.
- Its context is `ScriptDatastoreRoot.Ledger`. It reads `CampId`, `CampMoneyDonated` and two
  sheets, `RtSpreadTop` (the page that turns) and `RtSpreadBottom` (the one under it), each with a
  `PageLeft` and a `PageRight`. Each page holds:

  | Container | Fields |
  | --- | --- |
  | `ContPage` | `Visible`, `Title` (label), `Carried{Visible, Price}`, `Contribution0`-`11{Visible, Name, Description (labels), Price (raw)}`, `Total{Visible, Price}` |
  | `FullPage` | `Visible`, `Title`, `SubTitle` (labels), `SketchTexture` (hash: dictionary = texture), `ShowRestock`, `Texture` (the restock divider), `Upgrade0`-`3{Visible, Title, Notes, CrossedOut, CrossedOutTexture, Price{Price, Visible, Highlighted, CrossedOut, CrossedOutTexture}}`, `Restock0`-`3{Visible, Price, Highlighted, CrossedOut, CrossedOutTexture}` |
  | `HalfPageTop`, `HalfPageBottom` | `Visible`, `Title`, `Notes`, `SketchTexture`, `CrossedOut`, `Price{Price, Visible, Highlighted, CrossedOut, CrossedOutTexture}` |

  `CampMoneyLevel` is written by the scripts but bound by no ledger file: `hud/money_ammo` (the
  HUD's `CAMP_CASH` slot) binds it as the supplies level text and `CampMoneyDonated` as its
  money counter (`walletBalance`, cents). The book's handle writes them (`campMoney`,
  `campLevel`) while the book is open. The slot `HUD_VISIBILITY_SLOT_CAMP_CASH`
  (`hudvisibility/visibilityconditions`) defaults to hidden and has only hide rules, so no HUD
  context shows it; in-game the panel never showed over the book. `CrossedOutTexture`,
  `FullPage.Texture` and `Price.Visible` are bound by the UI and never written by a script, so
  their defaults are the UI's. Left unset, they show the crossings out and prices as the story's
  ledger has them.
- The catalog's `DynamicCatalogItems.CatalogItemInspection` info panel, which the camps also fill,
  is not part of the ledger and is out of scope.
- Text keys the camps use, all in `global.txt`: `LDGR_CONT_*`, `LDGR_TITHE` ("Ledger"),
  `RESUPPLY_TITLE`, `RESUPPLY_DESCRIPTION`, `LDGR_PRICE` (`$~1~`).
- The ledger's UI draws no prompts of its own. Its highlight is a hand-drawn pencil circle around
  the price.

## The camps' scripts

From `script_rel/camp_beaverhollow` (the other `camp_*` scripts share the code; the reader is
`func_707`, a state machine):

1. Request `s_campledger01x`, the soundset `Ledger_Sounds` and the flow block by
   `joaat("LEDGER/LEDGER_FLOW")`.
2. Create the book object at the camp's spot (Horseshoe Overlook -134.29, -34.339, 96.1221,
   heading -120.79; Clemens Point 653.431, -1257.437, 43.7682, heading -71.11; Shady Belle
   1889.412, -1866.691, 47.403, heading 135), then `REGISTER_NAMED_RENDERTARGET("ledger_ct")` and
   `LINK_NAMED_RENDERTARGET(model)`.
3. Write the datastore, enter the flow block at entry 0 and create the state machine
   `-1802590239` (its name is unknown).
4. Hide the radar (`DISPLAY_RADAR(0)`) and put the player's weapons away at once
   (`_HIDE_PED_WEAPONS(ped, 2, true)`) as the book opens; nothing draws them again on close.
   Play the anim scene `script@ambient@shop@CATALOG_PLAYER` with the entities `player` and `CATALOG` (the
   book), its origin 1.066 m under the book. Playlists: `PBL_ENTER` (open), `PBL_FLIP_L1` (next
   spread), `PBL_FLIP_R1` (previous) and `PBL_EXIT_INDEX` (close; `PBL_EXIT_SECTION` once a
   global bit set by every turn is on). Each playlist is requested when it's needed, and set only
   once `_IS_ANIM_SCENE_PLAYBACK_LIST_PHASE_LOADED` says it has loaded. The player's secondary
   task is cleared before `TASK_ENTER_ANIM_SCENE`. From the enter task on, every frame sets the
   control context `Ledger` in slot 4 (`_SET_CONTROL_CONTEXT(4, joaat("ledger"))`, `0x58FC14F2`;
   a context of that name is in `settings.meta`).
5. Start a scripted camera once the enter task is done and the open is past phase 0.36 (at
   once, at the enter task, in first person). If that hasn't happened 6 s after the enter task
   started, give up and lay the book again. The camera (`func_1084`, `func_1366`):
   `CREATE_CAM("DEFAULT_SCRIPTED_CAMERA")`, `SET_CAM_ACTIVE`, `SET_CAM_PARAMS(cam, pos, rot, 55,
   0, 1, 1, 2, 1, 0)`, `SHAKE_CAM("HAND_SHAKE", 0.19)` and `RENDER_SCRIPT_CAMS(1, 0, 3000, 1, 0,
   0)`: a cut, with no ease. Its spot and rotation are written out per camp (`func_1089` with 0,
   `func_1365`); from the book they are about 0.129 m right, -0.283 m ahead and 0.402 m up (0.116
   to 0.140, -0.266 to -0.300, 0.402), pitch -72.4 to -77.3 (average -74.3), the book's heading
   within 3.2 degrees, roll 2.85 at Horseshoe Overlook and 0 at the others. While reading, with a
   price pointed at (the Purchase prompt exists) the camera moves to a second spot (`func_1089`
   with 1, `func_1090`): about 0.066 m right, -0.300 m ahead and 0.456 m up, the same rotation;
   with none, back. `func_1086` runs it each frame in the reading state only. How fast it moves
   (`func_1086`, `func_1090`) and how the camera leaves on close weren't read (the script tool
   went down); the PC values 10 and 2 it is given are likely its speeds.
   While a price is pointed at, the camps also launch the `shop_browsing` UI app at entry
   `0xD61B3290` (the `CatalogItemInspection` panel, out of scope) and close it once none is
   (`func_1069`), so the info card is theirs while the book is open. `func_1074` only prepares
   `Ledger_Sounds`; no HUD hiding was found beyond the radar.
6. On a turn: hide the prompts and request the turn's playlist. Once it has loaded, write the new
   spread on `RtSpreadBottom` (`RtSpreadTop` for a turn back) and set the playlist. Past phase
   0.09, write it on the other sheet; past 0.15, read again. (`func_882` makes the sheets:
   `f_1[0]` is `RtSpreadTop`, `f_1[1]` `RtSpreadBottom`; states 9-13 of `func_707`.) The 0.09
   check runs from the frame after the set, with no wait for the phase to drop first.
7. Prompts, all in the prompt group `0x87A59AC9`, shown each frame with
   `_UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME` and the title `LDGR_TITHE`: `SHOP_PREV_PAGE`
   ("Previous Page", `INPUT_GAME_MENU_TAB_LEFT`, only past the first spread), `SHOP_NEXT_PAGE`
   ("Next Page", `INPUT_GAME_MENU_TAB_RIGHT`, only before the last), `PURCHASE_UPGRADE`
   ("Purchase", `INPUT_GAME_MENU_ACCEPT`, only on a price, disabled when it can't be bought) and
   `BUTCH_DONE` ("Finish", `INPUT_GAME_MENU_CANCEL`). Each is registered by the shared prompt
   helper (`func_578`, which calls `func_573`): control, text, priority 3, transport mode 0,
   attribute 18, `_UI_PROMPT_SET_STANDARD_MODE(0)`, register end, then
   `_UI_PROMPT_SET_GROUP(group, 0)`. A press
   is read with `_UI_PROMPT_IS_JUST_PRESSED`; nothing turns those controls off. The arrows move
   between prices with the sounds `NAV_UP`, `NAV_DOWN`, `NAV_LEFT` and `NAV_RIGHT`; the others
   are `INFO_SHOW`, `INFO_HIDE`, `PURCHASE` and `UNAFFORDABLE`.
8. Display rules: level `i` of an upgrade is visible when `i <= level + 1` and crossed out when
   `i <= level`; restock `i` is visible when `i <= level` and crossed out when `i < level`; a half
   and its price are crossed out once bought.

## What we build

- **Pages** (`client/pages.lua`): handles by id: `book`, `pageN.contributions`,
  `pageN.contributions.rowR` (1-12), `pageN.upgrades`, `pageN.upgrades.upgradeI` (1-4),
  `pageN.upgrades.restockI` (1-4), `pageN.top` and `pageN.bottom`. Their keys are on the docs'
  [Pages](../site/ledger/display/pages.md) page; a key with no default (`crossOut`,
  `priceVisible`, `priceCrossOut`, `restockDivider`) is written only once set. The open spread's
  pages are written to both sheets; turning writes the new spread as the camps do (step 6).
- **The book** (`client/book.lua`): `Open` loads the model, soundset, flow block and anim scene
  (`mp_shop@female@CATALOG_PLAYER` for a female player, not yet seen), lays the book, links the
  render target, writes the spread, enters the flow block, creates the state machine, hides the
  radar, puts the player's weapon away at once as the camps do, plays the scene with the player
  entering it, then starts the camera and prompts. The camera is made as the camps' (step 5): the
  average spot, a cut in, the hand shake, and a move to the price spot while a price is pointed
  at, covering 1 - e^(-8 t) of the way (about half a second; the camps' speed is unknown). It
  eases back over `Config.cameraEaseMs` on close. First person isn't handled. From the open to
  the teardown it holds native-lib's `InfoBox` hold (key `book`), so native-shop's and
  native-fishing's info cards step back. A close
  before the camera starts ends the book at once, and an open anim that hasn't got there after
  `Config.openTimeoutMs` (6 s, as the camps) closes it with `"error"` and the "now" text.
- **Reading**: the arrows point at prices in reading order (top half, levels, restocks, bottom
  half; left page first) and write `Highlighted`; Accept sends `onSelect`. When the price pointed
  at stops showing (a bought level's price set to `""`), the pointer moves to the next price that
  shows, else the one before, with `onFocus`. The prompts are made and grouped as the camps make
  them (step 7) and the `Ledger` control context is set every frame (step 4); the page, Accept and
  Back controls are read without turning them off, the arrows are turned off. A turn follows step
  6; the turning page is written only once the phase has been seen back under 0.09, or after 1 s,
  and the trace prints the turn's start, the turning page (with whether the playlist plays) and
  the return to reading. The trace also prints "The ledger opened" once the camera starts. Back
  plays the close once its playlist has loaded, and tears everything down.
- **The mouse**: as the catalog does with `CatalogEntityIndex`, the book's entity goes in
  `Ledger.LedgerEntityIndex` before the flow block is entered, and every price gets `Hovered =
  false` once, on both sheets, for the UI to write into; `LedgerLayoutRoot` keeps the UI's
  default. On a keyboard and mouse the pointer shows each frame from reading until the close
  starts (`SetMouseCursorThisFrame`). While reading, the first shown price whose `Hovered` reads
  true (bottom sheet, then top) is pointed at with `onFocus` (`mouse = true`) and the hand pointer
  (style 11); a click (`PointerIsLeftButtonJustReleased`, else `INPUT_CURSOR_ACCEPT` released)
  picks the price under the pointer, or the one under it last frame, with `onSelect` (`mouse =
  true`). The trace prints each price the mouse points at.
- **The state command** (`client/commands.lua`): `/native_ledger` prints the open book, spread,
  focus, pages and flow block. The test commands (`/test_ledger_probe`, `/test_ledger_flow`,
  `/test_ledger_option`) are gone: the first run settled what they checked.
- **API** (`client/api.lua`): `NativeLedger.GetBook()`, `GetPage(n)` with `GetContributions()`
  (`GetRow`), `GetUpgrades()` (`GetUpgrade`, `GetRestock`) and `GetHalf("top"|"bottom")`; each
  handle has `Set(table)`, `Set(key, value)`, `Set<Key>`, `Get`, `Get<Key>`, `Update`. `Open`,
  `Close`, `IsOpen`, `GetFocus`, `AddEventHandler("start")`; `ROW_COUNT`, `UPGRADE_COUNT`,
  `unset`. Events carry handles.
- **Interrupts**: the `"menu"` preset.

## Open questions

Need the game's scripts (to be looked into with the game closed):

- Whether the camps support the mouse at all: they write no `LedgerEntityIndex`, so do they read
  `Hovered`, show the pointer, or set a cursor style?
- How the camps show the HUD's camp cash panel (`HUD_VISIBILITY_SLOT_CAMP_CASH`) over the book,
  as no visibility rule shows that slot: a script command that forces a slot, or something else.

## In-game answers

From the in-game set of 2026-11-29 (LG1-LG18, in daytime; LG2 and LG10-LG14 not run):

- Every asset loads online: the flow block by `LEDGER/LEDGER_FLOW` (`0x0BB60F9F`), not by
  `flow_ledger`, `ledger` or `ledger_flow`; the model, in the game and loading; the three probed
  sketches and lines; both catalog scenes; `Ledger_Sounds`; the four texts.
- The book shows its pages with the render target linked, the flow block entered and the state
  machine made, so the alternatives (no link, no scene, the entity index, no state machine) weren't
  needed. The crate's height suits the scene: the book sits on top of it and the player opens it
  with the catalog anim.
- The camera looks down on both pages, which fit and are readable.
- Every key shows as set, and the UI's defaults for the keys we leave unset look right. The
  highlight is a hand-drawn pencil circle around the price. Buying strikes the level through,
  shows the next one, and crosses out the old restock price; a half's notes strike through and
  its price crosses out.
- Back closes the book with the anim and the camera eases back; damage closes it with "You can't
  use this while taking damage.". Restarting native-ledger takes the book and crate away at once
  and stands the player up ("stop"); example-ledger stops with it (a hard dependency).
- No prompts showed: the UI draws none, and a prompt outside the camps' shown group doesn't show
  while the player reads. The core now makes them as the camps do (round 2, LG19-LG20).
- The radar stayed on screen: the camps hide it; the core now does (LG21).
- The circle stayed on a bought level's empty price; it now moves on (LG22).
- No page turn was seen, and the new spread showed in the first frame, 0-100 ms after the key.
  The turn's playlist was set without waiting for it to load, and the top sheet was written by a
  phase that likely still read the open anim's end. The core now waits as the camps do, and
  traces the turn (LG23-LG25).
- One open hung after "The ledger opens" with the player held in another task: no anim, and
  neither `/ledger` nor `/ledger close` got out, since a close was read only once the book showed.
  The fixes are under [What we build](#what-we-build) (LG28-LG31).
- The female scene (LG14) is still to be seen.

From round 2 (LG19-LG30; LG31 and LG14 not run):

- The radar hides while the book is open (LG21). Buying moves the circle to the next price at once
  (LG22). The total reads right before and after a gift (LG26). Back, a close while the book
  opens, a second `/ledger` and damage all close as described; damage plays the close anim and
  "closed (damage)" follows 4.0 s after "closes (damage)" (LG27-LG30).
- Still no prompts, though every key worked (LG19-LG20). The camps also set the `Ledger` control
  context every frame and never turn the prompts' controls off; the core turned them off every
  frame (to read them as disabled presses) and set no context. A turned-off control likely hides
  its prompt (the catalog's prompts, which show, leave theirs on). The core now sets the context,
  leaves those controls on and registers the prompts as the camps do (round 3, LG32).
- No "opened" line followed "The ledger opens": there was none to print. Reaching the reading
  state isn't traced and doesn't gate anything but the prompts and controls, which ran (the keys
  worked). The core now prints "The ledger opened" (LG32).
- No page was seen turning (LG23-LG25): from 0.3-0.5 s after the key the new spread already
  showed and the hands didn't move. The traces show the turn as designed: the playlist loads in
  10-29 ms, the phase drops and passes 0.09 at about 636 ms. The camps write the sheets in the same
  order (bottom first for a forward turn, top first for a back one, the other sheet past 0.09),
  so the write timing isn't the cause; the camps would even write the second sheet a frame after
  the set. Round 3 settled it: the screenshots came too late.

From round 3 (LG32-LG34):

- The prompts show as the camps' do: **Next Page** and **Finish** under **Ledger** on pages 1-2,
  **Purchase** on a price, **Previous Page** from pages 3-4 on (LG32). The control context and
  the controls left on were the fix. "The ledger opened" prints about 3.5 s after the open starts.
- The page turns show, seen by eye (LG33-LG34). The turning page is written at phase 0.09 after
  about 637 ms with the playlist active, and the player reads again after about 1 s. Screenshots
  can't catch it: the first frame comes over 1 s after the key.
- A drawn revolver stayed in the right hand over the book. The camps put the weapon away as the
  book opens; the core now does too (round 4, LG35).

From round 4 (LG35):

- A drawn revolver goes into the hip holster at once as the scene starts, and both hands are free
  on the book. After closing the player is unarmed until they draw it again, as in the camps.

From round 5's first look (LG36, screenshots only, 2026-11-29):

- The player kneels and puts the book on the crate in third person (about 1.5 s), then the view
  cuts to the overhead camera over the open book at about 2.5 s and holds steady. The owner's eye
  judgement of the camera is still to come.
- A native-fishing fish card that was up stayed over the open book the whole time. The book now
  takes the `InfoBox` hold while open, which native-fishing steps back for. LG37 passed: the card
  goes while the book is open and comes back once the close anim ends plus native-fishing's 1 s
  resume delay, about 5-6 s after Backspace.
