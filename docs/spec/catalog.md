# native-catalog

> Moved: the catalog book is its own suite resource, `native-catalog`, with the global
> `NativeCatalog` (`NativeCatalog.Create`, `NativeCatalog.Get`, `NativeCatalog.AddEventHandler` with
> events `open`, `close`, ... instead of `catalogOpen`, ...) and its own config, debug convar
> (`native_catalog_debug`) and docs section. `NativeCatalog.GetItemPictures` replaces the item
> database's `catalogImages`. Items that open or customize with shop menus need `native-shop`.
> The rest of this spec still describes the book.

Status: **built**. Senexis's decisions C1-C14 are collected in [Decisions](#decisions) and marked
(Cn) where they apply. Built on the [catalog notes](../notes/catalog.md) and on Senexis's prototype
in `RedM-Native-Catalog` (reference only: nothing carries over but natives and game names). Tested
in game ([in-game-results.md](../notes/in-game-results.md)).

The catalog is the game's other shop UI: the Wheeler, Rawson & Co. book, read in the hand
(handheld catalog, `KIT_HANDHELD_CATALOG`) or lying on a shop counter (countertop catalog). It is
a separate UI app from the shop menu (`catalog/catalog_preloader_flow`), drawn onto the book prop
through a render target, with its own page templates, its own animations and its own input.

## Contents

