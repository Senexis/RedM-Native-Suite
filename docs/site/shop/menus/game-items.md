# Game Items & Layouts

## Filling items from the game

`itemDatabase` names an item of the game's item database, by its name or hash. The core reads what
the game knows about it and fills these keys wherever the item does not set them itself:

| Key | From the game |
| --- | --- |
| `label`, `description`, `image` | Its name, description and inventory icon. |
| `effects` | Its effects on health, stamina, dead eye, their cores and the horse's, with durations. |
| `weaponStats` | Its weapon stats (power, range, accuracy, fire rate, reload). |
| `warmth` | Its clothing warmth. |
| `price` | Its buy price: the shop cost, else the gold cost, else free. Only the amount; `was`, `label` and the rest are yours. |

```lua
items = {
    { itemDatabase = "CONSUMABLE_APPLE" },
    { itemDatabase = "CONSUMABLE_COFFEE", label = "Fresh Coffee" }, -- your own keys win
}
```

- Keys the item sets win, also when set later; setting one to `NativeShop.unset` brings the
  game's value back. Getters return the filled values.
- Each key is filled only where it shows: the image on styles with an image, the details on
  scenes that show them.
- An item the game does not know gives one warning and fills nothing.
- Some items are incomplete in the game itself (no text or textures). Set those keys yourself.
- With debug mode on, entering a menu logs what the game gave for each of its game items.

![The tailor's Shirts menu: Everyday Shirt and French Dress Shirt rows with a plus icon, the game's description of the focused shirt in small text, the price and the footer 8 colors](/screenshots/shop/tailor-shirts.webp)

*Rows filled from the game: the labels and the description are the game's own.*

::: details A style's colors as tiles
![The tailor's Everyday Shirt grid: eight color tiles with the first focused, the price $3.50 and the footer Color 1 of 8](/screenshots/shop/tailor-grid.webp)
:::

`NativeShop.GetItemDatabase(item)` returns everything the core read for an item (a copy), for
resources that build their own rows from the game's data. Besides the keys above it has `brand`,
`catalogDescription`, `readLines`, `readLineKeys`, `textures`, `labels`, `tags`, `category`,
`header`, `altName`, `altDescription` and `descriptionKeys`. It returns nil for an item the game
does not know. The pictures the catalog book draws for an item are
[Native Catalog's](/catalog/book/items#items) `NativeCatalog.GetItemPictures`.

## Game shop layouts

The game's shops build their menus from **shop layouts** in its item database.
`NativeShop.GetShopLayout(name or hash)` reads one whole and returns it as plain data, to build
menus from any way you like. Each layout is read from the game once per resource:

```lua
local layout = NativeShop.GetShopLayout("ST_GUNSMITH")

for _, id in ipairs(layout.roots) do
    local root = layout.menus[id]
    print(root.label, root.scene, #root.children, #root.pages)
end
```

```lua
layout = {
    id = "1A2B3C4D",                -- every hash also comes as 8 hex digits, its id
    key = 0x1A2B3C4D,               -- the layout's hash
    roots = { "5E6F7A8B", ... },    -- root menu ids; the game picks one per use (buy, sell, ...)
    menus = {
        ["5E6F7A8B"] = {
            label = "Revolvers",    -- the menu's text; nil when none
            scene = "weapon",       -- the scene it maps to; nil for a type the core does not know
            description = "...",    -- its tooltip; nil when none
            children = { ... },     -- sub-menu ids
            pages = {               -- the game shows these as tabs
                {
                    label = "Revolvers",
                    all = false,    -- the game's "All" page: it shows every other page's items
                    items = {
                        {
                            item = 0x..., id = "...", -- the item's hash, for itemDatabase
                            valid = true,             -- whether the item database knows it
                            group = "WEAPON",         -- WEAPON, WEAPON_MOD, AMMO, ...
                            remove = false,           -- a "None" row that takes a part off
                            link = { menu = 0x..., layout = 0x... }, -- a menu it opens
                        },
                    },
                },
            },
        },
    },
}
```

- A menu also has `key`, `type`, `typeLabel`, `untyped`, `hidden` and `flags`; a page has `key`,
  `id`, `layout`, `layoutHash` and `flags`; an item also has `bundle`, `category` and `groupHash`.
  `NativeShop.GetShopLayout` returns nil for a layout the game does not have.
- Items can link to menus of other layouts: a gunsmith's weapons each link to a layout with that
  weapon's customization menus. Read it with `NativeShop.GetShopLayout(link.layout)`.
- `NativeShop.IsShopLayoutShown(menuOrPage)` says whether the game shows a menu or page to this
  player now (by sex, platform and unlocked content).
- `NativeShop.GetHashName(hash)`, `NativeShop.GetHashNames(list)` and
  `NativeShop.GetFlagNames(menuOrPage)` give readable names for logs.

## Menus built from the item database

A row with `itemDatabaseMenu = { layout, menu }` opens a menu the core builds from a shop layout,
the way the game's shop shows it: `layout` names the layout and `menu` a menu in it (each by name,
hash or eight hex digits; `menu` defaults to the layout's first root).

- Its title is the layout menu's label, its subtitle the linking row's label, its scene the
  menu's type and its tabs its pages.
- Its sub-menus are rows that open them; menus and pages the game hides from the player, or with
  nothing to show, are left out.
- A menu whose type is one of the game's actions (`ACTION_CLEAN_WEAPON`, ...) is a row that runs
  `onAction` with `event.action` set to the action's name.
- Each page item is a row with `itemDatabase` set to it.
- On the `palette` scene, each page is one palette row whose swatches are its items' icons; the
  items are left out of the list, and `event.shopLayout` is the chosen swatch's item.
- A layout or menu the game does not have gives a warning and the row opens nothing.

What the rows do is up to the menu that links, through its `itemDatabaseMenus` table:

```lua
NativeShop.CreateMenu({
    id = "store",
    title = "GUNSMITH",
    subtitle = "Valentine",
    items = {
        {
            itemDatabase = "WEAPON_REVOLVER_CATTLEMAN",
            itemDatabaseMenu = { layout = 0x8389A880, menu = "WEAPON_MOD_MENU" },
        },
    },
    itemDatabaseMenus = {
        row = function(row, entry, linkedFrom) -- shape each row before it shows
            row.prompts = { select = "Buy" }
            return row
        end,
        onAction = function(event) -- event.action = "ACTION_CLEAN_WEAPON", ...
        end,
        onSelect = function(event) -- also onFocus, onChange, onEnter and onLeave
            print(event.shopLayout.item, event.linkedFrom.itemDatabase)
        end,
    },
})
```

Handlers get two more fields: `event.shopLayout`, the layout entry of the row, and
`event.linkedFrom`, the row that linked to the menu (`menu`, `id`, `label`, `itemDatabase`,
`data`).
