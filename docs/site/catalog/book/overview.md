# Catalog Book

The catalog is a shop book, read in the hand (handheld) or lying on a shop counter
(countertop). It has its own page templates, animations and input, and Native Catalog drives
all of it from a plain definition.

```lua
local book = NativeCatalog.Create({
    id = "general",
    title = "General Store",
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
                    brand = "Acme",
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
    onSelect = function(event)
        TriggerServerEvent("store:buy", event.item.id)
    end,
})

RegisterCommand("catalog", function()
    book:Open({ mode = "handheld" })
end)
```

The `example-catalog` resource has a full catalog: `/catalog_example` opens it in the hand,
`/catalog_example counter` on a counter and `/catalog_example shopkeeper` in a shopkeeper's
hands.

## Concepts

| Word | Meaning |
| --- | --- |
| **Catalog** | One book: a cover, an index page, then its sections. One catalog can be open at a time, and never together with a shop menu. |
| **Section** | A chapter: one row on the index, an optional title page and the pages of its items. |
| **Page** | One side of the book, drawn with one [layout](./sections#layouts). |
| **Spread** | The two pages on screen. Page turns go a spread at a time. |
| **Item** | One entry on a page: a grid cell, or the whole page on single-item layouts. |
| **Mode** | `"handheld"` or `"counter"`: the same content with different animations, camera and opening. |

Handles, ids, owners, handler threads and the `"resource:id"` form work as for
[Native Suite's menus](/shop/guide/basics). A catalog is removed when the resource that made it
stops.

## The definition

```lua
NativeCatalog.Create({
    id = "general",                   -- optional, made up when missing
    title = "General Store",          -- the header on every page; default the game's
    indexTitle = "Table of Contents", -- the index page's title; default the game's
    cover = { dict, texture },        -- the first page; default the game's cover
    sections = { ... },               -- see Sections & Layouts
    prompts = { ... },                -- see Input & Prompts
    handheld = true,                  -- opens when the player uses the game's catalog item
    onOpen = fn, onClose = fn, onTurn = fn, onFocus = fn, onBlur = fn,
    onSelect = fn, onBuy = fn, onView = fn, onCustomize = fn, onPrompt = fn,
})
```

| Method | What it does |
| --- | --- |
| `book:Open(options?)` | Opens the book; see [Opening & the Counter](./opening). Returns `ok, reason`. |
| `book:Close()` | Closes it with its closing animation. |
| `book:TurnTo(target)` | Turns to a section id, an item id or a page number. |
| `book:Set<Key>(value)` / `book:Set(key, value)`, `book:Update(patch)`, `book:Get<Key>()` / `book:Get(key)` | As for menus. |
| `book:GetSection(id)`, `book:GetItem(id)` | Section and item handles, with their setters and getters and `Update`. |
| `book:IsOpen()` | Whether it is on screen. |
| `book:Remove()` | Deletes it, closing it if it is open. |

Creating with an id in use replaces that catalog; catalogs without an id get `"_catalog1"`,
`"_catalog2"` and so on. An id is a string without `:`, `|`, `#`, `/` or `^`. `Create` returns `nil`
(with a warning) when the definition or id isn't valid or `native-catalog` isn't running.
`NativeCatalog.Get(id)` gives the handle of an existing catalog. All methods are in the
[catalog handle reference](/catalog/reference/api/catalog) and the
[`NativeCatalog` reference](/catalog/reference/api/native-catalog).

Every text key (`title`, `label`, `description` and so on) takes a string, a translated text
from `NativeCatalog.GetText(key, values?)` or a game text from `NativeCatalog.GetGameText(key)`.

## Live updates

Anything can change at any time, as for menus. A change to an item on the spread on screen
repaints that page; a change elsewhere shows when its page is next turned to. Adding or removing
items or sections lays the pages out again, and the book stays on the same item when it still
exists.