1. [At a glance](#at-a-glance)
2. [Concepts](#concepts)
3. [The catalog definition](#the-catalog-definition)
4. [Sections](#sections)
5. [Layouts (page templates)](#layouts-page-templates)
6. [Items](#items)
7. [Opening and closing](#opening-and-closing)
8. [Reading the book: input](#reading-the-book-input)
9. [Prompts and handlers](#prompts-and-handlers)
10. [The item panel (View)](#the-item-panel-view)
11. [Stamps](#stamps)
12. [Live updates and events](#live-updates-and-events)
13. [Core design](#core-design)
14. [Decisions](#decisions)

## At a glance

```lua
-- fxmanifest.lua: the same import as for shop menus
client_script "@native-shop/client/api.lua"
```

```lua
local book = NativeShop.CreateCatalog({
    id = "wheeler",
    title = "Wheeler, Rawson & Co.",
    sections = {
        {
            id = "provisions",
            label = "Provisions",
            image = { "catalog_interior", "header_provisions" }, -- the section's title page
            layout = "grid4",
            items = {
                {
                    id = "beans",
                    label = "Canned Beans",
                    brand = "Bailey's",
                    description = "Restores a little health.",
                    image = { "inventory_items_mp", "consumable_baked_beans" },
                    price = { cash = 0.75, was = 1 },
                },
                { itemDatabase = "CONSUMABLE_APPLE", price = { cash = 0.25 } },
            },
        },
        {
            id = "rifles",
            label = "Rifles",
            pages = {
                {
                    layout = "single1",
                    item = { label = "Springfield Rifle", price = { cash = 156 }, stats = { { label = "Damage", value = 70 } } },
                },
            },
        },
    },
    onSelect = function(e)
        TriggerServerEvent("store:buy", e.item.id)
    end,
})

RegisterCommand("catalog", function()
    book:Open({ mode = "handheld" })
end)
```

## Concepts

| Word | Meaning |
| --- | --- |
| **Catalog** | One book: an index page, then its sections. One catalog can be open at a time on a client, and never together with a shop menu. |
| **Section** | A chapter: one row on the index page, an optional title page (the game's category page) and the pages of its items. Holding a page-turn prompt jumps between sections. |
| **Page** | One side of the book, drawn with one [layout](#layouts-page-templates) (the game's page template). |
| **Spread** | The two pages on screen, left and right. Page turns go a spread at a time. |
| **Item** | One entry on a page: a grid cell, or the whole page on single-item layouts. |
| **Mode** | `"handheld"` (the player holds the book) or `"counter"` (the book lies on a counter). Same content, different animations, camera and opening. |

Handles, ids, owners, handler threads and the `"resource:id"` form work as for [menus](api.md#using-the-api).

## The catalog definition

```lua
local book = NativeShop.CreateCatalog({
    id = "wheeler",             -- optional, auto when missing; scoped to your resource
    title = "Wheeler, Rawson & Co.", -- the header on every page; default the game's CAT_HEADER
    indexTitle = "Table of Contents", -- the index page's title; default the game's CAT_TABLE_CONTENTS
    cover = { dict, texture },  -- the first page; default the game's catalog cover
    sections = { ... },
    prompts = { ... },          -- see Prompts
    handheld = true,            -- opens when the player uses the game's catalog item, see Opening
    -- handlers, all optional
    onOpen = fn, onClose = fn, onTurn = fn, onFocus = fn,
    onSelect = fn, onBuy = fn, onView = fn, onPrompt = fn,
})
```

| Method | What it does |
| --- | --- |
| `book:Open(opts?)` | Opens the book. `ok, err` as `NativeShop.Open` (`"busy"` while a shop or catalog is open). `opts.interrupts` turns checks on or off over `NativeLib.GetInterrupts()`, or `false` for none (see the shop's open option). |
| `book:Close()` | Closes it with its closing animation. |
| `book:TurnTo(target)` | Turns to a section id, an item id or a page number. |
| `book:Set(key, value)`, `book:Update(patch)`, `book:Get(key)` | As for menus (`SetTitle`, ...). |
| `book:GetSection(id)` | The handle of a section (sub-sections too), with `Set`, `Update` and `Get` as items have; any change lays the book out again, on the same item. |
| `book:GetItem(id)` | The handle of an item, in whichever section. |
| `book:IsOpen()` | Whether it is on screen. |
| `book:Remove()` | Deletes it; closes it if it is open. |

`NativeShop.GetCatalog(id)` gives the handle of an existing catalog, by its id (or
`"resource:id"`) or its handle, and nil when there is no such catalog.

## Sections

```lua
{
    id = "provisions",
    label = "Provisions",            -- its index row and the header of its pages ("Title - Provisions")
    image = { dict, texture },        -- optional title page before its items (the game's category page)
    advert = { dict, texture },       -- a non-full title: this picture as the advert of its first page (C12), and of its other advert slots
    layout = "grid4",                 -- how its items fill pages, see below
    items = { ... },                  -- items laid out by layout
    pages = { ... },                  -- or: pages laid out by hand
    sections = { ... },               -- or: sub-sections, listed on a sub-index of its own (C11)
    visible = true,
}
```

**How content becomes pages.** The game builds pages from its shop menus by itself. Here there
are two ways, which can mix across sections:

- **`items` + `layout`**: the core fills pages of that layout with the items, in order: 4 per
  `grid4` page, 2 per `grid3` or `grid3b` page, 1 per single-item page. Items never go in an
  advert slot: it shows the section's `advert`, else the game's cover (`catalog_interior` /
  `Interior_Cover`). `layout` may also be a list that repeats,
  as the game's catalog does (`{ "grid3", "grid4", "grid4" }`). The default layout is `grid4`.
- **`pages`**: each page names its layout and its items (`items = {...}` for grids, `item = {...}`
  for single-item layouts, `advert = image` for the advert cell, default the game's cover), for
  full control. The items fill the item slots in order and skip the advert slot.

Page numbers are worked out by the core, as the game lays out its own book
(`_CATALOG_BOOK_SEARCH_PAGE_DATA`): the first spread is the cover (left, the catalog's `cover`
image, default the game's `catalog_interior` / `Interior_Cover`) and the index (right). Then each
section's title page and its pages follow. A section with a title page starts on a new spread, so
the title page is always a left page (C12); an odd page before it, and an odd last page, are
filled with the game's blank note page (`DEFAULT_NOTE_PAGE`). A section without `image` has no
title page and its pages simply follow.

**Non-full title (C12).** A section with `advert` (and `items`) opens with the game's 1 by 2 grid
page (`grid3`): its first two items on top and the `advert` picture in the wide cell below. The
picture takes no focus. The rest of its items follow on its `layout`. This page does not start a
spread. A section can have both `image` and `advert`. Every item page's header names its section
("Title - Provisions").

**Sub-sections (C11, C13).** A section with `sections` (instead of `items` or `pages`) gets a
spread of its own, as the game gives a menu with child menus: its title page on the left
(`image`, else the game's cover picture) and a sub-index on the right, headed
"Title - Clothing". Its sub-sections follow, each as a section above (title page, pages). One
level: a sub-section cannot have sections of its own.

**The index pages** are built by the core; there is no API for their rows. The main index lists
the visible top-level sections, a sub-index its section's visible sub-sections, at most 16 each
(two columns past 8, as the game does). Selecting a row turns to that section: a section with
sub-sections to its sub-index, any other to its title page or first page.

Back (tap) goes up one level, as in the game: from a sub-section's page to its sub-index, from a
sub-index or a top-level section's page to the main index, and from the main index it closes.
A held page turn jumps to the next or previous section in book order, sub-sections included
(Clothing, Hats, Shirts, Food).

## Layouts (page templates)

| Layout | Game template | Items | Item slots show |
| --- | --- | --- | --- |
| `grid3` | `three_items_type_1` | 2 items on top, the page's advert below | grid fields |
| `grid3b` | `three_items_type_2` | the page's advert on top, 2 items below | grid fields |
| `grid4` | `four_items` | 4 items, 2 by 2 | grid fields |
| `single1` .. `single5` | `template_type_1` .. `_5` | 1 item, full page; the five differ in art layout | single fields, stats |
| `single` | one of `template_type_1` .. `_5`, `horse_template_1` | 1 item, full page: the first of `single1` .. `single5` and `horse` the game draws the item for (its `itemDatabase` pictures), else `single1` | single fields, stats |
| `horse` | `horse_template_1` | 1 item, full page | single fields, stats, subtitle, tokens |

A single-item page with an `itemDatabase` item takes the template the item's full-page picture is
drawn for, whichever single layout it names: each picture leaves room for its own template's text.
| `image` | `image_page` | 1 picture, full page; an item can sit on it (an advert) | picture, name |

The game's 9-item grid (`nine_items`) is left out (Senexis, 2026-10-19): the game cut it, its
hover highlight sits off center, and the stamp positions file has no layout for it.

Left out: `bundle_template` (no flow both streams it and lists it, [notes](../notes/catalog.md#entries-and-templates)), the game's empty
and 1-item page types (no template).

**Grid fields** (`generic_grid_item`): `image` or `advert`, `brand` (small line above the name),
`label`, `description`, `price` (one line formatted by the game's `CASH_STRING`, "$1.25" or "25¢" below a dollar, with its `label` beside it), `was` (the old
price line, "WAS $1.00"), `tokens`, `rank`.

**Single fields** (`template_type_*`, `horse`): `image`, `label`, `price` (big dollars and cents),
`was`, `rank`, `stats` (up to 6 bars). `horse` adds `subtitle` and `tokens`. There is no
description, brand or price label on single pages: the [item panel](#the-item-panel-view) shows
the description.

## Items

```lua
{
    id = "beans",
    label = "Canned Beans",
    brand = "Bailey's",                -- grid only
    subtitle = "Kentucky Saddler",     -- horse layout only
    description = "Restores a little health.", -- grid cell and item panel
    image = { "inventory_items_mp", "consumable_baked_beans" },
    advert = { "catalog_interior", "advert_1" }, -- image pages: draws a full-page picture instead of the item
    price = { cash = 0.75, was = 1, tokens = 2, label = "Price", rank = 5, text = "Sold Out" },
    stats = { { label = "Damage", value = 70, potential = 85 } }, -- single pages, up to 6
    owned = true, new = "unseen", locked = true, -- stamps of their own; see Stamps
    stamps = { "sale", "limitedstock" }, -- see Stamps
    enabled = true,                    -- false: Select and Buy do nothing, the pointer shows a dimmed hand; default false for a locked or rank-locked item
    itemDatabase = "CONSUMABLE_APPLE", -- fills label, description, image, price as for menus
    opens = hatsMenu,                  -- Select opens this shop menu (C10), see below
    weapon = "WEAPON_RIFLE_SPRINGFIELD", -- counter only: View lays this weapon on the counter (C14)
    components = { ... },              -- weapon component names or hashes on that weapon
    weaponView = false,                -- or on a section or the catalog: View only toggles the panel
    customize = sightsMenu,            -- counter only: Select lifts the weapon & opens this menu over it
    model = "P_AMMOBOX01X",            -- counter only: View lays this model on the counter (else the itemDatabase key's)
    camera = { x, y, z, rx, ry, rz, fov }, -- counter only: the camera on the item, from the book
    data = { ... },
    prompts = { ... },
    onSelect = fn, onBuy = fn, onView = fn, onFocus = fn, onBlur = fn, onPrompt = fn, onCustomize = fn,
}
```

- **Price**: `cash` in dollars or `gold` in bars, as for menus. On grid cells the core writes the
  formatted price (`$12.50`); on single pages dollars and two-digit cents. `was` shows as the
  game's "WAS ~1$~" line (a text, not struck through); `text` replaces the amount. `tokens` show
  on grid cells and the horse page only. `rank` shows the game's "RANK ~1~" line.
- **Stats**: `label` is any text, `value` 0..100 (the white bar), `potential` 0..100 (the bar
  behind it). A stat without a label is hidden. The core writes the inverted values the UI wants.
- **itemDatabase**: the same fill as menu items (label, price, weapon stats as `stats`), each key
  only where it shows, plus what the game's catalog reads for its pages (`_CATALOG_BOOK_APPLY_PAGE`):
  - `image`: the item's catalog picture for its slot. The game keeps an item's catalog
    pictures in a dictionary of their own, named by the texture of the item's texture entry whose
    dictionary is `ITEM_TEXTURES`; in it each picture is named after a layout
    (`GRID_OF_4_LAYOUT_0`, `FULLPAGE_LAYOUT_1`, ...). The pictures come in three sizes, and the
    slot decides the size (Senexis, 2026-10-20): a quarter page (`GRID_OF_4_LAYOUT_0`) in every
    grid slot of `grid3`, `grid3b` and `grid4`; a half page (`GRID_OF_3_LAYOUT_0`) in the advert
    slot of `grid3` and `grid3b`; and a full page (`FULLPAGE_LAYOUT_1` .. `6`) on a single-item
    page, drawn for its own template. The picture is the item's entry of that size, else its
    `ITEM_TEXTURES` entry; adverts fall back to `GRID_OF_4_LAYOUT_0`, the rest to `ITEM_MONEY`,
    as the game. An item with no `ITEM_TEXTURES` entry shows its inventory icon. An item with no
    picture of its slot's size shows another size, which may look stretched, so the core warns
    once per item and size.
  - `brand`: its brand label (`LABEL_TYPE_BRAND`).
  - `description` on grid cells and in Read: its catalog description (its `LABEL_TYPE_CATALOGUEDESC`
    label), else its catalog description values joined, else the description menus show. The
    item panel keeps the inventory description, as the game's panel does.
  - `label`: items the game tags `CI_TAG_ROLE_ALT_NAME` show their alternative name, as the game.
  - Read: one row per value of its catalog description (see [Read](#read-the-translation-overlay-c9)).

  With debug warnings on, opening the book logs what the game gave for each of its game items:
  the texts, labels, category, every texture entry and the grid catalog picture.
  `NativeShop.GetItemDatabase(name)` returns the same data to any resource (see the
  [API](api.md#game-items)), and `/demos item <name>` in the demos shows an item's pictures on
  screen.
- Every key has a setter and getter (`item:SetPrice(...)`), and changes show at once when the item
  is on the spread on screen.
- **opens** (C10): a menu handle or key. Select on the item opens that menu over the open book
  (Senexis, CA14), handheld or at the counter; the book takes no input and hides its prompts and
  item panel while the menu is open. While it is open the book also stops setting its control
  contexts (`SHOPCATALOGUE`, `HANDHELDCATALOGUE`) and turning Back off, which kept Select and Back
  from the menu (CA32). Back from the menu goes back to reading at the item; holding
  Back closes the book too. The item shows Select
  without an `onSelect`; `onSelect` does not run for it.

## Opening and closing

```lua
book:Open({ mode = "handheld", section = "rifles" })
book:Open({ mode = "counter", at = vector4(-324.1, 803.9, 117.9, 100.0) })
```

| Option | Default | Meaning |
| --- | --- | --- |
| `mode` | `"handheld"` | `"handheld"` or `"counter"`. |
| `section`, `item`, `page` | the index | Where the book opens; opening past the index plays the game's open-to-section animation. |
| `at` | | Counter only: where the counter book lies, a `vector4` with the heading (see below). |
| `shopkeeper` | | Counter only: the shopkeeper ped whose scenario holds the book (see below). |
| `context` | `nil` | Handed to every handler as `e.context`. |

**Handheld.** The book opens either way:
- **By API**: `book:Open()` starts the item interaction (`KIT_HANDHELD_CATALOG`) itself, as the
  prototype does; no inventory item is needed.
- **By the item**: a catalog defined with `handheld = true` opens when the player uses the game's
  catalog item from the satchel. The core sees the item interaction start (the task with
  `MP_CATALOGUE_UNHOLSTER_S1`) and opens that catalog on it. One catalog at a time holds this;
  a later one replaces it, with a warning.

The core then drives the page turns with
`SetItemInteractionState` and the book's anim events (`turn_end`, `prev_page`), as the game's
`shop_handheld` does. The book cannot open while the player is dead, hogtied or hogtying or in
combat with someone within 30 m, on a mounted gun, mounted, in a vehicle or train or getting into
one, already inspecting something, carrying something, looting (a ransack point), in a scenario
other than sitting or kneeling, in water a meter deep or more, swimming, falling, climbing, sliding
or ragdolled, caring for a horse, or spectating (the game's own checks, [notes](../notes/catalog.md#closing), in its order);
`open` then fails with `err = "blocked"`, and a handheld book tells the player why with the game's
own `SHOPS_HANDHELD_FAIL_*` text (the `HandheldFails` enum). A handheld book that opens while a
shop, card or other book is open fails with `err = "busy"` and tells the player it is not ready.
The reason names, the game's texts and their values share one table: the `HandheldFails` enum and
its `Reason` attribute (`client/enums/handheld_fails.lua`).
Checks the runtime has no native for are skipped. While shops are turned off
(`NativeShop.Disable`) it fails with `err = "disabled"`, and the catalog item is put away with the
reason shown. It closes by itself when the player takes damage (the game's damage event; a golden
core running out is not damage) or bumps into something while reading (both close with
`reason = "damage"`), when they die, get into combat or are hogtied, use a mounted gun, mount, end
up in deep water, swim, fall, climb, slide, ragdoll or start caring for a horse (`reason` names
it, as for shops), when the screen fades to black (at once, `reason = "fade"`), or when the item
interaction ends. Each of these checks can be turned off in `NativeLib.GetInterrupts()`, or per open with
the `interrupts` option (as for shops); carrying never counts for a book.

**Counter.** The game's counter shops keep a low-detail book prop on the counter (a scenario
prop). On open they spawn the detailed `MP001_S_MP_CATALOGUE01X_STORE` over it, hide the low one,
and play the anim scene `script@ambient@shop@CATALOG_PLAYER` (`mp_shop@female@CATALOG_PLAYER`
for women) with the player and the book, under a scripted camera with zoom, a lightrig and a
timecycle ([notes](../notes/catalog.md#the-counter)). Pages turn by the scene's playlists (`PBL_FLIP_L1`, ...), each with its base
section and safezone phase. The core does the same, and a turn's pages wait until the scene has
left the rest it was in, since a scene may start a playlist late. A turn starts once the scene
is at rest, the turn's playlist and the target spread's images have loaded (up to 4 s), and each
playlist is asked for again after it plays, as the game does; the scene ignores one that has
been let go:
- It enters the flow's `DEFAULT_MP_CATALOG` (its pages render to the store model) and links the
  stamps to the store model.
- The scene walks the player up to the book (`TaskEnterAnimScene`), and the exit anim leaves
  them at the counter, as in the game, with the camera heading they had. While the book is open
  the scene holds the player: moving, jumping, aiming and the camera mode are off. (Placing the
  player at the scene's start point with `GET_ANIM_SCENE_ENTITY_LOCATION_DATA` crashed the game,
  catalog test 12.)
- As in the game, the scene is set under the book on the floor (the shopkeeper's floor, or the
  player's for a book at a place), turned with the book; the scene lifts the book onto the
  counter. A book at a place has no counter under it, so once open the camera and light follow
  where the scene laid it. The counter's prompts are in no prompt group, as the game's: only the
  handheld item interaction shows the handheld book's group.
- The camera is the game's: it looks down on the book from the player's side. As in the game, it
  starts with the lightrig and timecycle once the open anim is past phase 0.27, after the walk. Holding Zoom (the
  extra Zoom prompt, `INPUT_INSPECT_ZOOM`) narrows it onto the focused item, and looking pans it
  there; unzoomed, looking tilts it a little either way. On a gamepad it eases back when the
  stick is let go.
- The lightrig `lightrig@catalogue_generic` lights the book, the timecycle
  `INT_Catalogue_Exposure` sets the exposure, and the shop's audio sceneset (`catalogue`,
  `shop_scenes`) plays.
- A turn changes the sheets once the scene passes the anim's safezone, and the book takes input
  again once the scene is back at rest. It closes once the close anim passes its safezone.
- The item panel, Read, prompts, sounds and stamps are the handheld book's.

**Where the counter book comes from (C5).** Either way works:
- **`shopkeeper = ped`**: a shopkeeper standing in the world scenario
  `WORLD_HUMAN_SHOPKEEPER_MP_CATALOG` puts the low-detail book on the counter himself. The core
  finds it from the scenario point the ped uses (`GetPropForScenarioPoint(point,
  "mp001_s_mp_catalogue01x_noanim_PH_R_HAND")`, as `shop_general` does), lays the detailed book
  over it (hidden until the open anim starts sliding the book over, then the low one hides; it
  can't move), and gives the ped to the anim scene as `SHOPKEEPER`, so he gestures as in the game.
  When the ped is not in the scenario (yet), `open` fails with `err = "no book"`. The low-detail
  book shows again when the book closes.
- **`at = vector4(x, y, z, heading)`**: the core places the detailed book there itself, with no
  shopkeeper. This is for counters without a scenario ped. The heading points away from the
  player, who reads it from its low side; the book is removed when it closes.

`open` fails with `err = "no book"` when a counter book has neither, and with `"bad mode"` for any
other mode.

Senexis's shopkeeper reference (`shopkeeps.lua.bak`, shared files only) lists the game's shops,
their ped models, positions and scenarios.

**The weapon view (C14).** At the counter, View on a weapon item does what the game's View does
on one: the weapon is made (drawn at twice its size, with the item's `components`), the scene lifts
it from the book (`PBL_BUY_PISTOL_VIEW_ENTER`, `PBL_BUY_RIFLE_VIEW_ENTER` for two-handed guns and
the sawed-off, `PBL_BUY_BOW_VIEW_ENTER`, with the weapon as the scene's `PISTOL_2`, `RIFLE_1` or
`BOW`), and the camera eases to the game's place for that weapon (`shop_general`'s camera data per
weapon, with its two-handed and one-handed defaults). Then:
- The prompts are the item's Select, Buy, View and Read, Back reads "Catalogue", and Previous
  Item and Next Item (Tab left and right) move between the weapons of the item's section in book
  order. The next weapon is made in place of the last and laid against the book where its kind
  lies, as the game swaps them; focus moves with it, and when the item is on another spread the
  book, out of the camera's view, goes there without turning. There is no Zoom, look or pointer.
- View toggles the item panel; Select, Buy and Read work as on the book.
- Back lays the weapon on screen down (`PBL_BUY_*_VIEW_EXIT` of its kind) and the book takes
  input again once the player is back at rest; holding Back, damage or `book:Close()` lay it down
  first, then close the book.

An item's weapon is its `weapon` (a name or hash), else its `itemDatabase` key when that names a
weapon (`WEAPON_*`, as the game's weapon items are named); it must be a weapon the game knows.
`weaponView = false` on the item, its section or the catalog keeps View on the panel. `onView` runs
with `e.weapon = true` when the weapon view opens. The handheld book has no weapon view, as in the
game.

**Other items on the counter.** An item that is no weapon is laid on the counter too, as the game's
swap lays them: by its `model`, else the model the item database gives its `itemDatabase` key
(`_FIND_MODEL_FOR_ITEM`). It lies where a pistol lies, with the pistol's playlists, and the camera
is the item's `camera` or the one-handed default. Previous Item and Next Item move across weapons
and these items alike. An item with neither keeps View on the panel.

**Buy on a weapon.** At the counter, Buy on a weapon item first lifts it, as the game buys from
the weapon view; `onBuy` runs once it lies on the counter. In the weapon view Buy runs at once.

**Customizing a weapon.** `customize` is a shop menu handle or key. At the counter, Select on a
weapon item with `customize` lifts the weapon (from the book or in the weapon view) and opens
that menu over the counter; the book takes no input until it closes, and `onCustomize` runs with
`e.open = true`, then `e.open = false` once it closes. While the menu is open:
- A menu item's `component` (a weapon component name or hash, or `false` for none) is put on the
  weapon while the item is focused. The menu's other components come off, and each menu the
  player has been through keeps the item it last showed (its `equipped` item when the player left
  it); the catalog item's own `components` stay on unless a menu replaces them. Submenus work the
  same way, so a menu of attachment kinds can open a menu per kind.
- The camera follows the focused attachment, as the game's counter does (`shop_general`'s camera
  data per item database slot the attachment fits, the menu's item database shop layout page and
  the weapon). The page is the menu's or item's `cameraPage` (a name or hash, the game's
  `ItemdatabaseGetShopLayoutMenuPageKey` keys), needed only where the game's camera depends on it
  (grips, wraps, engraving & bow pages); without one the slot decides.
- Zoom (`INPUT_INSPECT_ZOOM`, held) shows the whole weapon from an attachment's camera ("Zoom
  Out"); on the game's detail pages it zooms in instead ("Zoom"). Without an attachment camera
  there is no Zoom.
- Back from the menu lays the weapon down and the book takes input again; holding Back closes
  the menu and the book. Damage or `book:Close()` close both.

What the player buys is the resource's: the menu's own handlers run as for any menu, and a menu
item's `component` only changes what is shown.

`book:Close()`, the player closing it, damage or the resource stopping all close it with the
closing animation and release everything (flows, textures, render targets, scenes, prompts).

## Reading the book: input

The core does what the game does ([notes](../notes/catalog.md#input)), so players know it already:

| Input | Does |
| --- | --- |
| Tab left / right, tapped | Turns one spread back or forward. |
| Tab left / right, held over half a second | Jumps to the previous or next section. |
| Up, down, left, right (D-pad, stick) | Moves focus inside a page and across to the other page, by the game's navigation per layout. |
| Mouse | Hovering an item focuses it; clicking selects it. |
| Select (tap) | `onSelect` on the focused item; on the index page, turns to that section; at the counter, on a weapon with `customize`, opens its [customization](#opening-and-closing). |
| Select, when its prompt is a hold (`select = { hold = true }`) | `onSelect`, once the hold completes. |
| Buy (hold), when the item shows Buy | `onBuy`, once the hold completes. |
| Back, tapped | On a section page, turns to the index; on the index, closes. |
| Back, held | Closes the book ("Closing..."). |
| View | Shows or hides the [item panel](#the-item-panel-view); at the counter, on a weapon, opens the [weapon view](#opening-and-closing) (C14). |

Within one spread focus moves without a turn. Turns block input until the page is shown.

**Sounds.** The shop menu's UI app plays its own sounds; the book has none of its own, so the
core plays the game's (`HUD_SHOP_SOUNDSET`, [notes](../notes/catalog.md#sounds)) where the game's book does:

| When | Sound |
| --- | --- |
| Focus moves up, down, left or right (across pages too) | `NAV_UP`, `NAV_DOWN`, `NAV_LEFT`, `NAV_RIGHT` |
| A move with nowhere to go | `NAV_ERROR` |
| Selecting an index row, or Select or Buy on an item | `SELECT` |
| Select on an item whose Select (or Buy, without Select) is disabled | `LOCKED` for a locked or rank-locked item, `MAXED_OUT` for an owned one, else `UNAFFORDABLE` |
| View shows or hides the item panel | `INFO`, `INFO_HIDE` |
| Read | `READ` |
| The player closes the book, or the Read overlay | `BACK` |
| The book has closed | `QUIT` |

Each sound stops the one before it, so quick presses each sound. Page turns play no sound of the
script's; the turn anims have their own. A Select or Buy plays `SELECT` when pressed, before its
handler runs; what follows is the resource's (the game plays `PURCHASE` once a purchase has gone
through, which a handler can do with `PlaySoundFrontend`).

## Prompts and handlers

```lua
prompts = {
    select = "Buy",                       -- shown on items; default the game's "Select" where something happens
    buy = { label = "Buy", hold = true }, -- hold-to-buy, its own handler onBuy
    view = "View",
    back = false,
}
```

Same forms as [menu prompts](api.md#prompts): `false`, a label, or `{ label, enabled, visible, hold }`,
item prompts override their section's, which override the catalog's, key by key.

- `hold` works on `select` (on an item without Buy, which holds on the same key) and on extra
  prompts. Buy is always a hold.
- `back = false` (or `{ enabled = false }`) hides (or grays) Back on that item, section or
  catalog, and Back then does nothing there, holding it included, so a resource can offer its own
  way out. The weapon view always keeps its Back. A `back` label replaces "Index" and "Close".
- **Extra prompts** work as in menus: any other name with a `control` (`{ label, control,
  enabled, visible, hold, order }`) shows next to the book's prompts, and using it runs
  `onPrompt` (the item's, else its section's, else the catalog's) with `e.prompt`, making the
  book busy as Select does.

The page-turn and Zoom prompts are the core's. Every prompt hides while the book opens and while a
page turns, as the game's book turns its prompt contexts off in its turn state.

**Buying (C7).** The game shows a plain Select on cheap items and a held Buy on dear ones
(over $100, gold or tokens, [notes](../notes/catalog.md#buying)). The default here: `select` fires `onSelect`; a `buy` prompt
fires `onBuy` on a completed hold; both may show together, as the game shows Select for one and
Buy for the most the player can carry.

| Handler | On | When | Extra in `e` |
| --- | --- | --- | --- |
| `onSelect` | item, section, catalog | Select | |
| `onBuy` | item, section, catalog | the Buy hold completes | |
| `onView` | item, section, catalog | View | `shown` (the panel's new state), or `weapon = true` when it opens the counter's weapon view |
| `onPrompt` | item, section, catalog | an extra prompt | `prompt` |
| `onCustomize` | item, section, catalog | a customization menu opens or closes | `open` |
| `onFocus` / `onBlur` | item, section, catalog | focus moves | |
| `onTurn` | catalog | a turn ends | `page`, `section` |
| `onOpen` / `onClose` | catalog | opened / closed | `reason` on close: `"player"`, `"script"`, `"damage"`, `"fade"`, `"disabled"`, `"dead"`, `"combat"`, `"turret"`, `"mounted"`, `"water"`, `"moving"`, `"horse"`, `"stop"`, `"error"` |

`e` has `e.catalog` (the handle), `e.section` (the section's id), `e.item` (the item's handle),
`e.data` (the item's `data`), `e.page` and `e.context`. A turn that takes focus off an item runs
its `onBlur` too, and clears its `new = "unseen"` stamp. Handlers run in their own
thread, may `Wait`, and make the book busy until they return: it takes no other press meanwhile.

## The item panel (View)

Next to the book the game shows a panel for the focused item (the inspection view,
`SHOP_BROWSING_MAIN_FLOW` at `catalog_item_inspection`, or `catalog_weapon_inspection` for weapon
bars, state machine `0xA872702B`): its name, description, ammo count, the price footer, the effect
icons, or weapon bars. It shows by itself while an item is focused, not on the index, title or note
pages, and not while Read's overlay is open. View hides or shows it (C8, as the game); the choice
stays for later books, as the game keeps it. The View prompt shows on every item; `view = false`
hides it.

Keys it reads from the item (an `itemDatabase` item fills them from the game):

| Key | Panel |
| --- | --- |
| `label` | the name |
| `description` | the text under it |
| `price` | the price footer, as for menus (an item should always have a price or a `text`: the cell has no empty state): `cash` or `gold`, `was`, `tokens`, `locked`, `rank`, `dim`, `affordable`, `label`, `text` |
| `effects` | the effect icons, as for menus (`{ health = 2, stamina = { level = 1, duration = 3 } }`) |
| `weaponStats` | the weapon screen and its bars, as for menus (`power`, `range`, `accuracy`, `fireRate`, `reload`, 0..100) |
| `ammo = { current, max, image }` | the ammo count, "3 / 10" with its icon; it takes the effect icons' place, so an item with `ammo` shows no effects. `image` is its icon, such as the game's bullet `{ "ammo_types", "bullet_normal" }`; without one the count shows no icon |
| `mail` | the mailbox line (`mailVisible`, `mailCurrent`), a text such as "1 in the mailbox"; hidden without it |

The footer's rank badge (`shop_rank`) shows `itemPriceRank` and `itemPriceRankLocked`; its icon binds
`rankTexture` (`STAMP_LOCKED_RANK` by default, `price.rank = { level, texture }` swaps it for a texture of `menu_textures`, the only dictionary the badge loads), and
`rank`/`rankLocked` are written with the same values. `CompareLabel` is on
`shops/weapon_browsing_compare`, which no flow loads, so the panel leaves it out.

The panel uses the same flow and state machine as [info cards](api.md#info-cards), so while a card
shows the panel steps aside, and it comes back when the card closes.

## Read (the translation overlay, C9)

On item pages the book shows a **Read** prompt (`SHOP_READ`, `INPUT_GAME_MENU_OPTION`, a press)
for the focused item, as the game does in every language. Read opens the game's
`TRANSLATION_OVERLAY` app at its `CATALOGUE` entry, which shows the item's text as plain lines
over the book ([notes](../notes/catalog.md#read)). While it is open the book's prompts are off, Back belongs to
the overlay, and the item panel hides; the book takes over again once the overlay has closed
itself. Read does not show on the index, title, image and note pages, on adverts, or on empty
slots.

The core writes `Translate.Catalogue` from the item, numbered as the game numbers it (rows that
do not apply are left out, not moved up):

| Row | Style | Text |
| --- | --- | --- |
| `textField0` | 1 | `brand` (the game's brand label for an `itemDatabase` item) |
| `textField1` | 0 | `label`, with a divider under it |
| `textField2` | 1 | the price, as the page shows it, with a divider; none for a game item tagged `CI_TAG_ITEM_HEADER` without a price of its own |
| `textField3` .. `textField24` | 2 | the item's `read` lines; else its own `description`, one row per line (`~n~` or a newline breaks lines); else, for an `itemDatabase` item, one row per value of its catalog description (`LABEL_TYPE_CATALOGUEDESC`, as the game); else its catalog description split into lines |

| Item key | Meaning |
| --- | --- |
| `read` | `false` hides Read for this item; a list of strings replaces the description lines. |

Catalog and section `prompts.read` work as the other prompts (`false` hides it everywhere).
Untested: the overlay app's own look; the field names come from the game's script only, since
the UI files have no copy of the app.

## Stamps

The book's stamps (SALE, NEW, OWNED, SOLD OUT, ...) are not databinding fields. As the game does
([notes](../notes/catalog.md#stamps)), the core draws them every frame into three render targets linked to the
book's model (`cata_mp_stamp_ct` holds the shape, `_ab` the color, `_ma` the material, gold for
gold stamps), one quarter of each target per layer of the sheet model. Each stamp sits where the
game's stamp layout file puts it for the page's layout and the item's slot.

An item gets these stamps from its own keys:

| Key | Stamp |
| --- | --- |
| `owned = true` | OWNED |
| `new = true` | NEW |
| `new = "unseen"` | NEW, until focus has been on the item and left it (per open book) |
| `locked = true` or `price.locked = true` | LOCK |
| `price.rank` (a number) | LOCKED RANK |
| a `gold` price with no `cash` or `text` | the gold icon by the price |

OWNED wins over NEW, and LOCK over LOCKED RANK. Some stamps share a place (BEST VALUE, LIMITED
STOCK, COMING SOON and JUST FOR YOU top right; the locks bottom left), so an item should have only
one of each place. Where a lock sits, the grid cell shows no price label, as in the game: a rank lock shows its "RANK 12" line, and any other lock moves the label ("Price") up to the rank line. The game writes no "Locked" text. Any other stamp goes in `stamps`, a name or a list
of names, in lowercase: `sale`, `bestvalue`, `coupon`, `lastchance`, `justforyou`,
`limitedstock`, `options`, `owned`, `popular`, `soldout`, `outofstock`, `comingsoon`, `cash`,
`gold`, `horsegold`, `lock`, `lockedrank`, `new`, `unlockedrank`, `wishlist`,
`collectorlocked`, `bountyhunterlocked`, `traderlocked`, `moonshinerlocked`. The text stamps use
the game's language.

A **custom stamp** is a table in `stamps` that takes the place of a game stamp:

```lua
stamps = {
    {
        like = "sale",                     -- the game stamp whose place and look it borrows
        image = { "my_dict", "my_stamp" }, -- a white shape on transparent; the color tints it
        color = { 200, 40, 40, 255 },      -- optional; the game stamp's color by default
        gold = false,                      -- optional; drawn gold, as the gold stamps are
    },
}
```

A stamp has no place on a layout the game didn't give one (some layouts leave stamps out of some
slots); the core skips it. The places are a generated table in the core
(`client/book/stamp_layouts.lua`), written by `tools/gen_stamps.lua` from the game's stamp
layout file, which itself stays out of the repository. Changes show on the next frame, so
setters need no repaint.

## Live updates and events

Anything can change at any time, as for menus. A change to an item on the spread on screen
repaints that page; a change elsewhere shows when its page is next turned to. Adding or removing
items or sections re-lays the pages; the book stays on the same item when it still exists.

`NativeShop.AddEventHandler(event, fn)` gets `catalogOpen`, `catalogClose`, `catalogTurn`, `catalogFocus`,
`catalogBlur`, `catalogSelect`, `catalogBuy`, `catalogView` and `catalogPrompt` for your catalogs,
with the handler's `e`, whether or not a handler is set.

## Core design

Inside `native-shop`, sharing its databinding tree (`bind.lua`), bridge, handles in `api.lua`,
the `itemDatabase` fill, busy state and debug mode. Shared code stays in `client/`; the shop
menu's own code is in `client/menu/` and the book's in `client/book/`:

| File | Owns |
| --- | --- |
| `client/book/layouts.lua` | Declarative map from layout names to game templates, slots and fields, used to write pages and to validate. |
| `client/book/pages.lua` | Laying sections out into page numbers; writing a page's `DynamicCatalogItems.Page_<n>` entry; the index page. |
| `client/book/sheets.lua` | The four layers (top left, top right, bottom left, bottom right), the shift and mirror of a turn, inserting and removing pages at a layer. |
| `client/book/anims.lua` | Animations per mode: handheld interaction states and anim events, counter playlists and phases; the safezone of each. |
| `client/book/book.lua` | The state machine (the game's 19 book states), opening and closing per mode, assets and flows. |
| `client/book/focus.lua` | Focus per layout (the navigation graph), across pages, mouse hover. |
| `client/book/input.lua` | The book's prompts and their tap and hold timing, the control context. |
| `client/book/panel.lua` | The item panel (inspection view). |

The game's rules the core keeps ([notes](../notes/catalog.md)):
- Flow `catalog/catalog_preloader_flow` entered at `HANDHELD_CATALOG` (or the counter's entry),
  state machine `0xF9E9025D`; the panel is flow `SHOP_BROWSING_MAIN_FLOW` with state machine
  `0xA872702B`, shared with info cards (so a card and the book never show together).
- Pages are entries `DynamicCatalogItems.Page_<n>` with `Page` and `Item<k>` side by side,
  inserted into `DynamicCatalogItemsArray` at layer 0..3 by template alias. Index rows are
  `content_page_list_item` in `ContentPageItemsList0/1`.
- A turn shifts the target spread into one sheet, plays the animation, and once it passes its
  safezone releases the other sheet and mirrors the spread into it, so both sheets match at rest.
  Backward turns on the handheld wait for `prev_page` before shifting.
- The script writes `IsSelected` and `Selected`; the UI writes `Hovered`, which the core reads
  for the mouse. `Debug`, `ItemSelection` and `IsFocused` are never written.
- `Catalog.CatalogEntityIndex` is the book prop; `CatalogPageLayoutScaleY/OffsetY` are 0.5/0.5
  while the right page is the index and -0.5/0.75 otherwise.

## Decisions

Senexis answered C5-C14 on 2026-10-19; the ones without an answer keep their default.

| # | Decision |
| --- | --- |
| C5 | Counter books come both ways: placed by the core at a position, or the book a shopkeeper's world scenario (`WORLD_HUMAN_SHOPKEEPER_MP_CATALOG`) puts on the counter. |
| C12 | Title pages start a new spread. A non-full title is the section's picture as the advert on a 1 by 2 grid page (`advert`). |
| C7 | Both Select and a held Buy; the resource picks (default kept). |
| C8 | The item panel shows by itself on item pages, View toggles it (default kept). |
| C9 | Read opens the game's translation overlay. |
| C10 | Items that open a shop menu (`opens`): the menu opens over the book, Back returns to the book at the item. |
| C11 | The index is always built; a section can also have its own sub-index (Clothing: Hats, Shirts, ...). |
| C13 | Sections in sections: as C11, one level of sub-sections under a section's sub-index. |
| C14 | The counter's weapon view: built as the game's (View on a weapon at the counter), with `weaponView = false` to turn it off. Followed by other items laid on the counter, Buy through the view and weapon customization with per-attachment cameras. |
