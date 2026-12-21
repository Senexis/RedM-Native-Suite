# native-shop: API

Status: **approved** by Senexis on 2026-10-17 after review round 2. Every field is confirmed
in-game. Built on what the MVP confirmed in-game and the game's UI files
([game-ui.md](../notes/game-ui.md), [ui-reference.md](../notes/ui-reference.md)). Names here are new: nothing is taken from v1, and the
game's own names (scene keys, databinding fields) stay inside the core, because they can be
stale or misleading.

Senexis's round-1 review is folded into the sections it touched: setters in both forms, short
scene names, prices in dollars, handlers that may `Wait`, styles that mix within one height group,
and views switched by a method that can sit on a prompt. Fields that turned out to do nothing
in-game are listed under [Left out](#left-out).

## Contents

1. [At a glance](#at-a-glance)
2. [Concepts](#concepts)
3. [Using the API](#using-the-api)
4. [The `NativeShop` module](#the-nativeshop-module)
5. [Menus](#menus)
6. [Items](#items) (and [game shop layouts](#game-shop-layouts))
7. [Item styles (row templates)](#item-styles-row-templates)
8. [Details (panels)](#details-panels)
9. [Scenes: which details each one shows](#scenes-which-details-each-one-shows)
10. [Views: one or the other](#views-one-or-the-other)
11. [Prompts and handlers](#prompts-and-handlers)
12. [Adjustables: options, slider, palette](#adjustables-options-slider-palette)
13. [Tabs](#tabs)
14. [Navigation](#navigation)
15. [Live updates](#live-updates)
16. [Events](#events)
17. [UI file texts](#ui-file-texts)
18. [Info cards](#info-cards)
19. [Toasts](#toasts)
20. [Keyboard](#keyboard)
21. [Debug mode and validation](#debug-mode-and-validation)
22. [Core design](#core-design)
23. [Left out](#left-out)

## At a glance

```lua
-- fxmanifest.lua of any resource
client_script "@native-shop/client/api.lua"
```

```lua
local store = NativeShop.CreateMenu({
    id = "store",
    title = "General Store",
    subtitle = "Valentine",
    scene = "description",
    items = {
        {
            id = "beans",
            label = "Canned Beans",
            description = "Restores a little health.",
            price = { cash = 0.75 },
            onSelect = function(e)
                e.item:Update({ label = "Canned Beans (bought)", price = { text = "Owned" } })
            end,
        },
        { id = "tools", label = "Tools", opens = "store_tools" },
        { id = "leave", label = "Leave", onSelect = NativeShop.Close },
    },
})

NativeShop.CreateMenu({
    id = "store_tools",
    title = "Tools",
    scene = "menu",
    items = {
        { label = "Size", options = { "Small", "Medium", "Large" }, value = 2,
          onChange = function(e) print("size", e.value, e.option) end },
    },
})

RegisterCommand("store", function() store:Open() end)

-- Anything can change at any time, also while it is on screen:
CreateThread(function()
    while true do
        Wait(1000)
        store:GetItem("beans"):SetDescription(("Restock in %d s"):format(math.random(10, 60)))
    end
end)
```

## Concepts

| Word | Meaning |
| --- | --- |
| **Shop** | The game's shop UI (`shop_menu` / `generic_shop`). One can be open at a time on a client. |
| **Menu** | One page of the shop: a title, a subtitle, a scene, a list of items, prompts and optional tabs. |
| **Scene** | The page layout (`"menu"`, `"description"`, `"palette"`, ...). It decides which details can show. |
| **Item** | One entry in a menu's list. Its **style** picks the row template. |
| **Details** | What the scene shows for the focused item, around the list: description, price, stats, palette strip, and so on (the game's panels). |
| **Prompt** | One of the seven buttons at the bottom: `select`, `option`, `toggle`, `info`, `adjust`, `modify`, `back`. |
| **Handler** | A function of yours the shop calls when the player does something (`onSelect`, `onChange`, ...). |
| **Owner** | The resource that created a menu. Its menus and handlers are removed when it stops. |

Every menu and item is a **handle**: a small object in your resource with methods (`menu:Open()`,
`item:Set(...)`). The definition tables you pass are copied into the core; after that, the handle
is how you change things.

## Using the API

- Add `client_script "@native-shop/client/api.lua"` to your manifest. It defines the global
  `NativeShop` in your resource. Nothing else is needed: no exports, events or ids to manage.
- Menu ids are yours and short (`"store"`). They are scoped to your resource, so two resources can
  both have a `"main"` menu. To refer to another resource's menu, write `"resource:id"`.
- Item ids are unique within their menu. They are optional: an item without an id gets one, but
  then you can only reach it through `menu:GetItems()` or an event.
- Values are plain Lua: strings for text, numbers, booleans, `{ dict, texture }` for images.
  Text is always the text itself: the core turns it into game label keys where the UI needs one.
  To show one of the game's own labels, use `NativeShop.GetGameText("SHOP_INDEX_CLOSING")`.
- Counts and positions are 1-based everywhere (option values, palette values, item positions,
  tab numbers). The core converts to the game's 0-based indexes.
- Every key has its own setter and getter on the handle, so these are the same:
  `menu:SetTitle("Store")` and `menu:Set("title", "Store")`; `item:GetPrice()` and
  `item:Get("price")`. The name after `Set`/`Get` is the key with its first letter in capitals
  (`SetRightText`, `SetInfo1`, `SetOnSelect`). See [Setters and getters](#setters-and-getters).
- To clear a value, set it to `NativeShop.unset`. `nil` in a patch means "leave as is", and
  `false` is a real value for booleans (for details, `false` also hides that detail).

## The `NativeShop` module

| Function | Returns | What it does |
| --- | --- | --- |
| `NativeShop.CreateMenu(def)` | `Menu` | Creates a menu (see [Menus](#menus)). Reusing an id replaces that menu. |
| `NativeShop.GetMenu(id)` | `Menu?` | The handle for one of your menus, or `"resource:id"`. |
| `NativeShop.Open(menu, opts?)` | `ok, err` | Opens the shop on a menu. Fails if another shop is open (`err = "busy"`). |
| `NativeShop.GoTo(menu, opts?)` | | While open: moves to a menu, putting the current one behind it for Back. |
| `NativeShop.GoBack()` | | Same as the player pressing Back. Closes the shop on the first menu. |
| `NativeShop.GoHome()` | | Back to the first menu of the stack. |
| `NativeShop.Close()` | | Closes the shop and forgets where the player was. |
| `NativeShop.Hide()` | | Closes the shop but remembers the menu stack and focus. |
| `NativeShop.Resume()` | `ok, err` | Reopens a hidden shop where the player left it. |
| `NativeShop.IsOpen()` | `bool` | Whether any shop is on screen. |
| `NativeShop.GetCurrent()` | `Menu?, Item?` | The menu on screen and its focused item. |
| `NativeShop.AddEventHandler(event, fn)` | `off()` | Listens to an event for your menus (see [Events](#events)). |
| `NativeShop.ShowToast(def)` | | Shows a feed toast that opens a menu (see [Toasts](#toasts)). |
| `NativeShop.Disable(reason?)` | | Turns every shop and catalog off until this resource calls `NativeShop.Enable()`. What is open closes with reason `"disabled"`, opening fails with `err = "disabled"`, and a player who tries a handheld catalog (the catalog item or `catalog:Open`) is told `reason`: any text (game texts too); "You can't use this right now." by default. Other resources' `Disable` keeps shops off until each has enabled them; a resource that stops counts as enabled. This turns every suite UI off (emotes, abilities and the rest), since native-lib keeps one list for all of them. |
| `NativeShop.Enable()` | | Turns shops and catalogs on again for this resource. |
| `NativeShop.IsDisabled()` | bool | Whether any resource has turned shops off. |
| `NativeShop.Notify(text, ms?)` | | Shows a short notice at the top left, as the game's tips do, for `ms` (default: the core's `Config.notifyDurationMs`, 4000). Any text, game texts too. Works whether a shop is open or not. |
| `NativeShop.GetGameText(key)` | `Text` | Marks a game label key, for any text field. |
| `NativeShop.SetText(key, text)` | | Replaces a text the UI files set themselves (see [UI file texts](#ui-file-texts)). |
| `NativeShop.ShowCard(def)` | | Shows an info card next to or instead of the shop (see [Info cards](#info-cards)). |
| `NativeShop.CloseCard()` | | Closes the info card. |
| `NativeShop.IsCardShown()` | `bool` | Whether an info card is on screen (it shows a moment after `card`). |
| `NativeShop.ShowKeyboard(def?)` | `text?, status` | Asks the player to type on the game's onscreen keyboard (the game hides the shop meanwhile) and waits for the answer (see [Keyboard](#keyboard)). Threads only. |
| `NativeShop.Confirm(text, options?)` | `bool` | Asks a yes-or-no question on a short menu (Yes and No rows, the question as subtitle) and waits for the answer. `options`: `title`, `description`, `tooltip` (the footer of both rows; default "Choose an answer", the core's `dialogs.tooltip` text), `confirm`, `cancel`, `focus`. Threads only. |
| `NativeShop.Ask(text, choices, options?)` | `index?, choice` | Asks the player to choose one of a few choices (texts or row definitions) on a short menu and waits for the answer. `options`: `title`, `description` and `tooltip` (for choices without their own; the footer defaults to "Choose an answer"), `focus`. Threads only. |
| `NativeShop.CloseKeyboard()` | `bool` | Closes the keyboard your resource showed, as if the player cancelled it. |
| `NativeShop.IsKeyboardShown()` | `bool` | Whether the onscreen keyboard is up, for any resource. |
| `NativeShop.IsBusy()` | `bool` | Whether the menu on screen is busy, for any resource (see [Busy while a handler runs](#busy-while-a-handler-runs)). |
| `NativeShop.WaitFor(fn, ms)` | `bool` | Waits a frame at a time until `fn()` is true or `ms` pass; returns whether it was met. Threads only. |
| `NativeShop.GetShopLayout(layout)` | `table?` | One of the game's own shop menus from its item database (see [Game shop layouts](#game-shop-layouts)). `nil` when the game has no such layout. |
| `NativeShop.unset` | | Sentinel that clears a value in a patch. |
| `NativeShop.CreateViewToggle(group)` | handler | A handler that toggles a [view](#views-one-or-the-other) on the focused item. |
| `NativeShop.GetItemDatabase(item)` | `table?` | What the game's item database knows about an item (see [Game items](#game-items)). |
| `NativeShop.SetDebug(on)` | | Turns debug warnings on or off for your resource (see [Debug mode](#debug-mode-and-validation)). |
| `NativeShop.AllowWalking(on)` | | Changes `allowWalking` while the shop is open (added with the core). |
| `NativeShop.SetOrbitCamera(on)` | | Changes `orbitCamera` while the shop is open. |
| `NativeShop.SetHoldToClose(on)` | | Changes `holdToClose` while the shop is open. |
| `NativeShop.BindKey(menu, def)` | `unbind()?` | Opens a menu from gameplay with a held key (see [Opening with a key](#opening-with-a-key)). |

`opts` for `Open` and `GoTo`:

Defaults written `Config.x` come from the core's `native-shop/client/config.lua`, which the
server owner sets.

| Key | Default | Meaning |
| --- | --- | --- |
| `focus` | where the player last was on that menu, else its first item that is not disabled | Item id or position to focus. |
| `path` | the menu's declared parents | Menus to put behind it for Back, oldest first: `{ "store", "store_tools" }`. They are not shown on the way in. |
| `context` | `nil` | Any value, handed to the menu's `items` builder and `onEnter` as `e.context`. |
| `holdToClose` | `Config.holdToClose` (`true`) | `open`, or `NativeShop.SetHoldToClose(on)` while open. Holding Back closes the shop from any depth; the Back prompt reads "Closing" while held. `false` turns it off. A menu's own `holdToClose = false` turns it off while that menu shows. The player's Hold to Close pick in the settings menu stands in for the config when the shop doesn't set it, but its Off counts only where Back works: on a menu whose Back prompt is hidden or grayed out, holding Back still closes, so no menu traps the player. |
| `orbitCamera` | `Config.orbitCamera` (`false`) | `open`, or `NativeShop.SetOrbitCamera(on)` while open. Uses the game's spinning orbit camera around the player while the shop is open (`mp@spinning_orbit_cam`, as v1 did); removed on close. |
| `replace` | `false` | `open` only. When another shop is open, closes it first and waits for it to go (up to 5 s) instead of failing with `"busy"`. Threads only. |
| `allowWalking` | `Config.allowWalking` (`false`) | `open` only. The player can walk while the shop is open (run 8). Can be changed while open; switching it off also blocks the movement controls every frame, since resetting the control context alone leaves the player walking (run 9). |
| `closeOnInterrupt` | `Config.closeOnInterrupt` (`"walking"`) | `open` only. `true`: the shop closes when one of its interrupts starts while it is open. The close event's `reason` names it: `"damage"` (hurt), `"dead"`, `"combat"` (in combat with someone within 30 m, hogtied or hogtying), `"turret"` (a mounted gun), `"mounted"` (a mount, vehicle or train, or getting on; off by default in `NativeLib.GetInterrupts()`), `"carrying"`, `"water"` (a meter deep or more), `"moving"` (swimming, falling, climbing, sliding, ragdolled), `"horse"` (caring for one), `"fade"` (the screen fades to black, as for a teleport). Such a shop doesn't open while one of these holds (all but `"damage"` and `"fade"`): `open` fails with the interrupt as its error, and the player is told why. `"walking"`: only while `allowWalking` is on. `false`: never. Damage comes from the game's damage event, so a golden core running out is not damage; turning a core's overpower off is (closing 1, CL10), which is why the admin menu example opens with `interrupts = { fade = false, damage = false }`. |
| `interrupts` | `NativeLib.GetInterrupts()` (all on) | `open` only. Which interrupts count, as a table of reason to `true` or `false` over `NativeLib.GetInterrupts()` (`{ fade = false }`), or `false` for none. The catalog book's open takes the same option, for what keeps it from opening too. |

## Menus

```lua
local menu = NativeShop.CreateMenu({
    id = "store",                  -- optional, auto when missing
    title = "General Store",
    subtitle = "Valentine",
    scene = "description",         -- default "menu"
    style = "text",                -- default style for its items
    items = { ... },               -- a list, or a builder function (below)
    tabs = { ... },                -- see Tabs
    prompts = { ... },             -- see Prompts
    details = { ... },             -- fallback details, see below
    -- handlers, all optional; see Prompts and handlers and Events
    onEnter = fn, onLeave = fn, onFocus = fn, onTab = fn, onTick = fn,
    tickInterval = 1000,           -- ms between onTick runs while the menu shows (0: every frame)
    onSelect = fn, onOption = fn, onToggle = fn, onInfo = fn, onModify = fn, onAdjust = fn, onChange = fn, onPrompt = fn,
    swatches = "focus",            -- when generated swatches are made: "focus" or "open"
})
```

| Key | Type | Notes |
| --- | --- | --- |
| `id` | string | Unique per owner. |
| `title` | text | Header. Live. |
| `subtitle` | text | Line under the header. On scenes with tabs this line shows the tab name instead (the game uses one field for both). Live. |
| `scene` | scene name | One of the 25 names in [Scenes](#scenes-which-details-each-one-shows). Changing it while shown rebuilds the page, keeping focus. |
| `style` | style name | Default [item style](#item-styles-row-templates) for items that do not set one. |
| `items` | list or function | See below. |
| `tabs` | list | See [Tabs](#tabs). |
| `prompts` | table | Defaults for every item; see [Prompts](#prompts-and-handlers). |
| `details` | table | Detail values used when the focused item does not set them, and the whole content of the two info-box scenes, which have no list. Same keys as [Details](#details-panels). |
| `swatches` | `"focus"` or `"open"` | When [generated swatches](#generated-swatches) are made: as an item gets focus (default), or all of the menu's at once when it opens (up to 40). |
| `parent` | menu id | Set automatically for menus declared inline (`menu = {...}` on an item). Used as the default `path` when opening this menu directly. |
| `holdToClose` | bool | `false`: holding Back does not close the shop while this menu shows (default: the `open` option). With `prompts = { back = false }` the menu decides itself how the player leaves it (without this key, holding Back still closes there even when the player picked Hold to Close Off). |
| `busy` | string, bool or table | What a prompt press makes [busy](#busy-while-a-handler-runs) while its handler runs: `"menu"` (default), `"item"`, `false` or `{ scope, text, cancel, spinner, showDelayMs }`. Rows and prompts take the key too. |
| `autoToggle` | bool | `false`: Info and Option do not [switch views](#views-one-or-the-other) by themselves on this menu. |

### Where items come from

1. **A list** (`items = { {...}, {...} }`). Kept by the core, changed through handles.
2. **A builder** (`items = function(e) return { ... } end`), run each time the menu is entered,
   with `e.context` from `open`/`go` and `e.menu`. It must return straight away (no `Wait`). For
   data that takes time, return what you have (or nothing) and call `menu:SetItems(...)` when it
   arrives: the list updates in place.
3. **A lazy list** for very long menus: `count = 10000` plus `item = function(index) return {...} end`.
   Items are built only when the game asks for the rows on screen (about a dozen at a time), and
   rebuilt each time they scroll back in, so `item(index)` must work from your own data. Change
   the length with `menu:SetCount(n)` (or `menu:Set("count", n)`); repaint with `menu:Refresh()`. Lazy items have no
   handles; their events carry `e.index` and whatever you put in `data`.

### Menu methods

| Method | What it does |
| --- | --- |
| `menu:Open(opts?)` | `NativeShop.Open(menu, opts)`. |
| `menu:GoTo(opts?)` | `NativeShop.GoTo(menu, opts)`. |
| `menu:Set(key, value)` | Changes one menu key (`title`, `subtitle`, `scene`, `style`, `count`, `tabs`, `prompts`, `details`, `views`, a handler). Same as `menu:Set<Key>(value)`. |
| `menu:Update(patch)` | Several keys at once. `prompts` and `details` merge key by key. |
| `menu:Get(key)` | Current value of a menu key. Same as `menu:Get<Key>()`. |
| `menu:GetItem(id)` | `Item?`: the handle of one item. |
| `menu:GetItems()` | All item handles, in order (hidden ones included). |
| `menu:SetItems(list)` | Replaces every item. Focus stays on the same item id when it still exists. |
| `menu:AddItem(def, position?)` | Inserts an item (default: at the end). Returns its handle. |
| `menu:RemoveItem(id)` | Removes an item. |
| `menu:MoveItem(id, position)` | Moves an item. |
| `menu:UpdateItems(patches)` | `{ [id] = patch, ... }`: `update` on several items in one call, as a tick that refreshes many rows does. An id the menu does not have is warned about. |
| `menu:SortItems(compare)` | Puts the items in order with `compare(a, b)` (two item handles; true when `a` goes first), as `table.sort` does: by distance, by price. Focus stays on the same item. |
| `menu:Focus(idOrPosition)` | Moves focus, on screen if the menu is shown, otherwise the next time it is. |
| `menu:Refresh()` | Re-runs the builder, or re-asks a lazy list for its rows. |
| `menu:SetView(group, view)`, `menu:ToggleView(group)` | The [view](#views-one-or-the-other) for every item that does not choose its own. |
| `menu:IsShown()` | Whether this menu is the one on screen. |
| `menu:BindKey(def)` | `NativeShop.BindKey(menu, def)`. |
| `menu:Remove()` | Deletes the menu; closes the shop if it is on screen. |

## Items

```lua
{
    id = "beans",
    label = "Canned Beans",
    style = "text",          -- default: the menu's style, or picked from options/palette
    enabled = true,          -- false grays the row and Select/Option/Toggle; Info, Modify and Adjust still work
    visible = true,          -- false hides it from the list without removing it
    tabs = { "food" },       -- see Tabs
    opens = "store_tools",   -- Select goes to this menu (id, handle or "resource:id"; see Navigation)
    menu = { ... },          -- or: a menu declared inline, opened on Select
    itemDatabaseMenu = { layout = 0x8389A880, menu = "WEAPON_MOD_MENU" }, -- or: a menu built from the item database, see below
    data = { sku = 12 },     -- anything; handed back in every event as e.data
    owned = true,            -- the player has it: "Owned" as the price, Select hidden, see below
    quantity = { value = 1, min = 1, max = 10 }, -- left and right pick how many, see below
    prompts = { ... },       -- overrides the menu's prompts while this item is focused
    itemDatabase = "CONSUMABLE_APPLE", -- fills label, description and image from the game, see below
    component = "COMPONENT_RIFLE_SPRINGFIELD_SIGHT_A", -- or false: shown on the counter's weapon while focused, see below
    cameraPage = "...",      -- or on the menu: the item database shop layout page for the counter's camera
    -- the row's own fields for its style, see Item styles
    -- details shown while focused, see Details
    -- handlers: onSelect, onOption, onToggle, onInfo, onModify, onAdjust, onChange, onPrompt, onFocus, onBlur
}
```

`component` and `cameraPage` only matter in a menu a catalog item opens with `customize` at the
counter: see [Customizing a weapon](catalog.md#opening-and-closing).

### Game items

`itemDatabase` names an item of the game's item database (its name or hash, as `ITEMDATABASE` knows
it). The core reads everything the game knows about that item that a key can show, as v1 did,
and fills those keys wherever the item does not set them itself:

| Key | From the game |
| --- | --- |
| `label`, `description`, `image` | its UI data (`_ITEMDATABASE_FILLOUT_UI_DATA`): name, description, inventory icon |
| `effects` | its effects: health, stamina, dead eye, their cores and the horse's, with durations (overpowered ones level 11, gold cores 12) |
| `weaponStats` | its weapon effects (power, range, accuracy, fire rate, reload), summed the way the game's shop does, as plain bars |
| `warmth` | its clothing warmth tag (1..4), checked as the game's shop does. Outfits' `climate` is not filled: the game works it out from the outfit's pieces |
| `price` | its buy price, read as the game's shop does (`_ITEMDATABASE_FILLOUT_ITEM` on its acquire costs): the shop cost, else the gold cost, else free (`cash = 0`). Cash comes in cents, gold in hundredths of a bar, rounded down to whole bars as the game shows it. Only the amount: `was`, `label` and the rest are yours |

Each key is filled only where it shows: the image on styles with an image (tiles, inventory,
hair, coupon), the details on scenes that show them. A filled key never covers another: on the
`weapon` scene the game's description and warmth give way to its weapon bars (see the scene's
overlaps); your own keys are never dropped.

- Keys the item sets win, also when set later; unsetting one (`NativeShop.unset`) brings the
  game's value back. Getters return the filled values.
- Changing `itemDatabase` refills; so does changing the menu's `scene` or `style`.
- An item the game does not know gives one warning and fills nothing.
- When the UI data has no text, the label falls back to the item's alternative name, then to the
  text of its own key (the game's shops do the same). The description is the item's inventory
  description, as the game's shops and catalog write it, then the UI data's, then its item
  database description. In debug mode the "game gave this data" report shows both description
  keys and their texts. Some items are incomplete in the game itself (core
  test 15): `KIT_MOONSHINER_PROPERTY` has no text or textures, `CONSUMABLE_HORSE_CARE_PACKAGE`
  no textures or description (its tile shows white). Set those keys on the item yourself.
- The image's texture dictionary is requested when the item is read, and the shop waits for it
  (up to a second) when it opens, so icons do not show white.
- With debug warnings on (`NativeShop.SetDebug(true)`), entering a menu logs what the game gave for
  each of its game items: label, description, brand, catalog description, Read line count,
  category, effects, weapon stats, warmth, price, tags, UI data labels and every texture with its
  dictionary, type and whether it is loaded.
- Items the game tags `CI_TAG_ROLE_ALT_NAME` take their alternative name as label, as the game's
  shops do.
- The [catalog book](catalog.md#items) reads more from the same item: its catalog picture for each
  page layout, brand, catalog description and Read lines.

`NativeShop.GetItemDatabase(item)` returns everything the core read for an item (a copy), or nil
when the game has no such item, for resources that build their own rows from the game's data:

| Field | What it is |
| --- | --- |
| `label`, `description`, `image`, `effects`, `weaponStats`, `warmth`, `price` | what the keys above are filled with |
| `brand` | its brand label (`LABEL_TYPE_BRAND`), or nil |
| `catalogDescription` | the description the catalog shows (see the catalog spec), or nil |
| `readLines` | the catalog's Read lines, one per value of its `LABEL_TYPE_CATALOGUEDESC` localization |
| `catalogDict` | its catalog picture dictionary |
| `textures` | its texture entries: `{ dict, texture, type }` (`type` an unsigned hash such as `INVENTORY`) |
| `labels` | its UI data labels: `{ key, type }`, both unsigned hashes |
| `tags` | its tag list: `{ tag, type }` |
| `category` | its category hash (`CI_CATEGORY_...`), unsigned, or nil |
| `header` | true for items tagged `CI_TAG_ITEM_HEADER` (catalog section headers) |
- A `price` of the item's own replaces the game's whole price; `item:Update({ price = { was = 5 } })`
  merges into it as any patch does, so the game's amount stays.
- Everything not in the table stays yours to give.

### Game shop layouts

The game's shops build their menus from **shop layouts** in its item database, and its catalog
books lay out their pages from them too (`ST_GUNSMITH` is the Wheeler Rawson catalog's;
`ST_WEAPON_MOD_STORE` lists every weapon, each linking to a layout of its own with its
customization menus). `NativeShop.GetShopLayout(name or hash)` reads one whole, the way the game's
shop walks it, and returns it as plain data; build menus from it any way you like (the gunsmith
example has a main menu of its own whose weapons open the game's customization menus). It is read
once per resource.

```lua
layout = {
    id = "1A2B3C4D",                -- every hash below also comes as 8 hex digits, the id
    key = 0x1A2B3C4D,               -- the layout's hash
    roots = { "5E6F7A8B", ... },    -- root menu ids; the game picks one per use (buy, sell, ...)
    count = 12,                     -- how many menus were read
    menus = {
        ["5E6F7A8B"] = {
            key = 0x5E6F7A8B, id = "5E6F7A8B",
            label = "Revolvers",    -- the text of the menu's key, as the game labels its rows; nil when none
            type = 0x...,           -- the game's scene key hash (ITEM_LIST_WEAPON_STATS, ...)
            scene = "weapon",       -- that scene's name here; nil for a type the core does not know
            typeLabel = "...",      -- the text of its type key (an action's label, "Clean Weapon"); nil when none
            untyped = false,        -- MENU_TYPE_NONE or no type: catalog menus, and folders of other menus
            description = "...",   -- the text of its menudesc, the game's tooltip for its row; nil when none
            hidden = false,
            flags = 0,              -- view flags, see isShopLayoutShown
            children = { "...", ... }, -- sub-menu ids, shown as rows that open them
            pages = {               -- the game shows these as filter tabs
                {
                    key = 0x..., id = "...",
                    label = "Revolvers", -- the page key's text, or "All", "Color" or "Pattern" by its flags
                    layout = "FULLPAGE_LAYOUT_5", -- the catalog book layout (LIST_LAYOUT in shops); layoutHash otherwise
                    flags = 0,
                    all = false,    -- the game's "All" page: it lists no items, it shows every other page's
                    items = {
                        {
                            item = 0x..., id = "...", -- the item's hash, for itemDatabase
                            valid = true,  -- whether the item database knows it
                            bundle = false,
                            group = "WEAPON", -- WEAPON, WEAPON_MOD, WEAPON_DECORATION, AMMO, ... (groupHash otherwise)
                            category = 0x...,
                            remove = false, -- a "None" row: choosing it takes the weapon part off
                            link = { menu = 0x..., layout = 0x... }, -- a menu it opens, often in another layout
                        },
                    },
                },
            },
        },
    },
}
```

- Menu types map to [scenes](#scenes-which-details-each-one-shows) by their game key, plus
  `ITEM_LIST_COLOUR_PALETTE_COMBO` (`palette`), `REGION_LIST` and `RECEIVE_MAIL_MANAGEMENT`
  (`description`).
- Items link to menus of other layouts: a gunsmith's weapons each link to a layout of their own
  with the weapon's customization menus, one page per part (barrel, grip, sight, ...). Read the
  linked layout with `NativeShop.GetShopLayout(link.layout)` and find `link.menu` in its `menus`.
- Bounds: 256 menus per layout, 64 pages per menu and 256 items per page.
- A layout can have several roots: the game opens a shop at the one it needs (buying, selling, a
  certain outfit). A menu without a type and without pages, at any depth, is only a folder; the
  gunsmith example shows its menus in its place.
- `NativeShop.IsShopLayoutShown(menu or page)` says whether the game shows it to the player now,
  by its view flags: menus for one sex only, PlayStation, Ultimate Edition, not on PC, and event or
  pass content are hidden unless they apply or are unlocked; pages flagged for the Bounty Hunter
  expansion are hidden without it.

### Menus built from the item database

A row with `itemDatabaseMenu = { layout, menu }` opens a menu the core builds from the item
database: `layout` names one of its shop layouts and `menu` a menu in it (each by name, hash or
eight hex digits; `menu` defaults to the layout's first root). That menu, and every menu under it,
is made the way the game's shop shows it:

- its title is the layout menu's label, its subtitle the linking row's label (or its
  `itemDatabase` item's), its scene the menu's type ([inferred](#game-shop-layouts) for menus without
  one) and its tabs its pages;
- its sub-menus are rows that open them, folders (no type, no pages) are skipped, and menus and
  pages the game hides from the player ([isShopLayoutShown](#game-shop-layouts)) or with nothing
  to show are left out;
- a menu whose type is one of the game's actions (`ACTION_CLEAN_WEAPON`, `ACTION_CARE_HORSE`, ...)
  is a row that opens nothing: Select on it calls `onAction` with `event.action` set to the
  action's name; its label is the menu's text, else the action key's (`ACTION_CLEAN_WEAPON` reads
  "Clean Weapon");
- a sub-menu's or action's tooltip is its `menudesc` text (`description`);
- each page item is a row with `itemDatabase` set to it (adverts and bundles are left out); an item
  that links to a menu of another layout opens that one, built the same way;
- on palette scenes each page is one palette row, its items the swatches.

What the rows do is up to the menu that links: its `itemDatabaseMenus` table holds the handlers
of every menu built from its rows, and a `row` function to shape each row before it shows.

```lua
NativeShop.CreateMenu({
    id = "store",
    items = {
        { itemDatabase = "WEAPON_REVOLVER_CATTLEMAN", itemDatabaseMenu = { layout = 0x8389A880, menu = "WEAPON_MOD_MENU" } },
    },
    itemDatabaseMenus = {
        row = function(row, entry, linkedFrom) -- the row built, its layout entry, the linking row
            row.prompts = { select = "Buy" }
            return row
        end,
        onAction = function(event) -- Select on an action row: event.action = "ACTION_CLEAN_WEAPON", ...
        end,
        onSelect = function(event) -- also onFocus, onChange, onEnter, onLeave
            print(event.shopLayout.item, event.linkedFrom.itemDatabase)
        end,
    },
})
```

Handlers get two more fields: `event.shopLayout`, the layout entry of the row (its page item's
fields with `page`, `menu` and `layout`; for a palette row the swatch chosen; for onEnter and
onLeave the menu's own), and `event.linkedFrom`, the linking row (`menu`, `id`, `label`,
`itemDatabase`, `data`). A palette row's `data.swatches` lists the entries of its swatches.

### Names of hashes, for logs

`NativeShop.GetHashName(hash)` gives the game's name for an item database hash, or `0x` and eight hex
digits when it has none. `NativeShop.GetHashNames(list)` does a list of hashes (or an item's `tags`)
and `NativeShop.GetFlagNames(menu or page)` a menu's or page's flags. The core knows the names of the
game's enums in `native-shop/client/enums/` and native-lib's `shared/enums/` (menu types, page layouts and flags, menu view flags,
shop types, item groups, item tags, texture and tag types). Each is an `Enum` (native-lib's `NativeLib.Enum`):
`MenuTypes.MENU_TYPE_NONE` is a value, `MenuTypes:GetName(value)` its name, and attributes attach more
data to the values (`PageLayouts:GetCatalog(value)`). For every other name (items, categories,
menu and page keys), write a names file from a dump of the game's catalog:

```sh
lua5.4 tools/hash_names.lua path/to/catalog_mp.xml
```

It writes `resources/native-shop/client/names/catalog.lua`, which the core loads when it is there. The file
is for your own server only and stays out of the repository.

### Sale and new carry up

A row that opens a menu (`opens` or an inline `menu`) shows the sale icon when a visible row in
that menu is on sale, however many menus down, and otherwise the star when one is `new`. Sale
wins over new, since the two draw over each other. A row that sets `sale` or `new` itself (true
or false) keeps its own. The marks follow live changes: a row deeper down going on sale updates
the row on screen. Only rows the core knows count, so lazy menus and builder menus not yet
entered carry nothing up.

### Unseen items

`new = "unseen"` shows the star until the player focuses the row, as the game's shops do: on the
first focus the core sets the item's `new` to `false` (its star goes, and so does the one it
carried up) and emits the [`seen` event](#events). The core keeps nothing else: to keep an item
seen next time, save the event your own way (KVP, your server) and give the item `new = false`
when you build it again.

```lua
NativeShop.AddEventHandler("seen", function(e)
    TriggerServerEvent("store:seen", e.item.id)
end)
```

Setting `new = "unseen"` again brings the star back. Lazy items have no value to change: they get
the event on every focus until your `item(index)` builds them without `"unseen"`.

### Rows with nothing available

A row that opens a menu whose visible rows are all disabled shows grayed, and its Select is grayed
and does nothing, as the game's shops do with menus that have nothing for the player. It counts
however deep the menus go, and follows live changes: enabling a row down there brings the row
back on screen. Only plain lists count: builder and lazy menus, which have no rows until they are
entered, menus with `onEnter`, which may change their rows as they are entered, and menus with no
visible rows, which may be filled later, never gray a row. A row that sets `enabled` itself keeps
its own.

### Owned items

`owned = true` marks something the player already has, on any style, the way the game's shops
show it. What the item sets itself (`rightImage`, `tick`, its own `prompts.select`) wins.

- The price shows the game's "Owned" in place of the amount; the price's own `label` stays, and
  `price = false` still hides it.
- A tile gets the game's owned stamp (`rightImage`), a hair row its tick, and an inventory row
  its grayed tick.
- Select hides, unless the item's own `prompts.select` (or its chosen swatch's) gives it a label,
  for a "Wear" on something bought earlier.

### Quantity

`quantity = { value = 1, min = 1, max = 10 }` lets the player pick how many with left and right.

- Left and right step `value` between `min` (default 1) and `max` (default 99), and the Adjust
  prompt shows. An item with options, a palette or a slider steps those instead.
- With `value` above 1 the label reads "3x Canned Beans" and the price (`cash`, `gold` and `was`)
  is the total.
- Every event of the item carries `e.quantity`. A step runs `onChange` with `quantity` and
  `previous`, then emits `change`.
- On hair and coupon rows the number also shows on the image, as a plain `quantity = 3` does
  there.
- Set it from code with `item:Update({ quantity = { value = 1 } })`: the table merges, so `min`
  and `max` stay.

### Item methods

| Method | What it does |
| --- | --- |
| `item:Set(key, value)` | Changes one key. Detail tables (`price`, `info1`, ...) passed to `Set` replace the whole detail. Same as `item:Set<Key>(value)`. |
| `item:Update(patch)` | Several keys; detail tables merge key by key (`{ price = { cash = 2 } }` keeps `was`, `tokens`, ...). |
| `item:Get(key)` | Current value. Same as `item:Get<Key>()`. |
| `item:SetView(group, view)`, `item:ToggleView(group)`, `item:GetView(group)` | Its [view](#views-one-or-the-other) in a one-or-the-other group. |
| `item:Focus()` | Focuses it. |
| `item:Remove()` | Removes it from its menu. |
| `item:IsFocused()` | Whether it is the focused item on screen. |
| `item.id`, `item.menu` | Its id and its menu's handle. |

### Setters and getters

`Set` and `Get` exist for every key, plus one method per key: `SetTitle`, `GetTitle`,
`SetPrice`, `SetOnSelect`, and so on. They are made on the fly, so a key added later gets its
setter without anything else changing. Rules:

- `Set<Key>(value)` is exactly `Set("<key>", value)`, and `Get<Key>()` is `Get("<key>")`. The key
  is the method name without `Set`/`Get`, first letter lower case: `SetRightText` sets `rightText`.
- Named methods win: `SetItems`, `SetView` and the others in the tables above do what they say,
  not `Set("items")` / `Set("view")`.
- An unknown key works the same way as with `Set`: one warning naming it, and nothing else happens.

## Item styles (row templates)

A style picks the game's row template. **Styles mix freely within one height group** (run 8,
G10): any short styles together, as v1's text + stepper menus did, or any tall ones together.
Mixing short and tall rows in one list makes the UI jump back to the top on the first row after
the height changes, whatever the script does, so it is not supported: the core logs a warning
naming the menu (always, not only in debug mode) and shows the list anyway. Tiles only exist on
`grid`.

| Style | Game template | Height group | Picked automatically when |
| --- | --- | --- | --- |
| `text` | `GSUI_TEXT_LIST_ITEM` | short | default |
| `stepper` | `GSUI_STEPPER_LIST_ITEM` | short | the item has `options` |
| `palette` | `GSUI_PALETTE_LIST_ITEM` | short | the item has `palette` |
| `inventory` | `GSUI_INVENTORY_LIST_ITEM` | short | |
| `stable` | `GSUI_STABLE_LIST_ITEM` | short | |
| `saddle` | `GSUI_SADDLE_LIST_ITEM` | short | |
| `hair` | `GSUI_HAIR_LIST_ITEM` | tall | |
| `coupon` | `GSUI_COUPON_LIST_ITEM` | tall | |
| `business` | `GSUI_BUSINESS_LIST_ITEM` | tall | |
| `tile` | grid tile | grid | always, on `grid` (the only style there) |

Row fields per style. Every style has `label`. "Seen" is what the MVP showed for that field (D1);
the game field is listed so it can be checked.

| Style | Key | Type | Game field | Seen |
| --- | --- | --- | --- | --- |
| text | `rightText` | text | `rightRawText` + `rightLabelVisible` | text on the right |
| text | `icon` | image | `addIconTexture(Dict)` + `addIconVisible` | icon on the right, where the right text is (core test 2) |
| text, tile | `onHorse` | bool | `onHorse` | saddle icon (row: right; tile: bottom right) (G1, G2) |
| text, stepper, palette, inventory, stable, saddle | `sale` | bool | `uiItemSale` | sale icon on the left (G1); on text rows it draws over the star |
| stepper, inventory | `rank` | number | `rankLocked` + `rank` | lock badge with the rank on the right (G1) |
| text, stepper, palette, inventory, stable, saddle, hair, coupon, business, tile | `new` | bool, or `"unseen"` (see [Unseen items](#unseen-items)) | `uiItemNew` | star |
| text, palette | `equipped` | bool | `equipped` | tick |
| stepper | `options`, `value`, `wrap` | see [Adjustables](#adjustables-options-slider-palette) | `uiItemStepperText` + `uiItemStepperVisible` | stepper text |
| stepper | `stepperIcon` | image, or a list of images (one per option) | `uiItemTextureStepper*` | icon in the stepper's spot; the game uses it for dual-wield slots only. Replaces the option text. |
| stepper, palette | `icon` | image | `iconTexture(Dict)` + `iconVisible` | icon (palette: the color box) |
| palette | `palette` | see [Adjustables](#adjustables-options-slider-palette) | strip | |
| inventory | `price` | `{ cash = n }` or `{ gold = n }` | `price` + `useGoldPrice` | price |
| inventory | `locked` | bool | `locked` | lock |
| inventory | `owned` | bool (any style: see [Owned items](#owned-items)) | `owned` | grayed tick; with `equipped` the tick turns white (R22) |
| inventory | `equipped` | bool | `equipped` | only with `owned` |
| inventory | `slot` | image + `color` | `frontSlotTexture*` | colored tick |
| stable, saddle | `slot`, `addSlot`, `back` | image + `color` | `frontSlotTexture*`, `frontAddSlotTexture*`, `backTexture*` | `slot` on the left, `addSlot` over it on the left, `back` on the right (core test 2). On saddle rows the star draws over `slot`. |
| hair, coupon, business | `image` | image, or a generated swatch `{ generate = "<item>", ped = ... }` | `texture(Dictionary)` | large icon |
| hair, coupon, business | `text` | text | `itemDescriptionRaw` | text right of / under the label |
| hair | `tick` | bool | `tickVisible` | owned tick |
| hair, coupon | `quantity` | number, or a [quantity](#quantity) table (its `value`) | `not_script_data_int_3` | quantity on the image; left out = hidden (the UI's own default is 1) (G1) |
| hair, coupon | `full` | bool | `maxCount` | quantity in red, for "can't hold more" (G1) |
| coupon, business | `timer` | bool | `timeIconVisible` | clock |
| coupon, business | `color` | color name | `textColor` | label color |
| business | `progress` | number 0..1 | `Progress` | background bar |
| tile | `image` | image, or a generated swatch `{ generate = "<item>", ped = ... }` (what the game's own tiles show) | `texture(Dictionary)` | tile image |
| tile | `locked`, `equipped` | bool | `locked`, `equipped` | lock, tick (bottom right) |
| tile | `leftImage`, `rightImage` | image | `leftImage*`, `rightImage*` | small image on the left; big image bottom middle, where the game shows `{ "elements_stamps_text_en", "stamp_owned" }` on owned items (G2) |

An image is `{ "dict", "texture" }` or `{ dict = "...", texture = "..." }`. With `color` it is
`{ "dict", "texture", color = "COLOR_YELLOW" }`. The core streams in each image's texture dictionary itself, before
the menu shows: opening the shop and every move to another menu (Select into a menu, `go`, Back,
`home`) first run the menu's items builder and wait up to a second for the dictionaries of its
items' images and its details, and only then switch the scene. A dictionary that has not loaded
by then is named in a warning. An image set later, whose
dictionary is not loaded yet, is drawn as soon as it has loaded. The game's own dictionaries
(`generic_textures`, `menu_textures` and the stamps, `elements_stamps_text_en`) are loaded
whenever the shop opens.

Run 9 reconfirmed this table from a clean screen. An inventory row shows its price only with the
game's `forSale` on, which the core sets whenever `price` is given; `price = false` hides it, and
`cash = 0` shows "$0.00" on these rows (run 10). Not exposed: `uiItemSaleDictionary` and
`rankTexture` (both only break their icon), tile `rankLocked` (the same lock as `locked`).
Known overlaps, warned in debug mode: a coupon's `quantity` draws over its `timer` clock; on text
rows the star (`new`) and `sale` share a spot, and so do `rightText`, `icon`, `onHorse` and
`equipped` (core tests 1 and 2); on saddle rows the star draws over `slot`.

Text rows show the raw text when one is given and the label key otherwise; the MVP found that an
empty raw string wipes the label (D1L). The core handles this: you only ever set `label`.

## Details (panels)

Details are item keys (with fallbacks in the menu's `details`). Each shows only on scenes that
have that panel; see the [scene table](#scenes-which-details-each-one-shows). The core sets every
visibility flag the scene needs (`FooterVisible`, `SplitterVisible`, `ItemTooltipVisible`,
`StatsVisible`, `price_details.visible`, ...), including the ones that work backwards on some
scenes, from which details the focused item has. Setting a detail to `false` hides it. Some
details share a spot and show one at a time; which one is a [view](#views-one-or-the-other).
The footer's divider (`SplitterVisible`) shows whenever the footer shows anything, the tooltip
included, on every scene, as the game's own shops do. The price footer's left text is the price's
`label`.

| Key | Value | Game fields |
| --- | --- | --- |
| `tooltip` | text | `Scene.ItemTooltip` + `ItemTooltipVisible` |
| `description` | text, or `{ text = "...", dimmed = true }` | `Scene.ItemDescription` |
| `info1`, `info2` | `{ text = "...", icon = image, align = "left"\|"center", color = "COLOR_..." }` (`color`: `info1` only, and only the `menu` scene draws it, on the icon; debug warns elsewhere) | `Scene.ItemInfo1/2` |
| `warmth` | 0..4, or `{ level = 2, dimmed = true }`: dimmed grays the text and fades the icon | `Scene.ItemWeather` |
| `climate` | `"hot"`, `"average"`, `"cold"` or `"all"`, or `{ rating = "cold", dimmed = true }`: dimmed grays the text only, the climate icons have no faded look. Never shown with `warmth`: when both are set, warmth shows (debug warns) | `Scene.OutfitWeather` |
| `price` | see below; filled by `itemDatabase` | `Scene.price_details` |
| `horseStats` | `{ speed = bar, acceleration = bar, handling = text }` | `Scene.HorseSpeed*`, `HorseAcc*`, `HorseHandling` |
| `horseInfo` | `{ type = text, breed = text, coat = text, gender = text }` | `Scene.HorseType/Breed/Coat/Gender` |
| `vehicleStats` | `{ maxSpeed = text, acceleration = text, steering = text }` | `Scene.Vehicle*` |
| `vehicleDescription` | text | `Scene.VehicleDescription` |
| `weaponStats` | `{ power = w, range = w, accuracy = w, fireRate = w, reload = w }` | `Scene.Weapon*` |
| `saddleStats`, `stirrupStats` | list of stat rows, see below | `Scene.SaddleStats` / `StirrupStats` lists |
| `recipe` | `{ entries = {...}, buyers = {...}, title = "ingredients"\|"info"\|"buyers" }`, either list or both | recipe lists + `Scene.Recipe*` |
| `effects` | `{ health = effect, stamina = effect, ... }` | `GenericShop.Effects` |
| `business` | `{ text = "...", materials = image, production = image, goods = image }`. The three icons always show: one left out shows the game's own trader icon. The panel brings its own divider, so the scene's divider stays off while it shows | `Scene.Business` |
| `slider` | see [Adjustables](#adjustables-options-slider-palette) | `Scene.Slider*` |
| `infoBoxTitle` | text | `GenericShop.InfoBoxName` + `InfoBoxVisible` |

**Horse icons.** The health and stamina cores and the bonding icon above the horse stats (and on
the horse card) are the game's own data `playerInfo.horseInfo`, and always show the horse the
player last rode; the core cannot change them. Core tests 7 to 9 tried giving the game a horse
ped every frame as its shops do (`N_0x3FE4FB41EF7D2196`), making it the owned mount or an owned
animal, setting its bonding level, and seating the player on it for a moment: none changed the
icons, and script cannot reach `playerInfo` ([game-ui.md](../notes/game-ui.md#horse-icons)).

**Price.** One of `cash` (dollars, `12.5` shows $12.50) or `gold` (whole bars). Plus, all optional:
`was` (old price, struck through), `tokens` (number), `locked` (lock icon), `rank` (rank badge,
number), `affordable = false` (dims every part of the price, tokens too), `dim = true` (dims
the cash or gold amount but not the tokens: game field `canBuy`, run 12), `label` (text left of the price, `purchaseLabel`, G4; without `label` every price, `text` ones too, gets the game's own "Price", `IB_PRICE`; `label = ""` leaves it empty), or
`text = "Owned"` to show text instead of a price. `was` is in the same currency as the price
(for gold the core writes `modifiedPriceGold` only, run 10).
`cash = 0` shows "Free". The core writes cents and the right visibility flags (C7, C12).
On the row (layout LC7), the inventory row has only the cash or gold amount: `tokens` and "Free"
show in the footer alone (the row reads "$0.00"), and a `text` price is the right text of a row
that has one, which turns a priced row with no `style` into a text row; a row whose template
changes this way is asked for again.

**Bars** (`speed`, `acceleration`): a number 0..10 (white pips) or `{ value, min = 0, max = 10,
capacity, equipment }`. `equipment` adds yellow pips after the value, up to the equipment value
(what the horse's gear adds); `capacity` adds gray pips up to the capacity (the most it can
reach). Either is a number or `{ value, min, max }`; a value at or below `value` adds nothing (G13).

**Weapon stats** (`w`): a number 0..100, a new weapon's stat as a white bar, or
`{ value = 45, current = 30, preview = 60 }`:
- `value` is the stat at the weapon's full potential.
- `current` is what is left as the weapon wears (dirt): white up to `current`, gray from there up
  to `value`, the part cleaning brings back. Defaults to `value`. Dirt wears every stat, fire rate
  too (layout LC14; the game's `pmhelp_combat_condition`: slower cocking).
- `preview` is the stat with a change the player is looking at, such as another scope. Higher
  than `value`: the gain shows gray up to `preview`. Lower: the white bar stops at `preview` and
  the loss shows red up to `value`.

The game draws white up to `New`, gray up to `Value` and red from `Value` up to `Diff` (G12,
run 12); the core works those out. A stat at 0 grays its label.

**Stat rows** (saddle, stirrup): `{ label = "Weight", text = "Light" }` or `{ label = "Comfort", bar = 60 }`,
plus `icon`, `endIcon` (image with `color`) and `red`. `bar` is 0..100 and shows as 10 pips;
use `text` or `bar` on a row, not both, since they draw in the same spot (C11). With `bar`:
`equipment` (0..100, yellow pips after the bar) and `capacity` (0..100, faded pips up to it).
`red = "value"` turns the value red, `red = "row"` the whole row; default white (runs 10, 11:
game fields `isActive` and `isRowActive`, which the core writes false otherwise). Saddle and
stirrup stats are a [view](#views-one-or-the-other); stirrup stats also show `horseStats` bars (D8).

**Recipe**: `entries` lists ingredients, `buyers` lists buyers. An item may have both: they share
one spot, as the game's moonshine shop shows them, and Option switches between them (the
`recipeList` [view](#views-one-or-the-other)). `title` picks the footer title, one of the game's
three: `"ingredients"` (`SHOP_INGREDIENTS_TITLE`), `"info"` (`SHOP_INFO`) or `"buyers"`
(`SHOP_BUYER_TITLE`); by default the title of the list shown. The recipe and the description
share the screen too (the `recipe` view): Info switches to the description, under the title
"Info", as the game's shops do. In the recipe view the price footer is off (`Scene.FooterVisible`
false), as in the game. An entry is
`{ name = "Hide", image = image, count = 2, enabled = true }`. `enabled = false` fades the image,
`count = false` hides the count, and `hidden = true` leaves the entry's image out (the images
close up; game field `inUse`, run 12). A buyer is `{ name = "...", image = image }`.
The footer has room for 4 entries; more fall off screen.

**Effects**: keys `health`, `stamina`, `deadeye`, `healthCore`, `staminaCore`, `deadeyeCore`,
`healthHorse`, `staminaHorse`, `healthCoreHorse`, `staminaCoreHorse`. An effect is a level
number or `{ level = 2, duration = 1..4 }`. On the `effects` scene, effects and info 1/2,
warmth and climate are [one or the other](#views-one-or-the-other). Each key writes the
UI field of the same name: `health` is the bar, `healthCore` the core.

### Clashing details

The UI does not make room: some combinations draw on top of each other or push the prices off
screen (D10). The core does not block them, because what fits depends on the item. Debug mode
warns when an item sets a known clashing pair:

| Scene | Clash |
| --- | --- |
| `palette` | stats cover the palette strip |
| `saddle` | stats cover `info2` |
| `weapon` | `description`, `info1`, `info2`, `climate` and `warmth` cover the weapon bars (core test 1): this scene's text details fit only on items without `weaponStats` |
| `menu` | `business` covers the `info1` icon and clashes with `description` |
| `effects`, `weapon` | a long `tooltip` plus every stat: prices pushed off screen |

## Scenes: which details each one shows

Names describe what the scene shows; the game's key is listed for reference only. From 07 and
09. "Tabs" marks scenes with a tab bar. `tooltip` shows on every scene but `horse_infobox`.

| Scene | Game key | Tabs | Details |
| --- | --- | --- | --- |
| `menu` | `MENU_LIST` | | `description`, `info1` (icon only), `business` |
| `horse_menu` | `MENU_LIST_HORSE_STATS` | | horse (stats/info), `price` |
| `weapon_menu` | `MENU_LIST_WEAPON_STATS` | | `weaponStats` |
| `weapon_tabs` | `WEAPON_MANAGEMENT` | yes | `weaponStats` |
| `price_list` | `MENU_STYLE_SELECTOR` | yes | `price` |
| `stat_list` | `ITEM_LIST` | yes | stat rows (saddle/stirrup), `price` |
| `description` | `ITEM_LIST_DESCRIPTION` | yes | `description`, `info1`, `info2`, `warmth`, `climate`, `price` |
| `description_no_tabs` | `COUPON_MANAGEMENT` | | as `description` |
| `description_no_price` | `CLOTHING_MODIFY` | | `description`, `info1`, `info2`, `warmth`, `climate` |
| `description_price` | `BOUNTY_MANAGEMENT` | | `description`, `price` |
| `image_description` | `ITEM_LIST_TEXTURE_DESCRIPTION` | yes | `description`, `info1` (icon only) |
| `effects` | `ITEM_LIST_RPG_STATS` | yes | `description`, `price`, and effects or info (`info1`, `info2`, `warmth`, `climate`) |
| `recipes` | `ITEM_LIST_RECIPES` | yes | recipe (entries/buyers) or info (`description`, `info1`, `info2`, `warmth`, `climate`) |
| `slider` | `ITEM_LIST_SLIDER` | yes | `slider`, `price` |
| `palette` | `ITEM_LIST_COLOUR_PALETTE` | | palette strip, stat rows (saddle/stirrup), `price` |
| `grid` | `ITEM_GRID` | yes | `description`, `info1`, `info2`, `warmth`, `climate`, `price` (tiles only) |
| `horse` | `ITEM_LIST_HORSE_STATS` | | horse (stats/info), `price` |
| `horse_sell` | `ITEM_SELL_LIST_HORSE_STATS` | | horse (stats/info), `price` |
| `horse_manage` | `HORSE_MANAGEMENT` | | horse (stats/info), `price` |
| `vehicle` | `ITEM_LIST_VEHICLE_STATS` | | vehicle (stats/description), `price` |
| `vehicle_manage` | `VEHICLE_MANAGEMENT` | | vehicle (stats/description), `price` |
| `weapon` | `ITEM_LIST_WEAPON_STATS` | yes | `description`, `info1`, `info2`, `warmth`, `climate`, `weaponStats`, `price` |
| `saddle` | `SADDLE_MANAGEMENT` | | `info2`, stat rows (saddle/stirrup), `price` |
| `outfit_infobox` | `CLOTHING_STAT_INFO_BOX` | | no list; `infoBoxTitle`, `climate`, `price` |
| `horse_infobox` | `HORSE_STAT_INFO_BOX` | | no list; `infoBoxTitle`, horse (stats/info), `price` |

The three horse scenes and the two vehicle scenes read the same fields; the game uses them for
buying, selling and managing, and their frames may differ. Three game keys are left out because
they open a screen already listed: `ITEM_LIST_COLOUR_PALETTE_COMBO` (`palette`), `REGION_LIST`
and `RECEIVE_MAIL_MANAGEMENT` (`description`).

`menu` has no price: its price template is not registered in the shop flow, so it never shows
(C3, G5). "(a/b)" marks a [view](#views-one-or-the-other): one at a time.

## Views: one or the other

Some panels share one spot on screen and show one of two things. Each such pair is a **view
group**; the item says which view it shows, and switching is one method call, so it fits on a
prompt.

| Group | Views | Scenes | Game field |
| --- | --- | --- | --- |
| `horse` | `"stats"` (`horseStats` bars) / `"info"` (`horseInfo` labels) | `horse_menu`, `horse`, `horse_sell`, `horse_manage`, `horse_infobox` | `AltHorseStats` |
| `vehicle` | `"stats"` (`vehicleStats`) / `"description"` (`vehicleDescription`) | `vehicle`, `vehicle_manage` | `AltVehicleStats` (run 3) |
| `effects` | `"effects"` / `"info"` (`info1`, `info2`, `warmth`, `climate`) | `effects` | `Scene.FooterVisible`, reversed on this screen (run 3) |
| `stats` | `"saddle"` (`saddleStats`) / `"stirrup"` (`stirrupStats` + `horseStats` bars) | `stat_list`, `palette`, `saddle` | `SaddleStatsVisible` / `StirrupStatsVisible` (D8) |
| `recipe` | `"recipe"` (`recipe`) / `"info"` (`description`, `info1`, `info2`, `warmth`, `climate`) | `recipes` | `RecipeInfoVisible`, `FooterVisible`, `RecipeTitle` |
| `recipeList` | `"entries"` (`recipe.entries`) / `"buyers"` (`recipe.buyers`) | `recipes` | the recipe list and `RecipeTitle` |

**Info and Option switch views by themselves**, as the game's shops do: on a focused item that
has data for both views of a group, Info toggles `horse`, `vehicle`, `effects` and `recipe`, and
Option toggles `recipeList` while the recipe shows. The prompt shows by itself, labeled with the
game's name for the view a press switches to: "Info" (`SHOP_INFO`) from stats, effects or the
recipe, "Stats" (`SHOP_STATS`) or "Recipe" (`SHOP_RECIPE`) back from info, and "Buyers"
(`SHOP_BUYER`) or "Recipe" for the lists. A label of your own in `prompts`, or hiding the prompt,
wins as always. A prompt of your own that switches the same group (such as Toggle calling
`CreateViewToggle("horse")`) would show beside it, so debug mode warns about it. An `onInfo`/`onOption` handler on the item or menu turns this off for that
prompt, and the menu key `autoToggle = false` turns it off for the whole menu. `stats` has no
game prompt, so it only switches from your own handler.

- Set it in the definition with `views = { vehicle = "description" }` on an item, or on the menu
  for every item. Without it, the first view that has data shows.
- Switch it with `item:SetView("vehicle", "description")`, `item:ToggleView("vehicle")` or
  `item:GetView("vehicle")`. The menu has the same methods, for items that do not choose their own.
- `NativeShop.CreateViewToggle(group)` returns a ready-made handler that toggles the focused item:

```lua
prompts = { toggle = "Show description" },
onToggle = NativeShop.CreateViewToggle("vehicle"),
onChange = function(e) -- also fires for views, with e.view and e.group
    if e.group == "vehicle" then
        e.item:SetPrompts({ toggle = e.view == "stats" and "Show description" or "Show stats" })
    end
end,
```

Switching while on screen is a single write, and every group switches cleanly live (G9, and from
the Toggle prompt in R15).

## Prompts and handlers

### Prompts

```lua
prompts = {
    select = "Buy",                          -- label: shown and enabled
    option = { label = "Sell", hold = true }, -- hold-to-confirm
    toggle = { label = "Equip", enabled = false }, -- grayed out, fires nothing
    info = false,                            -- hidden
    modify = "Rotate",
    adjust = "Color",
    back = "Leave",
}
```

- A prompt is `false` (hidden), a label, or `{ label, enabled = true, visible = true, hold = false }`.
- Item `prompts` override the menu's key by key while that item is focused.
- Defaults: `select` shows the game's "Select" only where Select does something (an `onSelect`
  on the item or menu, or `opens`/`menu`); `back` shows the game's "Back", or "Exit" on the
  first menu; `adjust` shows on items with options, a palette, a slider or an `onAdjust`
  (item or menu). The others stay hidden until given a label. A label given in `prompts` always
  shows.
- On a disabled item (`enabled = false`) Select, Option and Toggle show grayed and fire nothing;
  Info, Modify and Adjust keep working (core test 1).
- Back works only while its prompt shows and is enabled: `back = false` or
  `back = { label = "Back", enabled = false }` makes pressing Back do nothing, so a menu can offer
  its own way out (`onSelect = NativeShop.GoBack` on a row). Holding Back still closes the shop
  unless the shop or the menu turns `holdToClose` off; the player's own Off pick doesn't count on
  such a menu (menus 2, PS5).
- `hold` works on `select`, `option` and `toggle` only (the UI has no held variant for the
  others). A held prompt fires the same handler as the plain one, once the hold completes (E2).
- Info and Option show by themselves on items with two [views](#views-one-or-the-other) to switch
  between.
- `modify` cannot work on scenes with tabs, because the tabs take the same buttons (E1); the
  core hides it there and debug mode warns.
- Labels are any string; no label keys are needed.

**Key prompts.** Three more names are script prompts on fixed controls the seven leave free:
controls the game's shops put their own script prompts on that draw over the shop menu in game
([notes/shop-prompt-keys.md](../notes/shop-prompt-keys.md)).

| Prompt | Control (keyboard / pad) | Draws | The game's shops use it for |
| --- | --- | --- | --- |
| `secondaryLeft` | `INPUT_GAME_MENU_TAB_LEFT_SECONDARY` (Z / LT) | standing still and walking | the horse shop's Zoom Out (`shop_horse_shop`) |
| `secondaryRight` | `INPUT_GAME_MENU_TAB_RIGHT_SECONDARY` (X / RT) | standing still and walking | the horse shop's Zoom In |
| `stick` | `INPUT_GAME_MENU_LS` (Left Ctrl / LS) | standing still only | Offers & Rewards, Pay Bounty (online shops) |

`INPUT_SHOP_CHANGE_CURRENCY` (Use Gold) and `INPUT_INSPECT_ZOOM` (the wardrobe's View) draw no
script prompt over the shop in either mode, so they are no key prompts. The mouse wheel
(`INPUT_GAME_MENU_SCROLL_FORWARD` / `_BACKWARD`) draws in both modes but scrolls a long list, so
it is none either.

```lua
prompts = {
    stick = { label = "Offers & Rewards", hold = true },
},
onPrompt = function(e)
    if e.prompt == "stick" then
        showOffers()
    end
end,
```

- A key prompt takes an extra prompt's values but `control` (a `control` key fails the check);
  everything below about extras holds for key prompts too.

**Extra prompts.** Any other name in `prompts` is an extra prompt: a prompt on a control the
caller gives, drawn next to the seven.

- An extra prompt is `false` (hidden), a label, or `{ label, control, enabled = true,
  visible = true, hold = false, order = 0 }`. `control` (the control's name) is required where the
  extra is first given; an item or swatch that gives only a label or `enabled` keeps the control
  its menu gave, so `prompts = { gold = false }` on one item hides the menu's extra there.
- `hold = true` makes it a hold prompt; the handler runs once the hold completes.
- Extras show in `order` (lower first), then by name.
- Using one plays `SELECT` (`HUD_SHOP_SOUNDSET`), since the game plays no sound for a script
  prompt and its shops play `SELECT` for a press they take (`shop_general` 14832), then runs the
  item's `onPrompt`, else the menu's, with `e.prompt` set to its name, and emits `prompt`. A
  grayed out extra, or one pressed while the menu or row is busy, does nothing and plays nothing. `onPrompt` is only for key and extra prompts; the seven keep their own handlers.
- Extras get the priority the game's shops give theirs (3, critical) and prompt type 0: while
  the shop is open the core lets only prompts of type 0 show, so world prompts stay hidden.
- While the player can walk (`allowWalking`) only Z / LT and X / RT draw on keyboard and pad;
  the mouse wheel, `INPUT_WHISTLE` and `INPUT_RELOAD` draw on keyboard only (and whistle and
  reload still act), and the rest don't draw. Debug mode warns once per menu about the extras
  off Z and X on a menu where the player can walk.
- They show only while the shop does, not while a screen is being built or the player types on
  the [keyboard](#keyboard). Use a key prompt where one fits: the game draws a script prompt only
  on a control the shop's control context reaches, an extra on a menu control the seven use
  fights the shop for it, and none of the controls the core turns off while the shop is open
  works.
- An extra with no control anywhere is left out (debug mode warns).

### Handlers

| Handler | On | Called when | Extra in `e` |
| --- | --- | --- | --- |
| `onSelect` | item, menu | Select is used | |
| `onOption` | item, menu | Option is used | |
| `onToggle` | item, menu | Toggle is used | |
| `onInfo` | item, menu | Info is used | |
| `onModify` | item, menu | Modify is used | `direction` (-1 or 1) |
| `onAdjust` | item, menu | left or right on the row (the Adjust prompt) | `direction` (-1 or 1) |
| `onChange` | item, menu | an option, palette, slider value or view changes | `value`, `previous`, `option`; for views `group`, `view` |
| `onPrompt` | item, menu | a [key or extra prompt](#prompts) is used | `prompt` (its name) |
| `onFocus` / `onBlur` | item, menu | the item gets or loses focus | `value` on a palette row: its chosen swatch |
| `onEnter` / `onLeave` | menu | the menu is shown or left | `from` / `to` (menus) |
| `onTab` | menu | the tab changes, by the player or `menu:SetTab(...)` | `tab`, `previous` |
| `onTick` | menu | every `tickInterval` ms (default 1000, 0 for every frame) while the menu shows; first one interval after it is entered | `tick` (1, 2, ... since entered) |

**Timers.** Use `onTick` for anything that updates a menu over time (a clock, a countdown, a value
from the server). It runs only while its menu is the one on screen, never while another menu
shows, the shop is hidden or closed, or a new screen is being built, and a tick that is still
running (it may `Wait`) is skipped rather than stacked, as v1's `Tick`/`TickMs` did. Your own
threads still work, but they run whether the shop is open or not, and their cost is yours.

The item's handler runs first; the menu's runs when the item has none. `opens`/`menu` on an item
act on Select only when the item has no `onSelect`.

Every handler gets one table `e`: `e.menu`, `e.item` (handle, `nil` for lazy items), `e.index`
(position in the list), `e.data` (the item's `data`), `e.context` (from `open`/`go`), plus the
extras above. Handlers run in their own thread in your resource, so they may `Wait`, call your
server, and so on; the shop keeps running meanwhile. Their return value is ignored: to react, call
methods (`e.item:Update(...)`, `e.menu:Focus(...)`, `NativeShop.Close()`). Every method works from
inside a handler, before and after a `Wait`: each change shows on the next frame, so a handler
can show "Buying..." at once and the result when the server answers. If the menu was left or the
shop closed meanwhile, the change is still stored and shows when the menu is next on screen.

### Busy while a handler runs

From a prompt press until its handler returns, its menu is busy, as the game's shop is while a
transaction is pending: every prompt and extra prompt hides, every control is off
(`DisableAllControlActions(2)` and `UiPromptDisablePromptsThisFrame()` each frame, holding Back
included), and the game's busyspinner shows the busy's text, "Processing" (`SHOP_PROCESSING`)
unless set, with its progress after it. A second press cannot buy twice or open a menu halfway
through. Its rows gray out as disabled rows unless it is cancelable, and a busy row that can't
be canceled grays out too. The controls go off and presses are ignored from the press on; the
hidden prompts (and `UiPromptDisablePromptsThisFrame`), the grayed rows and the spinner wait
`showDelayMs`. A cancelable busy hides its prompts but Back, reading Cancel, at once. A cancelable busy menu turns off only movement and the menu controls instead of
every control, so the shop's Back prompt stays for Cancel; a focus move the UI still makes (the
arrows, the mouse wheel) is moved back to the focused row.

The `busy` key, on a menu, a row or one prompt (the innermost wins, then `Config.busy.scope`),
says what a press makes busy: `"menu"` (the default), `"item"` (only the pressed row), `false`
(nothing; every press runs the handler) or `{ scope, text, cancel, spinner, showDelayMs }`.

- **A busy row** hides its prompts but Back while it has focus, and turns off its left/right
  steps and typing; the player can move around, use other rows and leave. Its progress shows as
  the right text on text rows, the bar on business rows, or the tooltip on other styles, once it
  has a value. Until then the spinner shows the busy's text while the row has focus. With
  `spinner = true` the spinner shows the progress too, and the row shows none (it still grays
  when it can't be canceled). The spinner
  and the grayed rows wait the busy's `showDelayMs` (`Config.busy.showDelayMs`, 250 ms, unless
  set) from its start; focus reaching a busy row later shows its spinner at once. Controls go off and presses are ignored at once. A busy row outlives the menu and the shop and ends
  only when its handler returns, `busy:Finish()`, its `durationMs`, a cancel, or its resource
  stopping.
- **Canceling**: with `cancel` (true or a label), Back reads Cancel. A cancelable busy menu shows
  only Back and keeps navigation off. Pressing it ends the busy, shows "Canceled." on the row
  until the handler shows a result, and `busy:IsCanceled()` turns true.
- Every prompt handler's event has `event.busy`, the handle of its press's busy (nil with `busy =
  false`): `Set(value, text)`, `SetText(text)`, `IsCanceled()`, `IsActive()`, `Finish()`.
- `menu:StartBusy(options)` and `item:StartBusy(options)` start one from script, with `text`,
  `cancel`, `spinner` (rows), `showDelayMs`, `max`, `durationMs`, `remaining`, `onCancel` and `onDone`. A menu
  or row has one busy at a time: a new one ends the old, so `item:StartBusy` in a handler takes
  over from the press's busy.
- Only prompt handlers (`onSelect`, `onOption`, `onToggle`, `onInfo`, `onModify`, and `onPrompt`
  for [extra prompts](#prompts)) make anything busy; `onFocus`, `onChange`, `onAdjust`, `onTick`
  and the rest do not. A validate function that waits makes its input row busy, and a guard that
  waits the menu on screen.
- Busy menus end when the shop closes or hides. `NativeShop.IsBusy()` tells whether the menu on
  screen is busy; `menu:IsBusy()` and `item:IsBusy()` ask about one menu or row.
- Methods work as always while it is busy.

**Waiting for something.** Wait for a condition rather than a fixed time: `NativeShop.Close()` and
`Hide()` return before the shop has gone, so `NativeShop.WaitFor(function() return not
NativeShop.IsOpen() end, 5000)` before opening another; a card shows a moment after `ShowCard()`, so
`NativeShop.WaitFor(NativeShop.IsCardShown, 10000)`. Give every wait a timeout and check what it
returns. A plain `Wait(ms)` is for a time that is the point (a card shown for 4 s, a stand-in for a
server's reply).

Because a function is a value, the module functions work as handlers directly:
`onSelect = NativeShop.Close`, `onSelect = NativeShop.GoBack`, `onSelect = NativeShop.Hide`.

## Adjustables: options, slider, palette

Left/right on a row fires one game event, on every row. The core turns it into a value change
on rows with options, a palette or a slider and calls `onChange` after the screen is updated;
to refuse a change, set the value back in the handler. Then, on any row, `onAdjust` runs with
`direction` -1 or 1, so a row with nothing to adjust can still use left and right (as v1 did).
A grayed Adjust prompt (`adjust = { enabled = false }`) blocks both.

**Options** (stepper rows): `options = { "Small", "Medium", "Large" }`, `value = 2` (1-based,
default 1), `wrap = true` (default; `false` stops at the ends). `e.option` is the text of the new
value. Confirmed in D3.

**Slider** (`slider` scene): `slider = { value = 4, max = 10, reachable = 8 }`. `max` is the
pips shown, `reachable` the highest the player can go (pips above it are gray). The value stays
within 1..`reachable`. Confirmed in D5.

**Palette** (palette rows, on any scene; the strip shows on the `palette` scene only):

```lua
palette = {
    value = 3,  -- 1-based
    swatches = {
        { "swatches", "swatch_red", name = "Red" },
        { "swatches", "swatch_blue", name = "Blue", owned = true },
        { "swatches", "swatch_gold", name = "Gold", locked = true, new = true,
          prompts = { select = "Unlock" } },
    },
},
```

Each item has its own swatches and value. The screen has one strip, so the core loads it with the
focused item's palette: rebuilt in the order the MVP proved (D4, run 7) only when the swatches
differ from what is shown, otherwise only the index is written. Left/right writes the index only,
which does not flicker. A mouse click on a swatch carries the swatch number; the UI moves the
highlight itself but not the name or counter, so the core writes the index, name and counter
(run 10). The row's `icon` follows the chosen swatch unless the item sets its own. Off the
`palette` scene left/right changes the value and the row's color box only.

A swatch's `prompts` override the item's while it is chosen, and a `locked` swatch grays Select
unless its own `prompts.select` says otherwise. `onSelect` on a palette row gets `e.value`, the
chosen swatch. Select on a palette row reaches the script with its own hash (`0xD47D24A1`) and
the swatch's index; the game's shops treat it as Select on the focused row, and so does the core
(core test 2).

### Generated swatches

```lua
{ generate = "CLOTHING_ITEM_M_BANDOLIER_000_TINT_001", ped = "male", name = "Tint 1" }
```

In place of `{ "dict", "texture" }` a swatch can name an item (`generate`, its name or hash)
whose swatch the game draws, as the game's shops and v1 do (`GenerateSwatchTexture` into the
40-slot swatch dictionary the core creates when the shop opens). `ped` is `"male"`, `"female"`
or `"horse"`; left out, the player's ped decides male or female. The menu's `swatches` key picks
when they are made: `"focus"` (default) as the item gets focus and its rows come into view,
`"open"` all of the menu's at once when it opens. Slots are reused least recently used first;
more than 40 at once logs a warning and the rest show no texture. Makeup swatches (v1's second
generator) are not supported.

## Tabs

```lua
tabs = {
    { id = "all", label = "All", all = true },
    { id = "food", label = "Food" },
    { id = "tools", label = "Tools" },
},
items = {
    { label = "Beans", tabs = { "food" } },
    { label = "Hammer", tabs = { "tools" } },
    { label = "Lantern" },  -- no tabs: shows on every tab
},
```

- A tab shows the items listing its id, items with no `tabs`, and everything when `all = true`.
- A tab with no visible item of its own (one listing its id; any item for an `all` tab) is left
  out of the tab bar, as the game's shops do: items with no `tabs` do not keep a tab. It comes
  back when one shows; the page is built again when that happens while it is on screen. Lazy menus
  keep every tab. When no tab has an item, all of them show.
- Only scenes marked "Tabs" in the [scene table](#scenes-which-details-each-one-shows) have a
  tab bar; elsewhere `tabs` is ignored (debug warning).
- The MVP confirmed 3, 4, 5, 6 and 8 tabs (D7, G8); 2 is reconfirmed in run 9 (R17).
- The subtitle line is the current tab's label, written when the menu opens (run 8 showed the
  scene name until the first switch) and again on every switch. Switching tab keeps one focus
  per tab and runs `onTab`.
- `menu:SetTab("tools")` (or `menu:Set("tab", "tools")`) switches tab from script and runs
  `onTab` too; `menu:GetTab()` (or `menu:Get("tab")`) reads it.

## Navigation

- **Into a menu**: an item with `opens = "id"` (or a handle, or `"resource:id"`), or an inline
  `menu = { ... }`, goes there on Select. From script: `NativeShop.GoTo(menu, opts)`.
- **Into another resource's menu**: while the resource in `opens = "resource:id"` is not started,
  the row shows grayed with the game's tooltip `MPC_ACTION_NOT_AVAILABLE` ("This option is not
  available right now.", in red (`~COLOR_RED~`), replacing its own),
  and Select shows grayed and does nothing, as on a disabled item. The row comes back, with its
  own tooltip, as soon as that resource starts, live while the shop is open. Rows opening the
  same resource's menus are never grayed this way.
- **Never to an empty screen**: a menu gone to that has no visible rows once its builder ran (a
  list scene, not lazy with rows to come) does not open; the player stays where they are and debug
  mode warns. Menus opened as the shop's first menu still open.
- **Back** returns to the previous menu with its focus restored (A3, A4). On the first menu it
  closes the shop. Holding Back closes from anywhere unless `holdToClose = false` (the player's
  Off pick counts only where Back works); where it is off, the game reports the long hold as one Back when the key is let go (menus 1, PS3, PS4). A
  hold that asks a menu's `canLeave` (a confirmation shows) does nothing more, its release
  included; a new hold while the guard waits closes at once (MB46, MB47).
- **Deep open**: `NativeShop.Open("rifles", { path = { "store", "weapons" } })` shows `rifles` at
  once, with `store` and `weapons` behind it for Back (A4). Inline menus get their parents as the
  default path.
- **Focus**: `menu:Focus(id or position)`, `item:Focus()` (A7). Re-entering a menu focuses where
  the player last was on it, also when `NativeShop.Open` opens it again after the shop closed
  (lists 1), unless `opts.focus` says otherwise. The first time, a menu (and each of its tabs)
  focuses its first item that is not disabled, as the game's shops do; lazy
  menus start on their first item.
- **Hide and resume**: `NativeShop.Hide()` closes the UI but keeps the stack and focus;
  `NativeShop.Resume()` reopens exactly there (A5). `NativeShop.Open()` on a hidden shop starts fresh.
- **Home**: `NativeShop.GoHome()` goes to the first menu of the stack.

### Opening with a key

Any menu can open from gameplay with a key, besides `NativeShop.Open()` from script:

```lua
local unbind = NativeShop.BindKey("store", {
    control = "INPUT_PHOTO_MODE",    -- required: the control's name
    text = "Store",                  -- prompt text; default "Open"
    hold = 250,                      -- milliseconds to hold; default Config.bindKeyHoldMs (250)
    options = { allowWalking = true } -- open options, or a function that returns them
})
unbind() -- removes it again
```

Pressing the control shows a hold prompt with `text` next to the game's own prompts. Holding it
until it fills opens the menu with `options` (a function is called at that moment, so it can read
settings that change). Letting go early removes the prompt, and the control does what it
normally does, so a tap on the photo mode key still opens photo mode.

- **One menu per control.** The core keeps one binding per control for all resources together.
  Binding a control another resource has bound is refused with a warning naming that resource
  and menu, and `bindKey` returns `nil`. Binding a control again from the same resource replaces
  its binding (so running the same code twice is safe); `unbind()` from the replaced binding then
  does nothing.
- **One prompt at a time.** Pressing again while the prompt shows does not add another, and no
  other bound control reacts until it is gone.
- **Only when the key is enabled.** Nothing happens while the control is disabled
  (`IsControlEnabled`), which is how the game and other scripts take over a key; if it is
  disabled while the prompt shows, the prompt is removed. Nothing happens either while a shop is
  open or while the menu does not exist (a binding can be made before its menu; debug mode warns).
- A binding ends with `unbind()` or when its resource stops. A menu handle has the same method:
  `store:BindKey({ control = "INPUT_PHOTO_MODE" })`.
- The demos bind the photo mode key to their index (prompt "Shop Demos").

## Live updates

Every key of every menu, item, prompt and detail can be changed at any time with `Set` or
`Update`, including while it is on screen. That is the core promise of v2.

- What changes on screen is written straight to the existing databinding entries (C9), and only
  if it is shown: the header, the prompts, a row in the visible window, or the focused item's
  details. Anything else is stored and shows when it next comes on screen.
- Changes are collected and written once per frame, so ten `Set` calls in one tick cost one pass.
- Text gets a new label key whenever it changes (C8); you never deal with keys.
- Changes that alter the list's shape (adding, removing, moving, hiding items, changing a style,
  switching scene) rebuild the list or the page, and keep focus on the same item.
- Lazy lists are rebuilt from `item(index)` each time rows come into view, so their live state
  lives in your data; call `menu:Refresh()` after changing it.
- For changes over time, use the menu's `onTick` (see [Timers](#prompts-and-handlers)).

Rows that change while the menu is on screen are rewritten in place only when the list keeps its
size, focus stays at the same index and every row on screen keeps its template (a sort that swaps
rows of the same kind, a new price or label). Anything else (rows added, removed or hidden, a row
whose template changes, such as a plain row that gets a price, or focus moving to another index,
such as a sort from script moving it to the Sort row) resets the list, which shows as one refresh:
the UI keeps the items it was given for each row, so a row changed in place kept the old row's
look and lost its values, and rows past a shorter list's end stayed on screen (core test 6;
in-game 2026-10-24); and a focus moved by the interest index alone over rows rewritten in place
left the game's highlight behind, its scroll and counter out of step (lists 1). When a rebuild
changes the row count and the focused item is gone, focus stays at the same position.

## Events

`NativeShop.AddEventHandler(name, fn)` listens to events on **your own** menus, after the handlers. It returns
a function that stops listening.

| Event | When | `e` |
| --- | --- | --- |
| `open` | the shop opens on one of your menus | `menu` |
| `close` | the shop closes | `menu`, `reason`: `"player"`, `"script"`, `"hide"`, `"disabled"`, `"error"`, `"stop"` (the core stopped), or an interrupt (`closeOnInterrupt`): `"damage"`, `"dead"`, `"combat"`, `"turret"`, `"mounted"`, `"carrying"`, `"water"`, `"moving"`, `"horse"`, `"fade"` |
| `enter` / `leave` | a menu is shown / left | `menu`, `from` / `to` |
| `focus` / `blur` | an item gets / loses focus | `menu`, `item`, `index` |
| `prompt` | any prompt is used | `menu`, `item`, `index`, `prompt` (`"select"`, `"option"`, ..., or a key or extra prompt's name), `direction` |
| `seen` | an [unseen item](#unseen-items) is focused | `menu`, `item`, `index`, `data` |
| `change` | a value changes | `menu`, `item`, `value`, `previous` |
| `tab` | the tab changes | `menu`, `tab`, `previous` |

## UI file texts

Some texts come from the UI files themselves, not from the script: the weapon bar labels
(`SHOP_WEAPON_STAT_DAMAGE`, `SHOP_WEAPON_STAT_RANGE`, ...), the recipe footer title (`SHOP_INFO`),
the price footer's "Free" (`IB_FREE`) and others. `NativeShop.SetText(key, text)` replaces one for
every shop on this client, with `AddTextEntry`. The UI reads it when a screen is built: a change
shows on the next menu or scene change, or when the shop opens (run 12, R28). While the shop is
open the core rebuilds the current screen, so the change shows at once (run 13).
`NativeShop.SetText(key, nil)` puts the game's own text back the next time the screen is built.

Every text the shop's UI files set themselves (from the shared UI files; only
`SHOP_WEAPON_STAT_DAMAGE` has been tried in-game). `NativeShop.SetText` takes any of them:

| Key | Where |
| --- | --- |
| `SHOP_WEAPON_STAT_DAMAGE`, `SHOP_WEAPON_STAT_RANGE`, `SHOP_WEAPON_STAT_ACCURACY`, `SHOP_WEAPON_STAT_FIRERATE`, `SHOP_WEAPON_STAT_RELOAD` | weapon bar labels (`weaponStats`) |
| `SHOP_HORSE_STAT_SPEED`, `SHOP_HORSE_STAT_ACCELERATION` | horse bar labels (`horseStats`, the horse card, and the stirrup stats panel) |
| `SHOP_HORSE_STAT_HANDLING`, `SHOP_HORSE_STAT_COAT` | horse stat labels (`horseStats` / `horseInfo`, the horse card) |
| `SHOP_HORSE_STAT_TYPE`, `SHOP_HORSE_STAT_BREED`, `SHOP_HORSE_STAT_GENDER` | horse info labels (`horseInfo`) |
| `SHOP_VEHICLE_STAT_MAXSPEED`, `SHOP_VEHICLE_STAT_ACCELERATION`, `SHOP_VEHICLE_STAT_STEERING` | vehicle stat labels (`vehicleStats`) |
| `SHOP_INGREDIENTS_TITLE`, `SHOP_INFO`, `SHOP_BUYER_TITLE` | recipe footer title: ingredients, info or buyers (`recipe`) |
| `CLOTHING_WARMTH_0` to `CLOTHING_WARMTH_4` | warmth text per level (`warmth`) |
| `OUTFIT_HOT_WEATHER`, `OUTFIT_NO_EXTREME_WEATHER`, `OUTFIT_COLD_WEATHER`, `OUTFIT_IMMUNE_WEATHER` | climate text per rating (`climate`) |
| `IB_PRICE`, `IB_FREE` | price footer: the price label and "Free" (`price`) |
| `CATALOG_MISC_PLUS_SYMBOL` | the "+" between cash and tokens (`price`) |
| `SCROLL_TIP` | the scroll hint under the palette strip and the slider |

These keys change every shop on the client while set, the game's own included, until
`SetText(key, nil)`. Not listed: `TRADER_*` (business delivery stats, which never show, run 12)
and `WEAPON_STAT_*` (the catalog's weapon screen, which the core does not use).

## Info cards

```lua
NativeShop.ShowCard({
    title = "Mustang",
    text = "A fast, bold horse",      -- or horse = { speed = ..., acceleration = ..., coat = ..., handling = ... }
    tip = "Hold to compare",          -- horse cards only
})
NativeShop.CloseCard()
```

The catalog's item cards (the `InfoBox` root, run 12): a card with a title, a description and a
tip line. Only the horse card's screen has the tip line (core test 1), and that screen always
shows its stats block (core test 4), so `tip` shows on horse cards only; debug mode warns when a
card without `horse` has one. With `horse` it is the horse card: its speed and acceleration [bars](#details-panels),
coat and handling replace the description. The core opens them as the catalog does (flow block
`shop_browsing_main_flow`, entry `horse_stats_info_card` or `info_card_entry_point`, UI state
machine `0xA872702B`). A card sits behind the shop, so while one shows the core hides the shop
and brings it back on `closeCard()` (run 13). A card also works with no shop open. The horse
card's bar titles are the UI file texts `SHOP_HORSE_STAT_SPEED` and
`SHOP_HORSE_STAT_ACCELERATION`. They show on a card opened with no shop, but not on one opened
straight after the shop is hidden (core test 2): the shop's flow registers the same bar template
with another title key, and while the shop's flow unloads the bars are gone (core test 3). The
core waits for the shop to stop, then 1.5 s (1 s was enough in core test 4; the core's
`Config.cardDelayMs` changes it), before it opens a card after the shop.

## Toasts

```lua
NativeShop.ShowToast({
    title = "General Store",
    text = "New stock has arrived",
    icon = { "generic_textures", "tick", color = "COLOR_WHITE" },
    duration = 5000,        -- milliseconds; default Config.toastDurationMs (5000)
    opens = "store",        -- menu (id or handle), and optionally:
    focus = "beans",
})
```

The game opens the shop by itself when the player uses the toast's prompt (F1); no game event
reaches the script, so the core remembers which menu the newest toast points to and shows it
when the shop starts. With two toasts on screen, either one opens the newer one's menu.

The prompt text is `interactionText`, by default the game text `INPUT_FEED_INTERACT_GENERIC`
("Hold ~INPUT_FEED_INTERACT~ for details"). A custom text keeps the `~INPUT_FEED_INTERACT~`
token so the key icon shows.

## Keyboard

```lua
onSelect = function(event)
    local text, status = NativeShop.ShowKeyboard({
        title = "Enter Name",                          -- the keyboard's title
        description = "Enter the new name for this horse", -- the line under it
        default = "Buttercup",                         -- already typed
        maxLength = 20,                                -- default 60
        type = "alphabet",                             -- text type, default "default"
    })
    if not text then return end -- "canceled", or no keyboard ("failed", "busy")

    event.item:Update({ rightText = text })
end
```

The game's onscreen keyboard (`DisplayOnscreenKeyboard`), for anything the player types, shown
the way the game's own shop shows it to rename a horse or a dog (`shop_handheld`): a title and a
description (the native's window title and the argument after it), a text type, and the result
fonts the game asks for (`NextOnscreenKeyboardResultWillDisplayUsingTheseFonts(256)`, plus 64
where the language supports condensed text). The game's shop keeps itself open under the
keyboard, and so does the core: the shop stays on the same menu and focus. While the player
types, the shop ignores their input: Select, Back, tab and adjust events are dropped (also on
the frame the keyboard closes, so the key that closed it does not reach the shop), hold-to-close
pauses so Backspace cannot close the shop, movement is off, and the menu controls the game's
shop turns off (up, down, left, right and the four tab controls, frontend group 2) are off too;
Accept and Back stay on for the keyboard (on PC the keyboard already keeps those keys from the
shop). On PC the game hides every UI while its
keyboard is up, the shop included (keyboard test 1), and the description does not show (a
console feature): the keyboard shows only its title and the field, so the hints the core passes
as the description (an input's `description`, a range's "Enter a number from 0% to 100%.", "Type
an option's name or its number.") show on consoles only (rows 1, RC8, AR10, AR15, AR16). The
keyboard starts with `default` typed and the cursor after it, so typing adds to it (rows 1,
RC13). Keys typed also reach other resources' key mappings, such as a chat resource's toggle
(rows 1). The shop's app may read as stopped meanwhile: the core keeps the menu, and
when the app does not run again within 1 s of the keyboard closing it opens the menu again
where it was. It also works with no shop open.

`type` is one of the game's text types (`eOnscreenKeyboardTextType`): `"default"` (0),
`"email"` (1), `"password"` (2), `"numeric"` (3), `"alphabet"` (4, what the game's shop uses for
names), `"gamertag"` (5) and `"filename"` (6). On PC they only filter what can be typed; none
changes the keyboard's look, and password shows the text as typed (no dots). Typing `Ab1 .@`
in each (core test 26):

| Type | Kept | Refuses |
| --- | --- | --- |
| default | `Ab1 .@` | nothing |
| email | `Ab1.` | spaces, `@` |
| password | `Ab1 .@` | nothing |
| numeric | `1` | letters, `.`, `,` |
| alphabet | `Ab ` | digits, symbols |
| gamertag | `Ab1` | spaces, symbols |
| filename | `Ab1 @` | `.` |

`keyboard` waits until the player is done, so call it from a handler or another thread. It
returns what they typed (`""` when they confirmed nothing) and a status: `"done"`, `"canceled"`
(the player cancelled, or `NativeShop.CloseKeyboard()` closed it), `"failed"` (the keyboard did
not show within 1 s, or the core stopped) or `"busy"` (another keyboard is up; one at a time).
Only `"done"` returns text. `title`, `description` and `default` take any text, including
`NativeShop.GetGameText(key)`. A resource that stops closes its keyboard; the game's shop closes
its own with `CancelOnscreenKeyboard` the same way.

## Debug mode and validation

- Definitions and patches are always checked. An unknown key, a wrong type or a value out of
  range logs one warning naming the menu, item and key, and that key is ignored. Nothing fails
  silently, and nothing stops working because of a typo elsewhere.
- `NativeShop.SetDebug(true)` (or the convar `native_shop_debug 1`) adds warnings for things that
  work but probably are not what you want: a detail the scene does not show, a known clashing
  pair, more text panels than the scene has room for, row keys that draw over each other, mixed row heights in one list, `modify` on a scene
  with tabs, more than 4 recipe entries. Builders and handlers that hold up the game longer than
  `NativeLib.SetSlowWarningMs` (5 ms) before their first `Wait` warn once each, timed with
  `GET_NETWORK_TIME_ACCURATE`: `GetSystemTime` and the game timer stand still within a frame
  (menus 1, MC7).
- The convar `native_shop_trace 1` prints the core's own steps (the shop's app stopping, cards,
  the keyboard, extra prompts, scene transitions, the list's collection and row requests) to the
  F8 console, to follow what happened in which order.
- The client command `/native_shop state` prints what the shop is doing right now: the menu on
  screen, a page asked for and not shown yet, the stack, running handlers, the keyboard, the
  list's collection and its last row request, and whether the core's loops run. Run it when a
  menu stops responding.
- The convar `native_shop_damage_check` picks how damage is noticed for `closeOnInterrupt` and the
  catalog book: `event` (default, the game's `EVENT_ENTITY_DAMAGED`, read from the game's event
  queue each frame as the game's scripts do; RedM raises no `gameEventTriggered` for it), `natives`
  (`HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED/OBJECT/VEHICLE`) or `health` (any drop in health, which
  also reads a golden core running out as damage).
- The convar `native_shop_combat_check` picks what counts as combat: `enemies` (default, someone
  within 30 m is in combat with the player), `game` (the game's handheld catalog check: the player
  is in combat themselves too, which often reads false while they stand in a menu) or `either`
  (the player is in combat, or someone near fights them). Hogtied or hogtying always counts.
- When the shop's UI app does not launch (APP_LAUNCH_BLOCKED or APP_LAUNCH_FAILED), the core
  warns with the result and closes the session with reason "error".
- The shop's UI can refuse a scene transition. The core asks again every frame for 2 s, then
  waits 3 s for the page to turn; when either runs out it warns and the player stays on the
  current menu. When the UI does not ask for the list's rows within 3 s of making or resetting
  the list, the core prints an error and resets it again, twice at most.
- Every line starts with `[NativeShop]` and its level (`Warning:`, `Error:`, `Debug:`, `Trace:`),
  says what is wrong and what the shop does about it, and lists where it happened on lines
  indented under it:

  ```
  [NativeShop] Warning: Key 'price' has an invalid value. Ignoring it.
    Menu: shop:store
    Item: beans
    Expected: a table
  ```

## Core design

How the `native-shop` resource is built. Not part of the API, but reviewed with it. The core is
`resources/native-shop/`; the basic demos are `resources/[examples]/[shop]/base-demos/`.

**Files**

Shared by menus and the catalog book, in `client/`:

| File | Owns |
| --- | --- |
| `client/api.lua` | Runs inside each consumer: handles, the handler registry, the definition copier. |
| `client/bridge.lua` | Exports the consumer side calls; one dispatcher per consumer resource. |
| `client/config.lua` | The server owner's settings (`Config`): hold times, walking and orbit camera defaults, toast and card timings, the counter camera. Loaded first. |
| `client/util.lua` | native-lib's `Util` plus the shop's own helpers, and the core names of the library's modules it uses whole (`Bind`, `Format`, `Translations`, `Watches`, `Enum`, `DataView`, the shared enums). Logging, debug mode, texts, flows, prompts and the databinding tree are the library's: see [lib.md](lib.md). |
| `client/item_database.lua` | The `itemDatabase` key: what the game's item database knows about an item. |
| `client/busy.lua` | Busy menus and busy rows: what a press makes busy, progress, timers and cancels. |
| `client/menu/spinner.lua` | The game's busyspinner for the busy menu on screen, or a focused busy row with no progress yet or with the spinner, after the busy's spinner delay. |
| `client/card.lua` | Info cards. |
| `client/keyboard.lua` | The onscreen keyboard. |

The shop menu only, in `client/menu/`:

| File | Owns |
| --- | --- |
| `client/menu/fields/*.lua` | Declarative maps from API keys to game fields, one per style, detail and prompt. The same table drives building, live updates, validation and the generated field reference. |
| `client/menu/scenes.lua` | The scene table above: details, tabs, flags that work backwards, clashing pairs. |
| `client/menu/state.lua` | Menus and items per owner: the single source of truth. |
| `client/menu/list.lua` | The paged list: sizes, the per-frame request (last request wins), tab filtering, lazy items. |
| `client/menu/nav.lua` | Open, close, hide, resume, the stack, focus memory, scene transitions. |
| `client/menu/events.lua` | The only reader of the UI event channel: turns every pending event into named flags and the latest values, nothing else (see below). |
| `client/menu/render.lua` | Reads and clears the flags once per frame, then acts: focus to details, scene changes, list pages, prompts, handlers; dirty tracking and the flush. |
| `client/menu/input.lua` | Hold-to-close and the per-frame controls (walking, blocked inputs). |
| `client/menu/extras.lua` | Extra prompts on controls of their own. |
| `client/menu/swatches.lua` | Generated color swatches. |
| `client/menu/toast.lua` | Toasts. |
| `client/menu/launcher.lua` | Keys that open a menu: one binding per control, the hold prompt. |

The catalog book is in `client/book/` ([catalog spec](catalog.md#core-design)).

**Events and rendering**

Event handling is kept apart from everything else, as the game does: its
`generic_shop_ui_events` script only reads events and raises flags, and the shop script acts on
the flags. `events.lua` drains every pending event each frame, so any number of them per frame
(flywheel scrolling) costs only a few table writes. It never touches the databinding tree, the
menus or a handler. For each event it raises a flag and keeps the latest value: the focused index
and row, the selected row and prompt, the requested range, the new collection, the adjust step or
swatch. `render.lua` then reads the flags once per frame, acts on the latest values only, and
clears them. The flags are the game script's, named:

| Flag | Game bit | Raised by |
| --- | --- | --- |
| `FOCUS` | 2 | `ITEM_FOCUSED` (not from a page turn) |
| `PALETTE` | 4 | `DATA_ADJUSTABLE_CHANGED` from `GENERIC_SHOP_UI_PALETTE_FOCUS` |
| `SELECT` | 8 | `ITEM_SELECTED` |
| `FOCUS_BY_PAGE` | 32 | `ITEM_FOCUSED` from `GENERIC_SHOP_UI_NEXT_PAGE` |
| `TAB` | 64 | `TAB_PAGE_INCREMENT`, `TAB_PAGE_DECREMENT` |
| `NEXT` | 128 | `NEW_PAGE` next scene or next page |
| `PREV` | 256 | `NEW_PAGE` previous scene or previous page (Back) |
| `EXIT` | 512 | `ITEM_SELECTED` on `GENERIC_SHOP_UI_EXIT` |
| `DIRTY` | 1024 | any of the above: something to do this frame |
| `COLLECTION` | 4096 | `PAGED_COLLECTION_INITIALIZED`, `PAGED_COLLECTION_RESET` |
| `REQUEST` | 8192 | `PAGED_COLLECTION_REQUEST` |
| `ADJUST` | 16384 | `DATA_ADJUSTABLE_CHANGED` and `_ABSOLUTE` (steppers, slider, palette clicks) |
| `UNFOCUS` | 32768 | `ITEM_UNFOCUSED` |

The event loop runs in its own thread and never waits on rendering. Each UI tick, `render.lua`
takes the whole set of flags and values in one step (swapping in a fresh, empty set) and works
only on what it took, so events arriving mid-tick land in the next set and nothing is lost or
handled twice. Unlike the game, the event loop does not stop at `DIRTY` to wait for the shop:
it drains every event, which the MVP showed is needed to keep up with scrolling (A6).

Both loops run only while the shop is in use: from `open` (or `resume`, or a toast that can open
it) until it closes. With the shop closed the core runs nothing each frame, so `resmon` shows it
at 0.00 ms. Events left in the queue by a closed shop are dropped when the next one launches.
Every update a consumer makes (`item:Update`, `menu:SetTitle`, ...) is a call into the core and
shows in its resmon time, open or not: update menus over time from [`onTick`](#prompts-and-handlers),
which runs only while the menu shows, as the live demo does (core test 11).

**Rules carried from the MVP**
- Drain the event queue, then act once per frame on the last scene, collection and row request (A6).
- Write a page's data right after its scene transition is requested, in the same frame. Written
  before, it shows on the screen that is leaving; written once the transition is over, the old
  data shows for a moment (run 10).
- The price, stat, horse and vehicle footers only show with `Scene.FooterVisible` on (run 9); the
  core sets it from the item's details.
- Clear every list right after adding it, even the first time: the databinding tree outlives a
  restart (run 5). Never remove a list the UI shows; clear it.
- When the core stops, close the shop as a script close does (controls, orbit camera, swatch
  dictionary, `close` event with `reason = "stop"`), then remove its roots and release the texture
  dictionaries it streamed in.
- Every handler and builder call is protected; an error in the core closes the shop at once so a
  player is never stuck, and is reported with `reason = "error"`.

**Across resources**
- Definitions are copied into the core. Functions are replaced by handler ids before copying; the
  functions stay in the consumer's `api.lua`.
- Each consumer registers one dispatcher function with the core when `api.lua` loads. The core
  calls it with a handler id and the event table; the dispatcher runs the handler in a new thread.
  No network events are used, nothing is registered per handler, and ids are released when their
  menu or item is removed.
- Builders and lazy `item(index)` are the only calls the core waits on, which is why they must not `Wait`.
- When a consumer stops, its menus go; if one is on screen, the shop closes. A card it showed
  closes too.

## Left out

Game fields that draw nothing in-game, or that no UI file reads, so the API has no key for them:

- Business delivery stats and `Business.Price`: their templates are never registered for the
  shop, and loading the trader or catalog flow next to it does not help (run 12).
- `price_details.rank` and `rankLocked`: the price badge is `itemPriceRankLocked` with
  `itemPriceRank` as an int (runs 12, 13).
- A stat row's `rank`: never shows (run 11).
- `WeaponCopyId`: feeds an image the UI always hides (run 12).
- `ShavingSplitterVisible` and `GenericShop.ItemList`: no UI file reads them (A8, full library
  searched).
