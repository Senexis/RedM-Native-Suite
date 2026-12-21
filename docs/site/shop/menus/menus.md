# Menus

A menu is one page of the shop: a header, a scene, a list of items, prompts and optional tabs.

```lua
local menu = NativeShop.CreateMenu({
    id = "store",                  -- optional, made up when missing
    title = "GENERAL STORE",
    subtitle = "Valentine",
    scene = "description",         -- default "menu"
    style = "text",                -- default style for its items
    items = { ... },               -- a list, or a builder function (below)
    tabs = { ... },                -- see Tabs
    search = { name = "goods" },   -- a Search row on top, see Search
    filter = { options = {...} },  -- a Filter row under it, see Filter
    sort = { options = { ... } },  -- a Sort row under those, see Sort
    empty = { label = "Sold Out" }, -- the row an emptied menu shows, see Loading & Empty
    prompts = { ... },             -- see Prompts & Handlers
    details = { ... },             -- fallback details, see Details
    back = "store",                -- where Back goes instead of the previous menu
    store = state,                 -- the store its items bind to, see Bound Rows
    refreshOn = { "shop:stock" },  -- events that refresh it while it shows, see Bound Rows
    refreshEvery = 5000,           -- ms between refreshes while it shows
    remember = true,               -- its value rows keep their values, see Value Rows
    cache = 10000,                 -- ms the builder's rows are kept (true: until cleared), see Kept Rows & Counts
    -- handlers, all optional
    onEnter = fn, onLeave = fn, onFocus = fn, onBlur = fn, onTab = fn, onTick = fn,
    tickInterval = 1000,           -- ms between onTick runs while the menu shows (0: every frame)
    onSelect = fn, onOption = fn, onToggle = fn, onInfo = fn,
    onModify = fn, onAdjust = fn, onChange = fn, onPrompt = fn, onSearch = fn, onFilter = fn, onSort = fn,
    closeWhen = fn,                -- closes the shop when it returns a reason
    canEnter = fn, canLeave = fn,  -- may the player go in or out, see Pickers & Guards
})
```

## Keys

Any key but a handler can also be a function that reads a store, and follows it by itself; see
[Bound Rows](./bound).

