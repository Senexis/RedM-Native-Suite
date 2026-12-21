# API Basics

These rules hold for every part of the API: menus, items and their handles.

## Handles

Every menu and item is a **handle**: a small object in your resource with methods. The
definition tables you pass to `NativeShop.CreateMenu` are copied into the core; after that, the
handle is how you change things.

```lua
local menu = NativeShop.CreateMenu({ id = "store", items = { { id = "beans", label = "Beans" } } })
local beans = menu:GetItem("beans")

beans:SetLabel("Canned Beans")
menu:Open()
```

`NativeShop.GetMenu("store")` gives the handle again from anywhere in your resource.

## Ids

- Menu ids are yours and short (`"store"`). They are scoped to your resource, so two resources
  can both have a `"main"` menu. To refer to another resource's menu, write `"resource:id"`.
- Item ids are unique within their menu. They are optional: an item without an id gets one, but
  then you can only reach it through `menu:GetItems()` or an event.
- Creating a menu with an id that exists replaces that menu. A menu without an id gets `"_menu1"`,
  `"_menu2"` and so on.

## Values

- Text is always the text itself. The core turns it into game label keys where the UI needs one.
  To show one of the game's own texts, use `NativeShop.GetGameText("SHOP_INDEX_CLOSING")`, and for
  one of your own in the player's language, `NativeShop.GetText("menu.title")` (see
  [Translations](/shop/guide/translations)).
- Images are `{ "dict", "texture" }` or `{ dict = "...", texture = "..." }`, with an optional
  `color = "COLOR_YELLOW"`. The core streams their texture dictionaries in before a menu shows,
  waiting up to a second. A dictionary that does not exist is not waited for: its images stay
  blank, with a warning in the console.
- Prices are in dollars (`{ cash = 12.5 }` shows $12.50) or whole gold bars (`{ gold = 2 }`).
- Counts and positions are 1-based everywhere: option values, palette values, item positions,
  tab numbers.

## Setters and getters

Every key has its own setter and getter: `Set` or `Get` followed by the key with its first
letter in capitals. `Set(key, value)` and `Get(key)` do the same for any key, for when the key is
in a variable. These pairs do the same:

```lua
menu:SetTitle("STORE") -- same as menu:Set("title", "STORE")
item:GetPrice() -- same as item:Get("price")
item:SetRightText("$2") -- same as item:Set("rightText", "$2")
item:SetOnSelect(handler) -- same as item:Set("onSelect", handler)
```

- A setter replaces a key. For detail tables such as `price`, it replaces the whole detail.
- `Update(patch)` changes several keys at once, and detail tables merge key by key:
  `item:Update({ price = { cash = 2 } })` keeps the price's `was`, `tokens` and the rest.
- `nil` in a patch means "leave as is". To clear a key, set it to `NativeShop.unset`.
- `false` is a real value for booleans; for details it also hides that detail.
- Named methods win: `SetItems`, `SetView` and the others in the
  [handle reference](/shop/reference/api/menu) do what they say.

## Live updates

Every key of every menu, item, prompt and detail can change at any time, including while it is on
screen.

- What changes on screen is written straight to the UI, and only if it is shown: the header, the
  prompts, a row in the visible window, or the focused item's details. Anything else is stored and
  shows when it next comes on screen.
- Changes are collected and written once per frame, so ten setter calls in one tick cost one pass.
- Changes that alter the list's shape (adding, removing, moving or hiding items, changing a style
  or the scene) rebuild the list or the page, and keep focus on the same item.
- For changes over time, use the menu's [`onTick`](/shop/menus/prompts#handlers) rather than a thread
  of your own: it runs only while its menu is on screen, so it costs nothing otherwise.
- For rows that follow your data, put it in a store and [bind the keys](/shop/menus/bound) to it:
  writing the store updates exactly the rows that read what changed.

## Handlers run in your resource

Handlers run in their own thread in your resource, so they may `Wait`, call your server and so
on. Their return value is ignored: to react, call methods (`event.item:Update(...)`,
`NativeShop.Close()`). A change made after a `Wait` still shows on the next frame, so a handler
can show "Buying..." at once and the result when the server answers.

Because a function is a value, module functions work as handlers directly:
`onSelect = NativeShop.Close`, `onSelect = NativeShop.GoBack`.

## Waiting for something

Wait for a condition with a timeout rather than a fixed time. For example,
`NativeShop.Close()` returns before the shop has gone:

```lua
NativeShop.Close()
if NativeShop.WaitFor(function() return not NativeShop.IsOpen() end, 5000) then
    otherMenu:Open()
end
```

## When your resource stops

Its menus, handlers, key bindings and info cards are removed. If one of its menus is on
screen, the shop closes.
