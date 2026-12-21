# Game data

What the game's item database and shop layouts hold, and how the core reads them
(`native-shop/client/item_database.lua`, `shop_layout.lua`). Struct layouts come from the decompiled
`shop_handheld` script; every struct is read in 8-byte slots, with buffers larger than the game's
(at least 64 slots), since an undersized buffer crashed the game.

The game's full catalog dump is `/mnt/project-files/catalog_mp.xml` (72 MB, shared files only):
never commit it or import data from it, grep it for single items (`<cataloglayout>` lines run from
about 18271 to 321881).

## Item database

### Structs

`_ITEMDATABASE_FILLOUT_UI_DATA`:

| Slot | Field |
| --- | --- |
| 0 | Name label hash |
| 1 | Description label hash |
| 2 | Texture capacity (5) |
| 3-17 | Five texture entries of three slots: texture string pointer, dictionary string pointer, type |
| 18 | Label capacity (8) |
| from byte 152 | Eight labels of two slots: key, type |

The ammo icon confirms field 0 of a texture entry is the texture and field 1 the dictionary.
String pointers are read through `_SET_LAUNCH_PARAM_STRING` / `_GET_LAUNCH_PARAM_STRING`.

`ITEMDATABASE_FILLOUT_ITEM_INFO`: slot 1 the category, slot 2 the group (`WEAPON_MOD`,
`WEAPON_DECORATION`, ...).

`blob_unpack` returns the value and the next read position, so `f(buffer:blob_unpack(...))`
passes the position as an extra argument. Read it into a local first.

### Texts

- **Name:** the UI data name; items tagged `CI_TAG_ROLE_ALT_NAME` show `LABEL_TYPE_ALT_NAME`.
- **Description:** the inventory description. Every hat and shirt tint has both description keys
  (inventory and UI data) at 0, so they have none, as in the game.
- **Catalog header:** the `LABEL_TYPE_BRAND` label.
- **Catalog description:** the `LABEL_TYPE_CATALOGUEDESC` label.
- **Read lines:** `ItemdatabaseLocalizationGetValue(CATALOGUEDESC, i)` for each line, up to 22.

### Catalog pictures

The dictionary is the texture field of the texture entry whose dictionary field is
`ITEM_TEXTURES`. In it, each page layout has a picture named after the layout id
(`FULLPAGE_LAYOUT_1..6`, `GRID_OF_4_LAYOUT_0`, ...). An item is drawn only for the layouts it has
a texture entry of (type = layout hash); others stretch. The book falls back to the inventory icon
when there is no such entry or the dictionary doesn't load in 1 s, and warns once per item and
layout. Rules for pages are in [catalog.md](catalog.md#pictures).

Known single-layout items: `WEAPON_RIFLE_SPRINGFIELD` has `FULLPAGE_LAYOUT_5` only, `WEAPON_BOW`
and `AMMO_RIFLE` `GRID_OF_4_LAYOUT_0` only.

### Effects, stats and prices

- **Effects:** `EFFECT_<CORE>`, `_OVERPOWERED`, `_CORE` and `_CORE_GOLD` for health, stamina,
  dead eye and the horse's health and stamina, each with a duration hash
  `EFFECT_DURATION_CATEGORY_1..4`.
- **Weapon stats:** the base stat effects summed as the game's `SET_WEAPON_STAT_BARS` does.
- **Prices:** in cents (apple $0.40, Cattleman $50, improved bow $275). An item's own price wins.
- **Warmth:** clothing reads `nil`, also through the warmth tag lists.

### Gaps in the game's data

- No name: the moonshiner kit. No description: the horse care package, moonshiner kit and
  bandolier. No textures (white tiles): the horse care package and moonshiner kit.
- Not items in RedM: `CONSUMABLE_HAIR_TONIC`, `AMMO_RIFLE_NORMAL` (use `AMMO_RIFLE`).
- `AMMO_RIFLE` is what shops sell (`COST_SHOP_DEFAULT`: 30 rounds for 60 cents) but has no model
  the game can make. `AMMO_RIFLE_AMMOBOX` (model `S_INV_RIFLEAMMO01X`) is a satchel item with no
  cost. The demo sells `AMMO_RIFLE` with the box's model.

## Shop layouts

`NativeShop.GetShopLayout(name or hash)` reads a layout's menu tree.

### Structs

| Struct | Slots |
| --- | --- |
| Layout info | 2 root count |
| Menu info (7 slots) | 0 key, 1 type (scene key hash), 2 menu description, 3 flags, 4 hidden **(unverified)**, 5 page count, 6 child count |
| Page info | 0 key, 1 book layout (catalog layouts), 2 flags (1 All, 16 Color, 32 Pattern), 3 item count |
| Page item key | outputs: item, menu link, layout link |

A menu or page label is the game text of its key hash.

### Layout keys

- `ST_GUNSMITH` is the Wheeler Rawson catalog book, not gun customization: menus are
  `MENU_TYPE_NONE` (0x0448A804), pages carry book layouts, advert items are group `ADVERT`
  (0x6A1B450E).
- `ST_WEAPON_MOD_STORE` is the customization skeleton (`SC_CUSTOMIZE` → `WEAPON_MANAGEMENT` tabs
  listing every gun). Each gun links to its own store (`WEAPON_BOW_IMPROVED` → 0x2AF174EE, menu
  `WEAPON_MOD_MENU`); a page is one weapon part, and `CI_TAG_REMOVE_COMPONENT` is the "None" row.
- `ACTION_*` menus (such as `WEAPON_MOD_CLEAN`, no text label) are actions, not menus.
- Untyped menus with no pages are folders. `MENU_TYPE_NONE` can sit at any depth, and a layout can
  have several roots.
- `SHOP_<TOWN>_GUNSMITH` layouts don't exist; `SHOP_GUNSMITH_SONY` is console only.

### View flags

`_CATALOG_BOOK_SET_PLAYER_TYPE_VIEW_MENU_FLAGS` on menus, applied by
`NativeShop.IsShopLayoutShown`:

| Flag | Meaning |
| --- | --- |
| 1 | PlayStation (unlock 0xAD4928ED) |
| 4 | Ultimate Edition (0x92DB01A7) |
| 16 / 32 | Female only / male only |
| 1 << 10 | Not on PC |
| 1 << 14 / 1 << 15 | Christmas 2019 / Halloween |
| 1 << 16 | Outlaw Pass (unlocks 0x5E4F3A64, 0x7F8A7D7C, 0x8612CEC6) |

Page flag 64 is Bounty Hunter.

## Hash names

Logs name hashes where they can. The core's `HashNames` knows its own enums;
`tools/hash_names.lua` writes the gitignored `resources/native-shop/client/names/catalog.lua` from the
catalog dump (a copy is in `/mnt/project-files/testing/names/`). Hashes the code uses by value:

| Hash | What it is |
| --- | --- |
| 0xEE3167CA | "Owned", the text the game's shops show (chosen over `RP_RP_ITEM_OWNED_TOOLTIP`) |
| 0x29F0D001, 0x2668583C, 0x377E0D1E | "All", "Color", "Pattern" page labels |
| 0xF01DB3AC, 0x624213C0, 0x3AA14E2E, 0x91548886, 0x7988865E | Weapon power, range, accuracy, fire rate, reload effects |