| Key | Type | Notes |
| --- | --- | --- |
| `id` | string | Unique within your resource. |
| `title` | text | The header. |
| `subtitle` | text | The line under the header. On scenes with tabs this line shows the tab's name instead. |
| `scene` | scene name | One of the [scenes](./scenes). Changing it while shown rebuilds the page, keeping focus. |
| `style` | style name | The default [row style](./styles) for items that do not set one. |
| `items` | list or function | See [Where items come from](#where-items-come-from). |
| `count`, `item` | int or function, function | The length and the row builder of a [lazy list](#where-items-come-from). `count` is 0 to 1000000000. |
| `tabs` | list | See [Tabs](./tabs). |
| `tab` | string or number | The id of the tab the menu starts on; see [Tabs](./tabs). |
| `parent` | string | The id of a menu to put behind this one for Back when it is opened directly, followed up that menu's own `parent` in turn. Inline menus get theirs from the row that declares them. See [Navigation](./navigation). |
| `search` | `true`, `"auto"` or table | A Search row on top that filters the list; `"auto"` shows it only once the rows do not fit on screen. See [Search](./search). |
| `filter` | table | A Filter row that shows only some of the rows; see [Filter](./filter). |
| `sort` | table | A Sort row that orders the list; see [Sort](./sort). |
| `loading`, `empty` | table | `label`, `description` and `tooltip` of the Loading and Empty rows; see [Loading & Empty](./list-states). |
| `prompts` | table | Prompts for every item; see [Prompts & Handlers](./prompts). |
| `details` | table | Detail values used when the focused item does not set them, and the whole content of the two info-box scenes, which have no list. Same keys as [Details](./details). |
| `views` | table | The [view](./scenes#views) of each group for items that do not choose their own. |
| `swatches` | `"focus"` or `"open"` | When [generated swatches](./adjustables#generated-swatches) are made. |
| `permission` | string | A [permission](./permissions) that grays out every row of this menu, and the rows that open it, while it is denied. |
| `holdToClose` | bool | `false`: holding Back does not close the shop while this menu shows. |
| `allowWalking` | bool | Whether the player can walk while this menu, or a menu gone to from it, shows, over the shop's own; see [Per menu](./navigation#per-menu). |
| `orbitCamera` | bool | Whether the game's orbit camera is on while this menu, or a menu gone to from it, shows, over the shop's own; see [Per menu](./navigation#per-menu). |
| `closeOnInterrupt` | bool or `"walking"` | Whether the shop closes on its interrupts while this menu, or a menu gone to from it, shows, over the shop's own; see [Per menu](./navigation#per-menu). |
| `interrupts` | table or `false` | Which interrupts count while this menu, or a menu gone to from it, shows, over the shop's own, as the open option: `{ idle = 10000 }`; see [Per menu](./navigation#per-menu). |
| `back` | menu | The menu Back goes to from this one instead of the previous menu; see [Back targets](./navigation#back-targets). |
| `closeWhen` | function | Closes the shop when it returns a reason, checked while this menu shows or is behind the one on screen; see [Close conditions](./navigation#close-conditions). |
| `canEnter` | function | Asked before the shop goes into this menu; returns `false` and a reason to keep the player out. See [Guards](./pickers#guards). |
| `canLeave` | function | Asked before the player leaves this menu for good, closing the shop included; returns `false` and a reason to keep them in. See [Guards](./pickers#guards). |
| `busy` | string, bool or table | What a prompt press makes busy while its handler runs, unless the row or the prompt says otherwise: `"menu"` (the default), `"item"`, `false` or `{ scope, text, cancel, spinner }`. See [Busy](./busy). |
| `autoToggle` | bool | `false`: Info and Option do not [switch views](./scenes#views) by themselves on this menu. |
| `typeIn` | bool | The [Type](./values#typing-a-value) prompt on every row that doesn't set its own `typeIn`. |
| `textKey` | string | Fills `title` and `subtitle` from your texts under this key when the menu doesn't set them; see [Texts by convention](/shop/guide/translations#texts-by-convention). |
| `textValues` | table | The values for the placeholders of the texts `textKey` fills. |
| `store` | store | The [store](./bound#stores) its items `bind` to. |
| `refreshOn` | string or list | Event names that refresh the menu while it shows; see [Refresh triggers](./bound#refresh-triggers). |
| `refreshEvery` | int | Milliseconds between refreshes while the menu shows, 100 to 3600000; see [Refresh triggers](./bound#refresh-triggers). |
| `remember` | bool, `"session"` or `"kvp"` | How every value row of the menu keeps its value after the shop closes, unless the row sets its own; see [Remembered values](./values#remembered-values). |
| `cache` | int or `true` | Milliseconds (0 to 3600000) the rows the items builder returned are kept, or `true` to keep them until `menu:Refresh()` clears them: entering the menu again within that time with the same context, search, filter and sort shows them without running the builder. See [Kept Rows & Counts](./kept-rows). |
| `cameraPage` | string or number | The item database shop layout page whose camera a catalog counter uses while this menu customizes a weapon; see [Native Catalog](/catalog/book/opening). |
| `tickInterval` | int | Milliseconds between `onTick` runs, 0 to 3600000 (default 1000; 0 is every frame). |
| `itemDatabaseMenus` | table | Handlers for menus built from the item database; see [Game Items & Layouts](./game-items#menus-built-from-the-item-database). |

## Where items come from

1. **A list**: `items = { {...}, {...} }`. Kept by the core and changed through handles.
2. **A builder**: `items = function(event) return { ... } end`, run each time the menu is
   entered, with `event.menu`, `event.context` (from `Open` or `GoTo`), `event.search` (see
   [Search](./search)), `event.filter` (see [Filter](./filter)) and `event.sort` (see [Sort](./sort)). It may `Wait`, for example for
   your server: the menu shows a Loading row until it returns (see
   [Loading & Empty](./list-states)). `menu:Refresh()` runs it again and the list updates in
   place, focus staying on the same row id, else at the same position. To reuse its rows for a
   while, or build them before the player goes in, see
   [Kept Rows & Counts](./kept-rows). If it raises an error, see [When a builder fails](/shop/menus/navigation#when-a-builder-fails).
3. **A lazy list** for very long menus: `count = 10000` plus
   `item = function(index) return {...} end`. Items are built only when the game asks for the rows
   on screen (about a dozen at a time), kept while they stay in view and rebuilt when they scroll
   back in after leaving it, so `item(index)` must work from your own data. Change the length with `menu:SetCount(n)` (or `menu:Set("count", n)`) and repaint with
   `menu:Refresh()`. Lazy items have no handles; their events carry `event.index` and their `data`.
   A lazy list can have a [search](./search), [filter](./filter) and [sort](./sort) too: make
   `count` a function. It gets an event with `event.search`, `event.filter`, `event.sort` and
   `event.context`, and returns how many items they leave; `item(index, event)` then builds the
   `index`-th of those. `count` runs again whenever one of them changes and on `menu:Refresh()`.
   [`NativeShop.SearchList`](/shop/reference/api/native-shop) matches your data the way the menu's own search
   does. A menu with more than 250 built rows gets a [debug warning](/shop/guide/debugging) suggesting
   a lazy list.

```lua
-- A builder: the list is made each time the player enters the menu
NativeShop.CreateMenu({
    id = "inventory",
    title = "INVENTORY",
    subtitle = "Your Satchel",
    items = function(event)
        local rows = {}
        for _, entry in ipairs(myInventory) do
            rows[#rows + 1] = { id = entry.name, label = entry.label, tooltip = entry.tooltip }
        end
        return rows
    end,
})

-- A lazy list: rows are made only as they scroll into view
NativeShop.CreateMenu({
    id = "ledger",
    title = "LEDGER",
    subtitle = "Every Sale",
    count = #sales,
    item = function(index)
        return { label = sales[index].label, rightText = sales[index].price, data = { index = index } }
    end,
})

-- A lazy list with a search: count keeps the matches, item builds one of them
local found = {}
NativeShop.CreateMenu({
    id = "ledger_search",
    title = "LEDGER",
    subtitle = "Every Sale",
    search = true,
    count = function(event)
        found = NativeShop.SearchList(sales, event.search, function(sale)
            return { sale.label, sale.buyer }
        end)
        return #found
    end,
    item = function(index)
        return { label = found[index].label, rightText = found[index].price }
    end,
})
```

::: warning A builder menu keeps its builder only until SetItems
`menu:SetItems(...)` on a menu with an items builder replaces the builder with a fixed list, so
the menu no longer rebuilds when the player comes back to it. Use `menu:Refresh()` there.
:::

## Methods

The full list is in the [handle reference](/shop/reference/api/menu#menu). The most used:

| Method | What it does |
| --- | --- |
| `menu:Open(options?)` | Opens the shop on this menu. See [Navigation](./navigation). |
| `menu:GetItem(id)` / `menu:GetItems()` | Item handles. |
| `menu:SetItems(list)` | Replaces every item and drops a builder; focus stays on the same item id when it still exists. |
| `menu:AddItem(definition, position?)` | Inserts an item and returns its handle. See [Feeds](#feeds). |
| `menu:RemoveItem(id)`, `menu:MoveItem(id, position)` | Removes or moves an item. |
| `menu:UpdateItems({ [id] = patch })` | Updates several items in one call. |
| `menu:SortItems(compare)` | Sorts the items as `table.sort` does; focus stays on the same item. |
| `menu:Focus(idOrPosition)` | Moves focus. |
| `menu:Refresh()` | Runs the builder again (showing Loading while it waits), or asks a lazy list for its rows again. |
| `menu:GetSearchText()` / `menu:SetSearchText(text)` | What the menu is [searched](./search) by. |
| `menu:GetFilterChoice()` / `menu:SetFilterChoice(id)` | What the menu is [filtered](./filter) by. |
| `menu:GetSortOrder()` / `menu:SetSortOrder(id, descending)` | What the menu is [sorted](./sort) by. |
| `menu:Remove()` | Deletes the menu; closes the shop if it is on screen. |

## Feeds

`menu:AddItem(definition, { position = ..., max = ... })` keeps the menu at `max` rows, so a
log, a chat or any live feed is one call. Past the maximum the oldest rows go: the first rows
when the item is added at the end, the last rows when it goes anywhere else.

```lua
-- Newest at the bottom: the top rows go
log:AddItem({ label = message }, { max = 50 })

-- Newest under a first "Clear" row: the bottom rows go
feed:AddItem({ label = message }, { position = 2, max = 51 })
```
