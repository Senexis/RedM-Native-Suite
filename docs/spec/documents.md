# native-documents

Status: **built**. The laid props stay closed until an item interaction opens them: the journal
lies shut and the newspaper is rolled, as their models rest. The read view is the player holding
the document, as the story does; its in-game checks are under
[In-game checks](#in-game-checks).

`native-documents` draws the game's documents on their props: the player journal's two sheets of
pictures and gang take totals, and a newspaper edition with its dynamic and fishing articles. The
core is UI only: it writes the datastore fields, enters the journal's flow block, and has the
player take the document out through the game's item interaction (or hold, or only draw on, the
caller's prop). `example-documents` puts each in the player's hands.

## Why a resource of its own

The plan (work package 12) offered `native-translate` layouts `journalPages` and
`newspaperEdition`. They don't fit it: the translation overlay is one UI app
(`TRANSLATION_OVERLAY`) launched at an entry per layout, full screen, closed by the app on Back.
These documents are no app: the journal is a flow block rendered to a model's render target, and
a newspaper is a UI scene whose movie view draws on a prop's model. They need a prop, its model
and render target, a flow block, scene and state machine, and texture loading, which the overlay
has none of. Both write under the same roots (`Journal`, `Newspaper`), so each removes only its
own containers on close.

## The game's UI

- **Journal**: flow block `journal/flow_journal_content` loads `journal/content_root` (movie
  `TemplateCatalogPage`, render target `journal01x_ct` on `s_playerjournal01x`) and
  `journal/content_pages`: a 1500 x 2000 view of two sheets, `CV_RtPagesTop` and
  `CV_RtPagesBottom` (each 1500 x 1000, context `RtPagesTop` / `RtPagesBottom` under
  `ScriptDatastoreRoot.Journal`). Each sheet places 20 `content_image` widgets (`Image0`-`19`) and
  17 `content_gangTaketotal` widgets (`GangTakeTotal0`-`16`), each of those 5 `content_image`s
  (`Image0`-`4`). `content_image` binds `Visible`, `Texture` and `TextureDictionary` (both to
  `Txd`), and `ChildParams.left/top` and `LayoutParams.width/height` to `Left`, `Top`, `Width`,
  `Height`.
- **Newspaper**: 45 screens `newspapers/newspaper_<bl|nh|sd>_<01-14>` plus `_01_b` (movie view
  `NEWSPAPER_<PAPER>_<NN>`, movie `TemplateCatalogPage`, render target `p_newpaper01x` on
  `p_cs_newspaper_02x`), no flow block. Each lists two resources, `<PAPER>_E<NN>_MAIN` and
  `<PAPER>_DYNAMIC_ARTICLES`, draws the edition's page (`GRAPHIC_NEWSPAPER_<PAPER>_<NN>`, texture
  `<PAPER>_E<NN>_MAIN`) and, in `DYNAMIC_ARTICLE_GRID`, white boxes and images bound absolutely to
  `ScriptDatastoreRoot.Newspaper.DynamicArticle_01/02` and `FishingArticle` (`Visible`, `Texture`,
  dictionary `<PAPER>_DYNAMIC_ARTICLES`).

