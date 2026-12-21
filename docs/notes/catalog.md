# The catalog book

How the game drives its Wheeler, Rawson & Co. catalog: read in the hand (the handheld catalog,
`KIT_HANDHELD_CATALOG`) or lying on a shop counter. It is a separate UI from the shop menu, drawn
onto the book prop through a render target, with its own page templates, animations and input.
The API built on it is [`docs/spec/catalog.md`](../spec/catalog.md).

Sources: the catalog UI files (`reference/ui-files/`), the decompiled `shop_handheld` (handheld;
"SH" below) and `shop_general` (counter; "SG") scripts with line numbers, and Senexis's
prototype `RedM-Native-Catalog`, all in the project's shared files and never committed. The book
core (`CATALOG_BOOK_*`: sheets, pages, focus, prompts) is the same code in both scripts; the
counter takes its own branch where `f_222 == 0`. Facts marked "in-game" were settled by the
catalog test runs ([in-game results](in-game-results.md)).

## Flows and assets

| Hash | Meaning |
| --- | --- |
| `0xEABB4373` | Flow block `catalog/catalog_preloader_flow` |
| `0xF1CAC0BA` / `0xC3E6B445` / `0xF8158D2B` | Entries `HANDHELD_CATALOG` / `DEFAULT_MP_CATALOG` / `DEFAULT_CATALOG` |
| `0xF9E9025D` | `catalog_menu_statemachine` |
| `0xA872702B` | `catalog_view_menu_statemachine` (the item panel, and the shop's info cards) |
| `0xD61B3290` / `0x03378F9E` | Panel entries `catalog_item_inspection` / `catalog_weapon_inspection` |
| `0x4E18FD04` | The handheld's prompt group |

- **Opening the UI** (SH 3801, SG 12542): `UiflowblockRequest(0xEABB4373)`, `UiflowblockEnter`
  with `HANDHELD_CATALOG` for the handheld (shop type 34), else `DEFAULT_MP_CATALOG` online
  (`DEFAULT_CATALOG` in story mode), then `UiStateMachineCreate(0xF9E9025D, block)`. Release in
  reverse: destroy the state machine, then release the block.
- Each entry hosts a scenehost flow with the root screen `catalog/root_handheld`, `root_mp` or
  `root`, rendered onto the model in its `RenderToModel`: `mp001_s_mp_catalogue01x` (handheld),
  `mp001_s_mp_catalogue01x_store` (MP counter) or `s_sp_catalogue01x`. A counter book must use
  `DEFAULT_MP_CATALOG`, whose model is the store book the counter spawns.
- The three roots are the same screen for three models: a 2 by 2 page grid (`GRD_PagesLayout`)
  that creates one page per entry of `DynamicCatalogItems.DynamicCatalogItemsArray`, from the
  entry's alias. None is shown flat on screen; every catalog page is drawn on a book.
- The root's render target behavior (`catalogue01x_ct`, `GenerateHoverMessages`) reads the
  `Catalog` container: `CatalogEntityIndex` (the book entity, an int; the handheld's comes from
  `GetItemInteractionEntityFromPed(ped, 0)`), `CatalogPageLayoutScaleY` and
  `CatalogPageLayoutOffsetY` (floats; see [Mouse](#mouse)).
- **Assets** (`CB_REQUEST`, SH 5243): texture dictionaries `DEFAULT_INDEX`, `CATALOG_INDEX_DOUBLE`,
  `DEFAULT_NOTE_PAGE`, `catalog_interior`, `DEFAULT_GRID_OF_3`, `DEFAULT_GRID_OF_3_TYPE_2`,
  `DEFAULT_GRID_OF_4`, `elements`, `elements_stamps_text_<lang>` and `_tu`, `elements_stamps_icons`
  and `_tu`; text blocks `SHOP` and `SATCH`. Each page loads its own header and item dictionaries.
  Languages (`GetCurrentLanguage` 0-12): en, fr, de, it, es, pt, pl, ru, ko, zh-Hant, ja, mx,
  zh-Hans.
- A catalog picture dictionary the game let go must be asked for again (in-game: a page showed
  inventory icons for a moment).

## Pages

### Entries and templates

Pages are entries `DynamicCatalogItems.Page_<n>` holding `Page` and `Item<k>` side by side (the
game creates them through what decompiles as `AddDataInt(-1)`; a plain container works). They go
into the UI list `DynamicCatalogItems.DynamicCatalogItemsArray` at a layer with
`_DATABINDING_INSERT_UI_ITEM_TO_LIST_FROM_PATH_STRING_ALIAS` (`0x5740774F608E4FC8`, the entry's
path) and an alias that names the template. Layers are 0 top left, 1 top right, 2 bottom left,
3 bottom right. `DynamicCatalogItemsArray` is a list: removing an index moves the pages after it,
so remove a page only right before inserting its replacement (in-game: removing twice cost a sheet).

| Page type | Template (alias) | Contents |
| --- | --- | --- |
| 0 index | `content_page_single`, or `content_page_double` over 8 rows | Up to 16 rows |
| 1 category, 13 full advert, 15 image | `image_page` | `Item0` picture (category header art, advert) |
| 3 / 4 | `three_items_type_1` / `_2` | Two grid items and an advert slot (bottom / top) |
| 5 | `four_items` | Four grid items, 2 by 2 |
| 6 | `nine_items` | Nine grid items; cut by the game (hover off center, no stamp layout): not used |
| 7-11 | `template_type_1` to `_5` | One item with stats, full page |
| 12 | `horse_template_1` | One item with stats, plus a subtitle and tokens |
| 2, 14 | none | Type 14 is only a scratch default (`catalog_interior` / `Interior_Cover`) |

`bundle_template` is unreachable (the SP root lists it but doesn't stream it; MP and handheld
stream it but don't list it) and no page type uses it. `content_page_double` is not in the root's
alias list, yet inserting it works. Page backgrounds the game doesn't write keep the XML's
default (`DEFAULT_GRID_OF_3`, ...); the game writes only `Page.PageHeader` on item pages.

### Item fields

Per item the game creates (SH 27048) and fills (`_APPLY_PAGE`, SH 6115-6470):

| Field | Type | Value |
| --- | --- | --- |
| `Header` | string | The brand (`LABEL_TYPE_BRAND` UI data label) or "" |
| `SubHeader` (grid pages) / `ItemName` (others) | string | The name: the item key's text, or the alternative name for `CI_TAG_ROLE_ALT_NAME` items |
| `Description` | string | The `LABEL_TYPE_CATALOGUEDESC` UI data label |
| `TextureDictionary` / `TextureName` | string | The picture (see [Pictures](#pictures)); adverts use `AdvertTextureDictionary` / `AdvertTextureName` (a hash) |
| `ItemPrice` | string | `CASH_STRING` ("$12.50"); gold: the plain number |
| `ItemPriceDollar` / `ItemPriceCents` | string | Dollars / two-digit cents; gold: the number and "" |
| `ItemDollarSymbolVisible` | bool | Not gold and the price shown |
| `ItemOldPrice` | string | "" or `CAT_OLD_PRICE` "WAS ~1$~" (or the gold one), a plain string, not struck through; grid pages add " \|" when tokens follow |
| `ItemRank` | string | "" or `CAT_UNLOCK_RANK` "RANK ~1~", or a lock reason |
| `PriceLabel` | string | `SHOP_PRICE` / `SHOP_PRICE_FROM`, a lock text, or "". Under a lock stamp the game writes none (in-game). |
| `ItemTokenVisible` / `ItemTokenPrice` | bool / string | Token cost |
| `IsSelected` | bool | The focused item (the script writes it) |
| `Hovered` | bool | Written by the UI, read by the script |
| `Item0.stat0`..`stat5` | container | Single pages only: `statLabel` (a label hash; 0 hides the row), `invertedCurrentStat` (`100 - value`), `invertedPotentialStat` |

Which template reads what:

- **`generic_grid_item`** (grid slots): `Header` is the small line above and `SubHeader` the big
  name (the XML's names are swapped), `Description`, `ItemPrice`, `PriceLabel`, `ItemOldPrice`,
  tokens, `ItemRank`, the picture or advert picture, `IsSelected` (a circle for items, an asterisk
  for adverts, picked by whether `AdvertTextureName` is set), `Hovered`.
- **`generic_advert_item`**: the advert picture, `IsSelected`, `Hovered`; no text.
- **`template_type_1..5`**: `Item0` picture, `ItemName`, `ItemDollarSymbolVisible`,
  `ItemPriceDollar` / `ItemPriceCents`, `ItemOldPrice`, `IsSelected`, `Hovered`, and the
  `stats_widget` (`ItemRank` and six `single_stat` rows, meters 0-100). No description, price
  label or tokens.
- **`horse_template_1`**: as the templates, plus tokens and `ItemSubHeader` (never written).
- **`image_page`**: `Item0` picture or advert picture, `ItemName`, `IsSelected`, `Hovered`.
- Never write `Debug` or `ItemSelection` (large debug texts) or `IsFocused` (a camera focus the
  game never creates).

The weapon stats on single pages (templates 7-12, SH 14389) are DAMAGE, RANGE, FIRERATE, RELOAD
and ACCURACY.

### The index

`content_page_single` / `_double`: `Page.TextureDictionary` / `TextureName` (`DEFAULT_INDEX` or
`CATALOG_INDEX_DOUBLE`), `Page.PageHeader` (`CAT_HEADER` "Wheeler, Rawson & Co.", plus " - " and
the menu on sub-indexes), `Page.PageTitle` (`CAT_TABLE_CONTENTS`), and lists
`Page.ContentPageItemsList0` / `List1` of rows inserted with the alias `content_page_list_item`
(also on the double page). Rows (kept anywhere, the game uses `Page.ContentPageItemsData.Item<i>`)
have `Text`, `Selected`, `Divider` (all but the last row of a column) and `Hovered`. Up to 16 rows;
over 8 the double page puts `ceil(n / 2)` in each column.

### Book order

Pages are not stored: the game walks the shop's menu tree depth first each time (SH 6547, up to
about 10 levels).

- A menu with children: a filler category page first if the next page is a right page, then a
  category page (left) and an index page (right) for its children, then each child. The root is
  such a menu: page 0 is its category page, page 1 the main index.
- A leaf menu adds only its item pages. An odd total gets a last page drawn as `DEFAULT_NOTE_PAGE`.
- An index row links to the child's first page that is not a category or image page.
- Item pages carry the header "CAT_HEADER - <leaf menu>", except full-page adverts.
- Back (a tap) turns to the parent menu's first non-category page; on pages 0-1 it closes. TAB held
  walks the whole tree in order.

### Pictures

The picture's dictionary is the **texture** field of the item's UI data texture entry whose
**dictionary** field is `ITEM_TEXTURES`; its name is the layout id (`FULLPAGE_LAYOUT_1..6`,
`ADVERT_FULLPAGE`, `GRID_OF_3_LAYOUT_0/1`, `GRID_OF_4_LAYOUT_0`) of the entry of the page's layout
type, else of that entry (SH `func_F55F3851D2`, `func_FF65A941DC`). Adverts fall back to
`UI_ADVERT_AVENGER` / `GRID_OF_4_LAYOUT_0`, other items to `hud_textures` / `ITEM_MONEY`. An item is
drawn only for the layouts it has a texture entry of; the rest stretch. The struct is in
[game-data.md](game-data.md#item-database).

### Stamps

Stamps (SALE, NEW, OWNED, LOCK, GOLD, ...) are not bindings. The game draws them every frame
(SH 11816) into three named render targets linked to the book model: `cata_mp_stamp_ct` (shape),
`cata_mp_stamp_ab` (color) and `cata_mp_stamp_ma` (material), each set up with
`RegisterNamedRendertarget`, `LinkNamedRendertarget(model)` and `SetTextRenderId`. Unlike the game's own script, we share the
script thread with every resource, so after the stamps we set the render id back to the screen (0,
`NativeLib.Util.SetScreenRenderTarget`)
([game-ui.md](game-ui.md#native-pitfalls)).

- Positions come from the stamp file `0x67195B23` (`STAMPS/LAYOUT(id)/ITEM(i)` and
  `STAMP(id):x/y/Rx/Ry/width/height/rot/r/g/b/a/gold`), per layout: `GRID_OF_3_LAYOUT_0` and `_1`
  (whose item 0 is the advert's empty slot), `GRID_OF_4_LAYOUT_0`, `FULLPAGE_LAYOUT_1` to `_6`. The
  XML item index is the slot minus one; each layer adds 0.5 to x (right) and y (bottom).
- Per frame: clear the shape target (`N_0x9D37EB5003E0F2CF(id, 1)` and a black `DrawRect(0.5, 0.5,
  2, 2)`), the color target black and the material target (0, 102, 255). Per stamp:
  `DrawSprite(dict, id, x, y, w, h, rot, A, 0, 0, 255)` into the shape (alpha in the red channel),
  `DrawRect` in the stamp's color into the color target, and for gold stamps `DrawRect(..., 255,
  130, 255, 255)` into the material target.
- Dictionaries: stamps 0-9 `elements_stamps_text_<lang>`, 10-11 its `_tu`, icons
  `elements_stamps_icons(_tu)`. The gold price icon is the `GOLD` stamp.
- When (SH 25899): SOLDOUT (flag `1 << 20` and no stock), OWNED (owned or maxed), NEW (tag
  `CI_TAG_ITEM_NEW`, cleared when focus leaves), LOCK and the rank locks, COMINGSOON /
  LIMITEDSTOCK / OUTOFSTOCK (tags), GOLD / HORSE_GOLD, SALE / BESTVALUE (price modifiers), OPTIONS
  (a style item with options). BEST VALUE and LIMITED STOCK share a spot.

## Sheets and turns

The top sheet is layers 0/1, the bottom sheet 2/3, each a left and right page.

- **Shift** (SH 5420, `(page, top, setFocus, addLayout, init)`): set up both pages of the spread
  on that sheet; with `addLayout`, remove its two layers (1, 0 or 3, 2) and insert the new pages.
  `D612(top)` (SH 5725) then focuses the **other** sheet: at rest the bottom sheet is the one shown.
- **A turn** (book states 9-11): shift the target spread into the anim's sheet, play the anim, and
  once it passes its safezone release the other sheet and mirror the same spread into it, so both
  sheets show the same spread at rest. Handheld backward turns play at once and shift only when
  `prev_page` / `PREV_CHAPTER` fires.
- **Which turn** (SH 2736; only in states 8, 12 and 13; category and image pages are skipped;
  within one spread only focus moves):

| Direction | When | Anim |
| --- | --- | --- |
| Forward | from page < 2 | 2 INDEX_TO_SECTION |
| Forward | more than one spread | 6 TURN_RIGHT_SECTION |
| Forward | otherwise | 4 TURN_RIGHT |
| Backward | to page < 2 | 3 SECTION_TO_INDEX |
| Backward | more than one spread | 7 TURN_LEFT_SECTION |
| Backward | otherwise | 5 TURN_LEFT |

- **Open** (SH 10921): from READY only; anim 1 OPEN_TO_SECTION past page 0, else 0 OPEN; then
  `N_0x1a9f09ab458d49c6(true)` and `RemoveDecalsInRange(book, 2.0)`. The handheld opens at the
  requested item's page, else page 0. **Close** (SH 2878): from BASE with no anim; anim 8 on pages
  0-1, else 9; plays `BACK`.
- Backward turns and section jumps flicker once, as in the game's own online catalog (in-game).

## Book states

`CATALOG_BOOK_UPDATE` (SH 2406). Every frame it clears the turn timer after 7000 ms, updates the
item panel, draws the stamps and updates the gold and coupon prompts; in states 5-16 it sets the
control context `SHOPCATALOGUE` and `SetMouseCursorThisFrame`.

| # | State | What happens |
| --- | --- | --- |
| 0 | INIT | `SetScriptGfxDrawOrder(4)`; remake `DynamicCatalogItems` and the list; the panel container |
| 1-2 | REQUEST, STREAM | Load the assets |
| 3-4 | START, READY | Idle; a release flag releases everything and goes to 0 |
| 5 | INTO_OPEN | Shift the first spread into both sheets, then play the open anim (counter: only when animated) |
| 6 | OPENING | Once the anim passes its safezone: focus the top sheet |
| 7-8 | OUTOF_OPEN, BASE | Navigation and input |
| 9-11 | INTO_PAGE_TURN, PAGE_TURNING, OUTOF_PAGE_TURN | See [Sheets and turns](#sheets-and-turns); back to 8, or to 13 when a prompt started the turn |
| 12-14 | INTO_PROMPT, HANDLING_PROMPT, OUTOF_PROMPT | Wait until the shop consumes the event |
| 15-17 | INTO_CLOSE, CLOSING, OUTOF_CLOSE | Close anim; release the pages, clear focus and the stamp file |
| 18 | SHUTDOWN | |

The handheld shuts the book down (`CATALOG_BOOK_SHUTDOWN`, SH 5205) once state >= 8 and
`IsPedRunningInspectionTask` is false.

### Handheld anims

The inventory item `KIT_HANDHELD_CATALOG` starts the item-use task; the script never does, and
enables or disables the item with `InventoryEnableItem` / `InventoryDisableItem`. Anims are played
with `SetItemInteractionState(ped, state, 0.25)` and are playing while
`GetItemInteractionState(ped)` is that state. Every anim uses the anim event `turn_end`
(`0xC95271F6`) as safezone and end; the event handler script passes the ped's anim events on.

| # | Anim | Interaction state |
| --- | --- | --- |
| 0 | OPEN | `MP_CATALOGUE_UNHOLSTER_S1` (not played: the item use unholsters) |
| 1 | OPEN_TO_SECTION | `MP_CATALOGUE_UNHOLSTER_S2` (not played) |
| 2 | INDEX_TO_SECTION | `MP_CATALOGUE_SECT_NEXT_S1_TO_S2` |
| 3 | SECTION_TO_INDEX | `MP_CATALOGUE_SECT_PREV_S2_TO_S1` |
| 4 | TURN_RIGHT | `MP_CATALOGUE_PAGE_NEXT_S2` |
| 5 | TURN_LEFT | `MP_CATALOGUE_PAGE_PREV_S2` |
| 6 | TURN_RIGHT_SECTION | `MP_CATALOGUE_SECT_NEXT_S1_TO_S2` |
| 7 | TURN_LEFT_SECTION | `MP_CATALOGUE_SECT_PREV_S2_TO_S1` |
| 8 | CLOSE | `MP_CATALOGUE_HOLSTER_S1` |
| 9 | CLOSE_FROM_SECTION | `MP_CATALOGUE_HOLSTER_S2` |

Other anim events: `next_page` `0xA3FD6E28`, `prev_page` `0xAA0E2DAD`, `next_sect`
`0x2189E2BA`, `prev_sect` `0xB3F49CC6`, `PREV_CHAPTER` `0xB1FEF421`, and `0x1844FF11`, which
asks for `ResetObjectVelocity` on the book. On the handheld the ped blackboard bools
`MP_CATALOGUE_BLOCK_PAGE_PREV` / `_NEXT` are always true; pages turn only by script.

### Handheld session

Around the book (`HANDHELD_HANDLE_CONTEXT`, SH 1727): every frame `INPUT_OPEN_SATCHEL_MENU` off and
the context `HANDHELDCATALOGUE`; on open, weapons hidden, crouch cleared, feed channels 1 and 3
cleared, `HUD_CTX_IN_CATALOGUE_SHOP_MENU`, the lightrig `lightrig@player_journal` (`plMain`)
attached to the ped; while open, cinematic mode and the radar off; on close, the radar back and
`QUIT` (`HUD_SHOP_SOUNDSET`).

## Input

### Prompts

The book's use contexts (SH 3205):

| Ctx | Label | Control | Mode |
| --- | --- | --- | --- |
| 0 / 1 | `SHOP_PREV_PAGE` / `SHOP_NEXT_PAGE` | `INPUT_GAME_MENU_TAB_LEFT` / `_RIGHT` | 2 |
| 2 | `SHOP_PAGES` | both, display only | |
| 3 | `IB_SELECT` | `INPUT_GAME_MENU_ACCEPT` | 0 |
| 4 | `SHOP_BUY` | `INPUT_GAME_MENU_ACCEPT` | 5, `LONG_TIMED_EVENT` |
| 5 | `IB_BACK` | `INPUT_GAME_MENU_CANCEL` | 2 |
| 6 | `SHOP_INDEX` / `SHOP_CLOSE` / `SHOP_INDEX_CLOSING` | `INPUT_GAME_MENU_CANCEL` | 5 |
| 7 | `SHOP_VIEW` | `INPUT_GAME_MENU_EXTRA_OPTION` | 0 |
| 8 | `SHOP_ZOOM` (counter) | `INPUT_INSPECT_ZOOM` | 3 |
| 9 | `SHOP_READ` | `INPUT_GAME_MENU_OPTION` | 0 |

Modes: 0 plain, 2 standard mode, 3 hold indefinitely, 5 standardized hold. Priority 2 for the turn
prompts, 3 for the rest; attributes 13, 10 and 14 on all. The handheld puts them in group
`0x4E18FD04`; the counter uses no group. In-game:

- Make prompts in the game's order (transport mode and attribute 18 before registering, the other
  attributes after), or a hold prompt only looks held while pressed.
- In the handheld group only the first prompt registered on a control shows: one turn prompt (made
  again when the ways the book can turn change) instead of three, and one Accept prompt that reads
  Select and turns into Buy while held (500 ms), as Back turns into "Closing...". A tap selects.
- Buy without attributes 19 and 20 looks held before it is pressed.
- Every prompt hides during a turn except the game's own Zoom prompt on the handheld.

### Navigation

`BASE` navigation (SH 5796):

- **Index:** Select or a click (`PointerIsLeftButtonJustReleased`) on a row turns to its section
  (`SELECT` sound); a row with no target closes the book.
- **TAB:** a tap (under 500 ms) turns a spread; a hold jumps to the previous or next menu's first
  page. Previous needs page >= 2. Previous Page shows only past the index and Next Page only before
  the last spread.
- **Back:** a tap (under 250 ms) goes to the index from a section, closes from pages 0-1; a hold
  reads "Closing..." and closes when the meter fills. The label is `SHOP_CLOSE` on pages 0-1, else
  `SHOP_INDEX`.
- **View** toggles the item panel; **Read** opens the translation overlay.
- **Focus** (SH 13664) moves with the menu directions and sticks, unless Accept, Option, Extra
  Option or Cancel is held. Each page type has a navigation graph; a move can cross to the other
  page (`NAV_LEFT` / `NAV_RIGHT`), wrap a column, or fail (`NAV_ERROR`).
- **A refused Select** (locked, rank too low, too poor, maxed out): the disabled prompt holds its
  control, so the game reads it with `IsDisabledControlJustPressed` (SH 27744) and plays
  `LOCKED`, `UNAFFORDABLE` or `MAXED_OUT` with a `SHOP_H_*` help text. A locked or rank-locked item
  can't be chosen.

### Mouse

The UI writes `Hovered` on rows and items when the pointer is over them; the script reads it
(index rows on the right page, then the item pages, left first), focuses the hovered element when
it changes or the pointer moves, and sets `SetMouseCursorStyle(11)` (hand) while hovering. Style 12
(a dimmed hand, from femga's list) marks items that can't be chosen (in-game). The pointer shows
every frame in book states 5-16, whatever the input.

In-game the hover map works out as `y = offset + scale * v` (v from 0 at the top of a page to 1 at
its bottom) over the page list, with the top sheet's layers at y 0 to 0.5 and the bottom sheet's at
0.5 to 1. The game's values for item pages (scale -0.5, offset 0.75) put a page's rows on both
sheets' copies, so each sheet needs its own copy of a page's entry, and v2 writes 0.5 / 0.5 (the
game's index values) for every page and reads only the bottom sheet's copy. Then each row and item
hovers only under the pointer.

The camera does not follow the mouse (the game's script has no code for it); holding and moving the
mouse changes the selection instead.

### Read

The translation overlay (SH 13807, 5863). Ctx 9 is on for real items and header items on item
pages, off on the index, image pages, adverts and while Back is held. On Option it builds
`Translate.Catalogue` and calls `LaunchUiappByHashWithEntry(TRANSLATION_OVERLAY, CATALOGUE)` with
the `READ` sound. While the overlay runs every book prompt is off, `HUD_CTX_TRANSLATE_OVERLAY` is on,
the panel hides and the book ignores Back; the overlay closes on its own Back.

| Row | When | `style` | `text` | Divider |
| --- | --- | --- | --- | --- |
| `textField0` | has a brand | 1 | the brand (string) | |
| `textField1` | has a name | 0 | the name (label) | yes |
| `textField2` | not a header item | 1 | the price (string: `CASH_STRING`, or `SHOP_GOLD_PRICE_READ`) | yes |
| `textField3`-`24` | always | 2 | the `CATALOGUEDESC` lines (labels, 0 past the last) | |

Write the game's own key for each line: copying its text into a new text entry cuts it at 1,023
bytes (in-game).

### Sounds

All in `HUD_SHOP_SOUNDSET`; navigation sounds take a sound id each (a ring of 24).
`NAV_UP` / `_DOWN` / `_LEFT` / `_RIGHT` for focus moves (left and right also for a focus-only turn),
`NAV_ERROR` when there is nothing there, `SELECT` on an index row, `INFO` / `INFO_HIDE` for View,
`READ`, `BACK` on close, `QUIT` when the handheld session ends, `PURCHASE` (or the item's own sound)
after buying, and the refusals above. Page turns play nothing from script.

## The item panel

A second flow: `UiflowblockRequest(SHOP_BROWSING_MAIN_FLOW)`, entered at
`catalog_weapon_inspection` or `catalog_item_inspection`, with state machine `0xA872702B` (SH
4865). It reads `DynamicCatalogItems.CatalogItemInspection`:

| Field | Type | Shows |
| --- | --- | --- |
| `isVisible` | bool | The panel |
| `itemLabel` | label hash | The name |
| `itemDescription` | string | The inventory description (`InventoryGetInventoryItemDescriptionHash`) |
| `ammoVisible`, `ammoCurrent`, `ammoMax`, `ammoTextureDictionary`, `ammoTexture` | | The ammo count and icon (item panel) |
| `mailVisible`, `mailCurrent` | | A mail count |
| `effects` | native entry | `InventoryAddCatalogItemInspectionEffectsEntry` + `InventoryApplyItemEffectToStatsEntry`; the same effect names as the shop's [RPG effects](ui-reference.md#rpg-effects) |
| `stats.<s>` / `compareStats.<s>` | native entries | Weapon panel: `damage`, `range`, `fireRate`, `reloadTime`, `accuracy`; each meter's `Value` is `compareStats`, its `TargetValue` `stats` |
| price fields | | The shop's [price footer](ui-reference.md#price) (`purchasePrice` the base price, `purchaseModifiedPrice` the discounted one) |

- The panel shows by itself on item pages every frame in BASE, unless View hid it or Read's
  overlay is open (SH 13120). On a focus change the script rewrites the data in place; for adverts,
  weapons, clothing, horse gear, section headers and `CI_TAG_DISABLE_INFO_BOX` items it releases
  the flow, which then shows no panel in the handheld book.
- In-game: ints 0..100 in the weapon meters draw gray textured bars at the right lengths. The ammo
  count and the effect icons share one row, so an item shows one or the other.

## Buying

- Hold-to-buy (SH 13262) applies when gold is chosen, the price is $100 or more and affordable, the
  item is gold or tokens, or the quantity is over 1. Then Buy (ctx 4) shows, Select only with a
  quantity, and a full hold buys the most the player can (event 3); otherwise Select or a click
  buys one (event 2).
- Book events: 0 none, 1 view, 2 select, 3 hold, 4 coupon, 5 closed. The shop consumes them in
  state 13.
- The handheld buys through `PURCHASE_HANDHELD_ITEM` and shows a toast after the book closes
  (`SHOP_CATALOGUE_PURCHASE`, "Items sent to the Post Office.", 8 s). Stamps redraw every frame,
  so OWNED and SOLDOUT follow by themselves.

## Closing

- **Handheld** (`SHOP_SHOULD_HANDHELD_CLOSE`, SH 3900): damage, thread exit or the handheld not
  ready; the shop locked; a cutscene, transition or matchmaking; the player menu; a collision while
  open.
- **Can't open** (SH 24814): dead or hogtied, entering transport or on a train, already inspecting,
  carrying, ransacking, in a scenario (kneeling and chairs are fine), a minigame or job, water 1 m
  deep, falling, climbing, sliding or swimming, an animal interaction, the pause menu.
- **In game** (closing 1): the handheld book keeps the player from walking (S does nothing), so
  the player can't walk into deeper water with it open (CL23). The game puts the handheld book
  away by itself when the player catches fire (CL12; the core now closes that with `damage`),
  starts swimming (CL45) or is teleported by the admin menu (CL46, with `fade` off: its
  `SetEntityCoords` or its fade); with the matching interrupt off it closes as `player`. Waist-deep water lets it open, chest-deep
  (1 m) refuses it (CL29).
- **Cleanup** (`SHOP_CATALOG_CLEANUP`, SH 11035, SG 3238): delete the view object and the scene
  (`ReleaseAnimScenePlayList` for every playlist), the lightrig and the timecycle modifier, the
  three stamp targets, the camera; weapons visible again; close the translation overlay; stop the
  audio sceneset `shop_scenes`; shut the book down.

## The counter

### Setup

- **The book** is a world prop placed by the shopkeeper's scenario point
  (`GetPropForScenarioPoint(point, "mp001_s_mp_catalogue01x_noanim_PH_R_HAND")`, SG 3195). The game
  hides it and spawns the store book (`MP001_S_MP_CATALOGUE01X_STORE`) at its place for the scene.
  Position and heading per shop come from the shop's authored data (`vPos`, `fHeading`).
- **Anim scenes** (SG 7266): the book scene `script@ambient@shop@CATALOG_PLAYER` (male) or
  `mp_shop@female@CATALOG_PLAYER`, entities `player`, `CATALOG`, `SHOPKEEPER` and the weapon
  (`PISTOL_2`, `RIFLE_1` or `BOW`); the lightrig `lightrig@catalogue_generic` at the book's offset
  (-0.12, 0.172, 1.0), not attached, with the timecycle `INT_Catalogue_Exposure`.
- **Placing the scene** (SG 7358): the origin is the book's x and y with the shop's z (the floor
  under the book), at the book's rotation; at book height the player floats (in-game).
- **Starting** (SG 4985): player control off, radar hidden, weapons away and the player unarmed;
  the player's position and camera cached. The player goes to the scene's start
  (`GetAnimSceneEntityLocationData` with the open playlist) and enters with `TaskEnterAnimScene(ped,
  scene, "player", playlist, 1.48, true, 0, 20000, -1.0)`; the open anim is the player's, and the
  shopkeeper joins once the book is open. The game doesn't teleport the player back on exit.
  Passing a 64-byte blob to `GetAnimSceneEntityLocationData` crashed the game; walking in avoids it.
- Audio sceneset `catalogue` / `shop_scenes`, `HUD_CTX_IN_CATALOGUE_SHOP_MENU`, the hat hidden
  (`MPC_HIDE_ACTION_HAT`), the anim scene bool `CAM_BOOL` true (false again in CLOSING at phase
  0.69).

### Playlists

Registered per book anim (SG 7517); "next" uses the `*_L1` playlists (the page flips left):

| Slot | Playlist | Base section | Safezone |
| --- | --- | --- | --- |
| 0 OPEN | `PBL_ENTER` | `BASE_INDEX` | 0.26 |
| 1 OPEN_TO_SECTION | `PBL_ENTER_SECTION` | `BASE_SECTION_R1` | 0.26 |
| 2 INDEX_TO_SECTION | `PBL_INDEX_2_SECTION` | `BASE_SECTION_R1` | 0.26 |
| 3 SECTION_TO_INDEX | `PBL_SECTION_2_INDEX` | `BASE_INDEX` | 0.26 |
| 4 TURN_RIGHT | `PBL_FLIP_L1` | `BASE_SECTION_L1` | 0.10 |
| 5 TURN_LEFT | `PBL_FLIP_R1` | `BASE_SECTION_R1` | 0.10 |
| 6 TURN_RIGHT_SECTION | `PBL_SECTIONJUMP_L1` | `BASE_SECTION_L1` | 0.25 |
| 7 TURN_LEFT_SECTION | `PBL_SECTIONJUMP_R1` | `BASE_SECTION_R1` | 0.25 |
| 8 CLOSE | `PBL_EXIT_INDEX` | | 0.70 |
| 9 CLOSE_FROM_SECTION | `PBL_EXIT_SECTION` | | 0.70 |

- Play with `SetAnimScenePlayList(scene, playlist, true)` (`TaskEnterAnimScene` for the open
  slots when the scene isn't running, `StartAnimScene` otherwise). A playlist is playing while its
  phase is active and the scene is not in its base section; the safezone is passed once the
  scene's phase is past it. The sheets shift on the safezone only (no anim events).
- In-game: a playlist unloads once played and the scene ignores unloaded ones, so request it again
  after each `SetAnimScenePlayList`, as the game does; a playlist set mid-transition waits.
- During INTO_PAGE_TURN the stamps' y flips by 0.5 when the scene is in `BASE_SECTION_R1` with
  anim 5 or 7, or `BASE_SECTION_L1` with 4 or 6 (SG 31849): on the first frame of a turn the
  sheets have changed while the scene still shows the book at rest.
- Weapon view playlists: `PBL_{BUY,SELL}_{RIFLE,PISTOL,BOW}_VIEW_{ENTER,EXIT}`,
  `PBL_BUY_PISTOL_VIEW_SWITCH2RIFLE`, `PBL_BUY_RIFLE_VIEW_SWITCH2PISTOL`,
  `PBL_BUY_RIFLE_VIEW_FLIP_OVER_{ENTER,EXIT}`.

### Camera

A scripted camera (`DEFAULT_SCRIPTED_CAMERA`, focus distance 0.4, `RenderScriptCams` with a
3000 ms blend), every frame `SET_CAM_PARAMS` at an offset from the book (base (0.1336, -0.222,
0.4709), rotation the book's plus (-84.85, 0, 0), FOV 44) with `HAND_SHAKE` 0.1 while not zooming
(SG 6951). In BASE the x offset follows the page (-0.12 left, about +0.1 right) and the focused
item; Zoom (`INPUT_INSPECT_ZOOM`) eases the FOV to 17.5; the look controls pan it.

In-game: rotation order 0, and 2 only while customizing a weapon (`SG` 7215), or the stick rolls
the view. v2 zooms to FOV 21 (`Config.counterCamera`; the game's 17.5 felt too close) and eases the
camera back to the book after the weapon view.

### Weapon view

View on a weapon at the counter (SG 7601-8652) lays it on the counter:

1. Load the weapon asset, model and components; `CreateWeaponObject` (scale 2 if smaller), bind it
   as `PISTOL_2`, `RIFLE_1` (two-handed or sawed-off) or `BOW`, apply the equipped components
   (`GiveWeaponComponentToEntity`), and play `PBL_BUY_*_VIEW_ENTER`. Freeze the weapon after handing
   it to the scene, not before.
2. Prompts: Buy (held), "Catalogue" (back to the book), Next / Previous Item, View, Read, Zoom.
   Swapping deletes the object and makes the next one at a fixed place on the counter, no anim:

| Kind | Offset | Rotation |
| --- | --- | --- |
| bow | (0.12, 0.25, 0.02) | (88.31, -1.07, -93.6) |
| rifle | (0.2551, 0.1988, 0.0092) | (83.50, 9.59, -189.27) |
| pistol | (0.198, 0.2005, 0.0066) | (82.79, 30.64, -211.84) |

3. Back plays `PBL_BUY_*_VIEW_EXIT`, deletes the object and makes the book's prompts again.

The lift and lay-down anims are the shopkeeper's; without one the item lies where the game lays a
swapped-in item. Each weapon gets its camera offset, rotation and FOV per weapon type and menu
(`SHOP_CATALOG_GET_CAMERA_DATA_FOR_ITEM`, SG 15683). The game steps through weapons only; laying
other items (ammo, with its satchel box model) is v2's own. The game also moves the camera to
another room (a fitting room) for some menus; v2 doesn't.

### Counter differences

- No prompt group: counter prompts must not join `0x4E18FD04`, or none show (in-game).
- The control context is `SHOPCATALOGUE` only (not `HANDHELDCATALOGUE`).
- No `IsPedRunningInspectionTask` shutdown and no `SetItemInteractionState`.
- Exit (SG 12247) on a mission, a transition, the shop's exit or the book closed; the shop waits
  for the book to reach state 17 (right after the exit safezone), then cleans up.
