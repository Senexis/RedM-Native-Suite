# Items

An item is one row of a menu's list.

```lua
{
    id = "beans",
    label = "Canned Beans",
    style = "text",          -- default: the menu's style, or picked from options or palette
    enabled = true,          -- false grays the row and Select, Option and Toggle
    reason = "Sold out",     -- the tooltip, in red, while enabled is false; see Checks & Results
    visible = true,          -- false hides it from the list without removing it
    permission = "admin",    -- grays the row while this permission is denied, see Permissions
    tabs = { "food" },       -- see Tabs
    search = "tin can",      -- also found by these words, or false to always show; see Search
    filter = "food",         -- the menu's filter choices it shows under, or false for all; see Filter
    sort = { price = 2 },    -- its values for the menu's sort, or false to keep its place; see Sort
    pin = "top",             -- or "bottom": always first or last in the list, see Pinned rows
    opens = "store_tools",   -- Select goes to this menu (id, handle or "resource:id")
    menu = { ... },          -- or: a menu declared inline, opened on Select
    prefetch = true,         -- builds the menu it opens while it has focus, see Kept Rows & Counts
    count = true,            -- or "deep": how many rows that menu has, as the right text
    data = { sku = 12 },     -- anything; handed back in every event as event.data
    owned = true,            -- the player has it, see below
    quantity = { value = 1, min = 1, max = 10 }, -- left and right pick how many, see below
    toggle = true,           -- or options, range or input: a value the player changes, see Value Rows
    value = false,           -- that value
    default = false,         -- the value Restore Default puts back, see Value Rows
    remember = true,         -- or "kvp": the value survives the shop closing
    debounce = 300,          -- onChange waits until the player stops for this many ms
    typeIn = true,           -- the Type prompt on any options or range row (false: none), see Value Rows
    prompts = { ... },       -- overrides the menu's prompts while this item is focused
    cooldown = 5000,         -- its prompts wait this many ms after one was used, see Checks & Results
    busy = "item",           -- a press makes only this row busy while its handler runs, see Busy
    itemDatabase = "CONSUMABLE_APPLE", -- fills label, description, image and more from the game
    textKey = "store.beans", -- fills label, description and tooltip from your texts, see Translations
    textValues = { count = 3 }, -- the values for those texts' placeholders
    preset = "switch",       -- takes the keys and handlers of a preset, see below
    convert = false,         -- no Use Gold prompt on a cash price, see Details
    views = { ... },         -- the row's view of each view group, see Scenes
    component = "...",       -- weapon component shown at a catalog counter, see Native Catalog
    cameraPage = "...",      -- shop layout page whose camera a catalog counter uses
    -- the row's own fields for its style, see Row Styles
    -- details shown while focused, see Details
    -- handlers: onSelect, onOption, onToggle, onInfo, onModify, onAdjust, onChange, onPrompt, onFocus, onBlur
}
```

On a disabled item (`enabled = false`), Select, Option and Toggle show grayed and do nothing;
Info, Modify and Adjust keep working, except that a [value row](./values) keeps its value. Its `reason`, if it has one, shows in red as its tooltip; see
[Checks & Results](./results). A row whose [permission](./permissions) is denied grays out
every prompt but Back, and left and right do nothing, with the permission's reason as its tooltip.

## Pinned rows

`pin = "top"` keeps a row first in the list and `pin = "bottom"` keeps it last, whatever the
[search](./search), the [filter](./filter) and the [sort](./sort) do. It fits rows that work on
the list, such as Add New, Reset or Apply.

```lua
items = {
    { id = "add", label = "Add New", pin = "top", onSelect = addPlace },
    { id = "valentine", label = "Valentine" },
    { id = "rhodes", label = "Rhodes" },
    { id = "apply", label = "Apply", pin = "bottom", onSelect = apply },
}
```

- Rows pinned on top go right under the core's Search, Filter and Sort rows, and rows pinned at
  the bottom go last. Each group keeps the order the menu lists its rows in, wherever they are
  in `items`.
- A pinned row always shows: a search or a filter never leaves it out, and the sort never moves
  it. Hidden rows (`visible = false`) and rows on other tabs stay out, as always.
- Pinned rows do not count as results, so they never keep the [Empty row](./list-states) away:
  it shows under the rows pinned on top, as **No Results** while nothing matches a search or a
  filter. They do not make a Filter or Sort row show either.
- Pinning works on every scene with a list, menus without a search, filter or sort included.
  Lazy lists have no rows of their own to pin. Changing a row's `pin` (`menu:UpdateItems`)
  moves it straight away.

## Owned items