The measuring tool reads `GangTakeTotal<n>` as a leaf and the gang take images as `Image0`-`4`
under the sheet (the widget's file name differs in case from its instancing type); the real paths
are `RtPages*.GangTakeTotal<n>.Image<m>.*`, which cover both readings.

## The game's scripts

- `doc_player_journal` (story mode): requests the flow block (func_51), enters it at 0 and creates
  state machine `0x8DF884A4` (func_66, func_47). func_67 makes `RtPagesTop`/`RtPagesBottom` and
  16 `textField<n>`/`divider<n>` (the translation overlay's journal rows); func_98 makes
  `Image0`-`19` (func_122: `Visible` bool, `Txd` hash, `Top`, `Left` int 0, `Width`, `Height` int
  1) and `GangTakeTotal0`-`16`, each `Image0`-`4` (func_129: `Visible`, `Txd`, and `Top`, `Left`,
  `Width`, `Height` from the row and digit with a per-row nudge and scale). func_74 writes journal
  entry pictures (`_JOURNAL_GET_TEXTURE_WITH_LAYOUT`) into the image places, clears the unused
  ones (`Visible` false, `Txd` 0, `Top`/`Left` 0, `Width`/`Height` 1), and writes gang take
  totals digit by digit with `journal_gt_numbers_<d>a` (func_108), the `_comma` texture on the
  thousands digit of a total over 999. The script runs once the journal is in hand: the satchel
  (`satchel_ui_event_handler` func_25), camp and campfire scripts start
  `START_TASK_ITEM_INTERACTION(player, document_player_journal,
  book@w15-8_h20-6_infinite_pages_unholster, 1, 0, -1.0)`; the interaction makes and opens the
  prop, and the script finds it with `GET_CLOSEST_OBJECT_OF_TYPE(..., s_playerjournal01x)` (func_7).
  It turns pages with `_SET_ITEM_INTERACTION_STATE` (`..._base_ab`, `..._chapter_next_ab_ab`,
  `..._writing_ab`) and puts it away with `..._holster_ab` at blend 0.25. It creates no camera; in
  first person it starts the light rig anim scene `lightrig@player_journal` / `plMain` on the
  player (func_25). It calls no render target native.
- `doc_newspaper` (story mode): picks the edition's screen from the inventory item
  (`document_newspaper_ed_<nn>[_nh|_sd]`, func_71), writes the three articles (func_363:
  `Texture` string = paper prefix `BL_`/`NH_`/`SD_` + article name from func_525 / fish from
  func_526, `Visible`). Once `_GET_ITEM_INTERACTION_ENTITY_FROM_PED(player, PrimaryItem)` finds
  the held prop (func_5 state 0) it puts the item in the shared document slot (func_40 →
  func_181), and `short_update` func_182 shows it: for an item tagged `ci_tag_paper_newspaper`
  (func_828) it requests `UI_REQUEST_SCENE(<the item's screen>, -2)` (func_830 maps each
  `document_newspaper_ed_*` to `NEWSPAPERS/NEWSPAPER_<PAPER>_<NN>[_B]`) and, every frame until it
  holds while `IS_PED_RUNNING_INSPECTION_TASK`, `UI_MOVIEVIEW_SET_RENDER_TARGET(
  UI_GET_SCENE_UIOBJECT(scene), P_CS_NEWSPAPER_02X)` (func_831). A new item or the put-away
  releases the scene with `_0xF1E6979C0B779985(&scene)`. No script registers `p_newpaper01x`
  (the screen's `uiRenderTargetModelBehavior` names it) or loads the edition's dictionaries (the
  screen's `Resources`). `SET_CUSTOM_TEXTURES_ON_OBJECT` (`doc_newspaper` func_186, `short_update`
  func_182) is only for items without that tag: the streamed TXD of the item's `UI_ITEMVIEWER`
  texture (func_185 / func_39). It takes the item out with
  `START_TASK_ITEM_INTERACTION(player, item, document_inspect@newspaper_intro, 1, ...)` (func_66,
  `_base` when it is already open), flips it with `..._flip_to_back` / `..._flipped_base`, and
  puts it away with `..._outro` (func_46). Each `document_newspaper_ed_<nn>[_nh|_sd]` item has
  model `p_cs_newspaper_02x` and tag `ci_tag_paper_newspaper`. Like the journal, it makes no
  camera and starts `lightrig@player_journal` in first person.
- `doc_player_journal`'s take page (func_74, func_71, func_107): the 16 `textField<n>` rows
  (`text` hash, `style` int) and `divider<n>.isVisible` sit at the `Journal` root, not on a sheet:
  `screens/translate/translate_journal` reads them, the translation overlay the journal's Read
  prompt (`VI_READ`) launches at entry `journal`. The script writes `textField0` the chapter's name
  (`journal_chapter<n>`, style 0) and the entries' captions (style 2, or 3 for place names such as
  `journal_chap1_winter1_5b` "Camp Colter"), a divider after each entry; the journal itself draws
  no text (`native-translate`'s `journal` layout covers those rows). The take page's names and
  amounts are pictures: with gang takes shown, the script places the key icon (`gang_takes_icon`,
  or `gang_takes_special_icon` once `journal_gt_winter_4` can be written) at top 11, left 386, 81 x
  46, then each take entry's texture (`journal_gt_home_rob` "A & H $ 150", ...; 800 x 84) as a
  row at top 71 + 52 x row, left 42, 684 x 52, all in the sheet's `Image0`-`19` after the entries'
  pictures, and draws each row's digits as the running total of the takes so far (func_107's
  amounts: home_rob 150, odriscoll_2 300, mudtown_3b 750, ...; winter_4 0, so no digits).
- Gang takes and bank debt are toggled on the take page with a press prompt on
  `INPUT_GAME_MENU_EXTRA_OPTION`, `JOURNAL_SHOW_GANG_TAKES` / `JOURNAL_HIDE_GANG_TAKES` ("Show /
  Hide Gang Savings") or `JOURNAL_SHOW_DEBT` / `JOURNAL_HIDE_DEBT` ("Show / Hide Bank Debt")
  (func_84). A bank debt entry (`journal_category_beechers_debt`, journal.meta) draws the heading
  `journal_beechers_debt_a` and a body `journal_beechers_debt_<a|b>_<n>` by layout
  `LAYOUT_BEECHERS_DEBT_A` (21, 51, 672 x 113; 173, 50, 671 x 808) or `_B` (27, 54, 672 x 113;
  159, 54, 667 x 803); a half entry on the right page moves 750 right (func_100).
- Page turns (func_7): every frame the script sets control context 4 `playerjournal`, and
  `_SET_PED_BLACKBOARD_BOOL(player, "JOURNAL_BLOCK_PAGE_NEXT"/"_PREV"/"JOURNAL_BLOCK_CHAPTER_NEXT"/
  "_PREV", true, 1)` for each turn that must not happen (at the last / first page, and all four in
  its busy states, func_17). The interaction turns the page itself and fires anim events on the
  player: `0xA3FD6E28` (page forward) writes the next page to `RtPagesBottom`; `0xAA0E2DAD` (page
  back) writes the previous one to `RtPagesTop`; `0xC95271F6` (`turn_end`) writes the new page to
  the other sheet. `0x0F01A776` / `prev_chapter` turn chapters, `0x0D23567B` breaks out (sets the
  light rig scene's `breakout` bool) and puts the journal away.
- A prop a script made is held with `_TASK_ITEM_INTERACTION_2(player, item, object, PrimaryItem,
  <state>_base, 1, 0, -1.0)` (`odriscolls5` func_788, `beat_frozen_to_death` func_19).
  `coffee_drinking` (MP) func_12 makes its own: `REQUEST_MODEL`, then
  `CREATE_OBJECT(model, player coords, 1, 0, 0, 0, 1)` and `_TASK_ITEM_INTERACTION_2` with it.
- Item interaction prompts: the interaction shows its own prompts (the journal's Zoom, Close and
  page turns) in a group titled with the item's catalog name ("Journal", "New Hanover Gazette No.
  27" for `document_newspaper_ed_01_nh`); a prompt in no group is hidden while it runs (in-game run
  2026-12-02: the toggle and Back prompts didn't show). The group is `item_interaction_prompts`
  (`0x4E18FD04`, the group `shop_handheld` gives the handheld catalog's prompts, which show beside
  that interaction's Zoom); only the first prompt registered on a control shows in it.
- No script makes `p_cs_newspaper_02x`: the engine makes it from the edition item's catalog model
  when the item is in the satchel. Without the item, `START_TASK_ITEM_INTERACTION` plays the
  newspaper pose with nothing in the hands (in-game run 2026-12-01;
  [needs-scripts notes](../notes/needs-scripts-2026-12-01.md) item 1).

## API

`NativeDocuments.Open(document, options)` returns a handle (`Set`/`Update`/`Get` with the
`Set<Key>`/`Get<Key>` forms, `GetObject`, `Close`, `IsOpen`) or `false, reason`;
`NativeDocuments.Close()`, `NativeDocuments.IsOpen()`. One document at a time.

- `document.kind = "journal"`: `top`, `bottom`, each a sheet `{ images = { { texture, top, left,
  width, height } x20 }, takes = { 0..99999 or { label, total } x17 }, takesIcon = true |
  "special", debt = { body, page = "left" | "right" } }`; a row's label, the icon and the debt
  page's two pictures take image places after the sheet's own, in the game's order (debt, icon,
  labels). Or `pages` (a list of sheets) and `page` (the open one, default 1), shown on both
  sheets and turned by the player. `toggle = { sheet, prompt = "debt" | "takes", shown }` swaps
  the top sheet for `sheet` on Extra Option; `GetToggle().shown` and `GetPage()` follow the
  player.
- `document.kind = "newspaper"`: `paper` (`bl`/`nh`/`sd`, default `nh`), `edition` (1-14),
  `alternate` (edition 1's `_b`), `articles` (up to 2 names), `fishing` (a name), `flip` (the
  interaction may turn it over: `GENERIC_DOCUMENT_FLIP_AVAILABLE` set while held, as
  `doc_newspaper` func_22 does; the interaction shows its own `VI_FLIP` prompt).
  `GetSide()` gives `"front"` (`document_inspect@newspaper_base`), `"back"` (`_flipped_base`) or
  nil while it turns. The edition's article fields are written fresh once the prop is held, just
  before the scene is requested, in `doc_newspaper`'s order (func_40, func_187).
- `options`: `entity` (the caller's prop, never deleted); `read` (default true: a Back prompt,
  movement blocked, interrupts checked); `interrupts`; `onClose({ reason, shown })`;
  `onRead({ side })` (a read newspaper: the game's Read prompt, `VI_READ` on `INPUT_CONTEXT_X` in
  `item_interaction_prompts`, shown while the paper rests on a side and `TRANSLATION_OVERLAY`
  doesn't run; the press plays `READ` / `HUD_SHOP_SOUNDSET`, as does the overlay closing after
  it). What is read is the caller's: example-documents opens native-translate's `newspaper` page
  of `articles`. Back is ignored while the overlay runs and the frame after, so Back closes only
  the overlay. `coords` and `heading` are not used. Research:
  [newspaper-flip-read.md](../notes/newspaper-flip-read.md).
- Holding: without `entity`, the player takes the journal out with `START_TASK_ITEM_INTERACTION`
  (`document_player_journal`, the `_unholster` state). A newspaper without `entity` loads
  `p_cs_newspaper_02x` with the document's assets, makes it networked at the player's feet and has
  the player hold it with `_TASK_ITEM_INTERACTION_2` (the edition's item, the `_base` state), as
  `coffee_drinking` holds its cup, so no inventory item is needed; closing deletes it and releases
  the model. When it can't be made (a warning), the edition's item is taken out with the `_intro`
  state instead. With `entity` and `read`, the player holds it with `_TASK_ITEM_INTERACTION_2` in
  the `_base` state.
  With `entity` and `read = false`, the resource only draws on it. The document shows once
  `IS_PED_RUNNING_TASK_ITEM_INTERACTION` holds and the prop is found
  (`GetItemInteractionEntityFromPed(PrimaryItem)`). A newspaper's edition shows then, as
  `short_update` func_182 does: `UI_REQUEST_SCENE(<screen>, -2)`, then every frame
  `UI_MOVIEVIEW_SET_RENDER_TARGET(UI_GET_SCENE_UIOBJECT(scene), p_cs_newspaper_02x)` until it is
  set while `IS_PED_RUNNING_INSPECTION_TASK` holds (on a prop not held, every frame). A new edition
  releases the old scene and requests its own; closing releases it. Closing
  sets the put-away state (blend 0.25) and finishes once the interaction ends
  (`ClearPedTasks` after `Config.putAwayTimeoutMs`); the interaction ending on its own closes as
  `player`; never starting in `Config.showTimeoutMs` closes as `error`.
- Prompts: Back (`BUTCH_DONE`) and the journal's toggle join `item_interaction_prompts`. Back is
  made once the interaction runs, after the interaction's own prompts, so the interaction's Close
  keeps the control when it is on Back.
- Reasons: `busy`, `bad document`, `bad place` (an `entity` that doesn't exist), `disabled`,
  `stopped`, an interrupt; close reasons `player`, `script`, `disabled`, `error`, `stop`, an
  interrupt.

Journal pictures and digits are loaded as texture dictionaries of their own name before the
journal shows and before an update draws; a picture whose dictionary doesn't exist is left empty
with a warning.

The journal's page has no text field: `journal/content_pages` places only `Image0`-`19` and
`GangTakeTotal0`-`16` (`journal/content_gangtaketotal`: five `content_image`s), each a `UIImage`
bound to `Visible`, `Txd`, `Left`, `Top`, `Width` and `Height`; `content_root` is the movie on the
render target. The `textField<n>` rows the story's script makes are the translation overlay's
(`native-translate` layout `journal`). The take page's labels are the `journal_gt_*` row
pictures, so the example lays the story's take page: the key icon, twelve rows from
`journal_gt_winter_4` to `journal_gt_industry_3` and their running totals (150 to 7,625), with
the bank debt page (`journal_beechers_debt_a_4`) on its toggle.

## Open questions

Answered in game on 2026-12-04 (b1491):

- The journal's Close is on the same key as Back: one "Close" prompt shows, and it closes the
  journal as `player`.
- `START_TASK_ITEM_INTERACTION` takes the journal out with no journal in the inventory, and the
  `_unholster` state moves on to the open journal by itself.
- Page turns work for a journal no story script opened: the interaction shows "Page" with the
  turns the blackboard bools leave open (E only on the first page, Q only on the last), plays the
  turn, and fires the anim events; Back and Extra Option keep working after a turn.
- The take digits draw sharp on every row, loaded as dictionaries of their own name.
- A newspaper's articles show on the scene: `DynamicArticle_01` in the right column of the front,
  `FishingArticle` and `DynamicArticle_02` in the right column of the back (rows 3 and 4 of the
  screen's article grid), so they need `flip` to be seen.
- The `menu` interrupt preset has no pause or app check, so a suite menu (`/demos`) opens over a
  held journal and leaves it open; damage closes it as `damage`.

Still open:

- Whether `IS_PED_RUNNING_INSPECTION_TASK` holds during `_TASK_ITEM_INTERACTION_2` (the page shows
  either way: the view is pointed at the model every frame until it does).
- Whether `RegisterNamedRendertarget`/`LinkNamedRendertarget` is needed for the journal (the story's
  script calls neither).
- The light rig anim scene the story starts in first person is left out.
- `Txd` is written as a hash of the texture's name, as the story writes `_DATABINDING_WRITE_DATA_HASH_STRING`.
- Chapter turns (`chapter_next/prev` states, `0x0F01A776` / `prev_chapter`) are blocked: the API
  has no chapters.

## In-game checks

Start `native-lib`, `native-documents`, `example-documents`.

| Check | Do | Expect |
| --- | --- | --- |
| DO1 | `/documents_example` | The player takes the journal out and opens it on the take page: the key icon at the top of the left page, twelve hand-written rows (D,M,L,JE,C,B&A, then A & H $150, ...) each with its running total in the right column (none on the first row, then 150 to 7,625), the badger sketch and notes on the right page, and a "Show Bank Debt" prompt under the "Journal" title beside Zoom and Close. |
| DO1b | Extra Option (the "Show Bank Debt" prompt) | The left page shows the Item / Amount / Total Owed ledger under its heading; the prompt reads "Hide Bank Debt"; pressing again brings the take page back. |
| DO1c | `/documents_example pages`, then turn the page with the journal's page controls | The page turns to the bank debt spread and F8 prints `open on page 2`; turning back returns to the take page; there is no turn past page 3 or before page 1. |
| DO2 | Back | The journal is put away, F8 prints `closed: player` once it is. |
| DO3 | `/documents_example takes` | Every total but the first row's rises by 125 every 2 seconds. |
| DO4 | `/documents_example newspaper`, with no newspaper item in the satchel | The paper is in both hands (not an empty reading pose): The New Hanover Gazette's printed page, with the `D_RBRAN` article ("Mark Johnson Captured") in the right column; the prompts are titled "New Hanover Gazette No. 27" (edition 1's item name). After Back, no paper is left on the ground. |
| DO5 | `/documents_example newspaper sd 12` and `bl 7` | Those papers' editions, articles prefixed `SD_`/`BL_`. |
| DO6 | `/documents_example editions` | The newspaper turns to editions 2 to 14, one every 2 seconds. |
| DO7 | `/documents_example prop` | The player holds the newspaper; Back does nothing; it is put away after 10 seconds. |
| DO8 | `/native_documents state` while one is open | Prints the owner, kind, prop and whether it is held. |
