# Cards, Toasts & More

## Info cards

```lua
NativeShop.ShowCard({
    title = "Mustang",
    text = "A fast, bold horse",
})

NativeShop.ShowCard({
    title = "Mustang",
    horse = { speed = 7, acceleration = 6, coat = "Tiger Striped Bay", handling = "Standard" },
    tip = "Hold to compare", -- horse cards only
})

NativeShop.CloseCard()
```

The game's catalog item cards: a title with a description, or with `horse` the horse card, whose speed
and acceleration [bars](/shop/menus/details#bars), coat and handling replace the description. Only the
horse card shows `tip`; in [debug mode](/shop/guide/debugging#debug-mode) the core warns when a
card without `horse` sets one.

- A card sits behind the shop, so while one shows the shop hides, and it comes back on
  `CloseCard()`. A card also works with no shop open.
- A card shows a moment after `ShowCard()`. To wait for it:
  `NativeShop.WaitFor(NativeShop.IsCardShown, 10000)`.
- The game has one info card. While a shop card shows it holds the library's `InfoBox` hold
  ([`NativeLib.Holds`](/lib/reference/api/ui#nativelib-holds)), so another resource's card on it,
  such as [native-fishing's fish card](/fishing/card/card#the-shop-s-cards), steps back first and
  comes back after.

## Toasts

A feed toast that opens a menu when the player uses its prompt:

```lua
NativeShop.ShowToast({
    title = "General Store",
    text = "New stock has arrived",
    icon = { "generic_textures", "tick", color = "COLOR_WHITE" },
    duration = 5000,   -- milliseconds; default Config.toastDurationMs
    opens = "store",   -- the menu (id or handle)
    focus = "beans",   -- optional: the item to focus
})
```

The toast's prompt reads the game's own "Hold ~INPUT_FEED_INTERACT~ for details" text
(`INPUT_FEED_INTERACT_GENERIC`), with the key icon in place of the token. Set `interactionText`
only to change it, and keep the `~INPUT_FEED_INTERACT~` token in your own text so the player sees
which key to hold.

With two toasts on screen, either one opens the newer one's menu.

## Keyboard

The game's onscreen keyboard, for anything the player types, shown from an open shop:

```lua
onSelect = function(event)
    local text, status = NativeShop.ShowKeyboard({
        title = "Enter Name",
        description = "Enter the new name for this horse", -- consoles only
        default = "Buttercup", -- already typed
        maxLength = 20,        -- default 60
        type = "alphabet",     -- default "default"
    })
    if not text then return end -- "canceled", "failed" or "busy"

    event.item:Update({ rightText = text })
end
```

- `ShowKeyboard` waits until the player is done, so call it from a handler or another thread.
  `NativeShop.IsKeyboardShown()` tells whether any resource's keyboard is up.
- It returns the text (`""` when they confirmed nothing) and a status: `"done"`, `"canceled"`
  (the player canceled, or `NativeShop.CloseKeyboard()` closed it), `"failed"` or `"busy"`
  (another keyboard is up). Only `"done"` returns text.
- The shop stays open on the same menu and takes no input while the player types. The game hides
  all its UI while the keyboard is up, the shop included, so the shop shows again once the
  keyboard closes.
- The keyboard starts with `default` already typed, so what the player types adds to it.
- On PC the keyboard shows only the title and the text field: the game shows the description on
  consoles only. Say anything the player needs to know before they type in the row itself (its
  description or tooltip), and the reason for a refusal after.
- `type` is one of the game's text types. On PC they only filter what can be typed:

| Type | Allows |
| --- | --- |
| `"default"`, `"password"` | anything |
| `"email"` | letters, digits and `.` |
| `"numeric"` | digits |
| `"alphabet"` | letters and spaces |
| `"gamertag"` | letters and digits |
| `"filename"` | anything but `.` |

## Notices

`NativeShop.Notify(text, ms?)` shows a short notice at the top left for
`ms` (default `Config.notifyDurationMs`).

::: warning Not over an open shop
The game holds feed notices back while a shop is open and shows them only once it closes, and the
same goes for [toasts](#toasts). The core keeps the newest five notices posted while a shop is
open and shows them, oldest first, once it closes. Tell the player about something they did in a menu in the menu
itself: a [row result](/shop/menus/results#results) (`item:ShowResult` or a handler that returns
`ok, text`) in the tooltip of the row the player used. Use a notice for what happens outside the shop, or
right after your script closes it. In [debug mode](/shop/guide/debugging#debug-mode) the core warns
when either is called while a shop is open.
:::

## Turning shops off

`NativeShop.Disable(reason?)` turns every shop off, and every other suite UI with it (the
[catalog book](/catalog/), the emote wheel, ...), until your resource calls
`NativeShop.Enable()`, for a cutscene or a minigame:

- What is open closes with reason `"disabled"`, and opening fails with `reason = "disabled"`.
- A player whose shop or other suite UI closes, or who tries to open one, is told `reason`: any
  text, such as a [translated one](/shop/guide/translations); "You can't use this right now." by default.
- Shops stay off until every resource that disabled them has enabled them again; a resource that
  stops counts as enabled. `NativeShop.IsDisabled()` tells whether any has.

## Commands

`NativeShop.RegisterCommand` registers one command with subcommands, chat suggestions and a
`help` subcommand that lists them. Give a resource one command, named after it, and make the rest
subcommands:

```lua
NativeShop.RegisterCommand("general_store", {
    help = "Open the general store",
    run = function(args)
        NativeShop.Open("store")
    end,
    subcommands = {
        restock = {
            help = "Fill the shelves again",
            args = { { name = "item", help = "Item to restock", optional = true } },
            run = function(args)
                restock(args[1])
            end,
        },
    },
})
```

- `/general_store` runs `run` with the words typed after it; without `run` it prints the help.
- `/general_store restock bread` runs the subcommand with `{ "bread" }`.
- `/general_store help` prints one line per subcommand with its arguments.
- Handlers run in their own thread, so they may `Wait`.
- Commands only meant for testing are named `test_...` and removed once the testing is done.

## UI file texts

Some texts come from the game's UI files rather than from your menus: the weapon bar labels, the
recipe footer titles, the price footer's "Free" and others. `NativeShop.SetText(key, text)`
replaces one for every shop on this client, the game's own included, and
`NativeShop.SetText(key, nil)` puts the game's text back.

| Key | Where |
| --- | --- |
| `SHOP_WEAPON_STAT_DAMAGE`, `_RANGE`, `_ACCURACY`, `_FIRERATE`, `_RELOAD` | Weapon bar labels. |
| `SHOP_HORSE_STAT_SPEED`, `_ACCELERATION`, `_HANDLING`, `_COAT` | Horse stat labels, also on the horse card. |
| `SHOP_HORSE_STAT_TYPE`, `_BREED`, `_GENDER` | Horse info labels. |
| `SHOP_VEHICLE_STAT_MAXSPEED`, `_ACCELERATION`, `_STEERING` | Vehicle stat labels. |
| `SHOP_INGREDIENTS_TITLE`, `SHOP_INFO`, `SHOP_BUYER_TITLE` | Recipe footer titles. |
| `CLOTHING_WARMTH_0` to `CLOTHING_WARMTH_4` | Warmth text per level. |
| `OUTFIT_HOT_WEATHER`, `OUTFIT_NO_EXTREME_WEATHER`, `OUTFIT_COLD_WEATHER`, `OUTFIT_IMMUNE_WEATHER` | Climate text per rating. |
| `IB_PRICE`, `IB_FREE` | The price label and "Free". |
| `CATALOG_MISC_PLUS_SYMBOL` | The "+" between cash and tokens. |
| `SCROLL_TIP` | The scroll hint under the palette strip and the slider. |

The UI reads these when a screen is built; while the shop is open the core rebuilds the current
screen, so a change shows at once.