![A gunsmith menu where the owned Cattleman Revolver shows a tick in place of its price and the footer reads Owned](/screenshots/shop/gunsmith.webp)

`owned = true` marks something the player already has, on any
style:

- The price shows the game's "Owned" in place of the amount, and an inventory row drops its price
  for the tick.
- A tile gets the game's owned stamp, a hair row its tick, and an inventory row its grayed tick.
- Select hides, unless the item's own `prompts.select` gives it a label, for a "Wear" on something
  bought earlier.

What the item sets itself (`rightImage`, `tick`, its own `prompts.select`) wins.

## Quantity

`quantity = { value = 1, min = 1, max = 10 }` (or just a number, the value) lets the player pick
how many with left and right.

- Left and right step `value` between `min` (default 1) and `max` (default 99), stopping at the
  ends, and the Adjust
  prompt shows. An item with options, a range, a toggle, a palette or a slider steps those
  instead. A quantity is not a [range](./values#ranges): it multiplies the price.
- With `value` above 1 the label reads "3x Canned Beans" and the price is the total.
- Every event of the item carries `event.quantity`. A step runs `onChange` with `quantity` and
  `previous`.
- The total decides whether Select is [held](./details#buying-is-held) and whether the price can
  switch to [gold](./details#gold); `event.amount` is the total.
- Set it from code with `item:Update({ quantity = { value = 1 } })`: the table merges, so `min`
  and `max` stay.

![A general store row reading 3x Canned Apricots at $2.55, the total also in the price footer, with a stock line under it](/screenshots/shop/quantity.webp)

## Sale and new carry up

Rows have a sale icon (`sale = true`) and a star (`new = true`). A row that opens a menu shows the
sale icon when a visible row in that menu is on sale, however many menus down, and otherwise the
star when one is new. A row that sets `sale` or `new` itself (true or false) keeps its own. The
marks follow live changes. A row can carry up how many rows are inside the same way, with
[`count`](./kept-rows#counts).

![A star on a row that is new, and the red sale icon on a row that carries it up from a menu below](/screenshots/shop/marks-sale-new.webp)

## Unseen items

`new = "unseen"` shows the star until the player focuses the row. On the
first focus the item's `new` becomes `false` and the `seen` event fires. The core keeps nothing
else: to keep an item seen next time, save the event your own way and give the item `new = false`
when you build it again.

```lua
NativeShop.AddEventHandler("seen", function(event)
    TriggerServerEvent("store:seen", event.item.id)
end)
```

![Stars on the unseen Boots and Gloves rows; the focused Hat row has lost its star](/screenshots/shop/marks-unseen.webp)

## Rows with nothing available

A row that opens a menu whose visible rows are all disabled shows grayed, and its Select does
nothing. This follows live changes. Only plain lists count: builder and
lazy menus and menus with `onEnter` never gray a row. A row that sets `enabled` itself keeps its
own.

## Presets

`NativeShop.DefinePreset(name, definition)` names a set of item keys and handlers, and
`preset = "name"` gives them to any item of your resource. The item's own keys win over the
preset's, and table keys such as `prompts` and `price` merge key by key. A preset can name a
preset of its own, and `preset = { "a", "b" }` takes several, the later ones winning.

```lua
-- An Off/On switch whose tooltip says its state
NativeShop.DefinePreset("switch", {
    options = { "Off", "On" },
    value = 1,
    tooltip = "Off",
    onChange = function(event)
        event.item:SetTooltip(event.value == 2 and "On" or "Off")
    end,
})

items = {
    { id = "lamp", label = "Lamp", preset = "switch" },
    { id = "radio", label = "Radio", preset = "switch", options = { "Quiet", "Loud" } },
}
```

Presets apply when an item is added (in a menu's items, a builder, `menu:AddItem` or a lazy
list's `item`), so define them before the menus that use them. Changing a preset later leaves
the items that already have it as they are, and a `preset` in `item:Update` is ignored with a
warning. `NativeShop.DefinePreset(name, nil)` removes a preset.

## Methods

| Method | What it does |
| --- | --- |
| `item:Set<Key>(value)` / `item:Set(key, value)` | Changes one key. |
| `item:Update(patch)` | Several keys; detail tables merge key by key. |
| `item:Get<Key>()` / `item:Get(key)` | Current value. |
| `item:SetView(group, view)`, `item:ToggleView(group)`, `item:GetView(group)` | Its [view](./scenes#views). |
| `item:Focus()`, `item:IsFocused()` | Focus. |
| `item:Remove()` | Removes it from its menu. |
| `item.id`, `item.menu` | Its id and its menu's handle. |
