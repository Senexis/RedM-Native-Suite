# Navigation

## Opening & closing

| Function | What it does |
| --- | --- |
| `NativeShop.Open(menu, options?)` or `menu:Open(options?)` | Opens the shop on a menu. Returns `ok, reason`; fails with `reason = "busy"` while another shop is open. |
| `NativeShop.GoTo(menu, options?)` or `menu:GoTo(options?)` | While open: moves to a menu, putting the current one behind it for Back. |
| `NativeShop.GoBack()` | As the player pressing Back. Closes the shop on the first menu. |
| `NativeShop.GoHome()` | Back to the first menu of the stack. |
| `NativeShop.Pick(menu, options?)` or `menu:Pick(options?)` | Shows a menu as a [picker](./pickers#pickers) and waits for the row the player picks. |
| `NativeShop.Close()` | Closes the shop and forgets where the player was, without asking [canLeave](./pickers#canleave). |
| `NativeShop.Hide()` | Closes the shop but remembers the menu stack and focus. |
| `NativeShop.Resume()` | Reopens a hidden shop where the player left it. |
| `NativeShop.IsOpen()` | Whether any shop is on screen. |
| `NativeShop.GetCurrent()` | The menu on screen and its focused item. |

### Options

`Open` and `GoTo` take the first four; the rest are for `Open` only. Defaults written
`Config.x` come from the server's [configuration](/shop/reference/configuration).

| Key | Default | Meaning |
| --- | --- | --- |
| `focus` | where the player last was on that menu, else its first enabled item | An item id or position to focus. |
| `path` | the menu's parents | Menus to put behind it for Back, oldest first: `{ "store", "weapons" }`. They are not shown on the way in. |
| `context` | `nil` | Any value, handed to the menu's `items` builder and handlers as `event.context`. The menu remembers focus [per context](#focus). |
| `history` | `true` | `false`: Back skips this menu once the player moves on from it. See [Steps without history](#steps-without-history). |
| `holdToClose` | the player's [Hold to Close](/shop/guide/settings), else `Config.holdToClose` | Holding Back closes the shop from any depth. Where it is off, a long hold is one Back, when the key is let go. The player's own Off counts only where Back works: where the Back prompt is hidden or grayed out, holding it still closes. |
| `orbitCamera` | `Config.orbitCamera` | The game's orbit camera around the player while the shop is open. |
| `allowWalking` | `Config.allowWalking` | The player can walk while the shop is open. |
| `closeOnInterrupt` | `Config.closeOnInterrupt` | `true`: the shop closes when one of its interrupts starts, and doesn't open while one holds (`Open` returns `false` with the interrupt as its error, and the player is told why). `"walking"`: only while `allowWalking` is on. `false`: never. |
| `interrupts` | `NativeLib.GetInterrupts()` | Which interrupts count, as `{ fade = false }` over the configured ones, or `false` for none. `idle` takes a time instead: `{ idle = 120000 }`. |
| `replace` | `false` | When another shop is open, closes it first instead of failing with `"busy"`, and opens once the closed shop's close animation is done. Threads only. |

While a shop is open, the player can't aim, shoot, throw or fight, on foot, on a horse or in a
vehicle.

While the shop is open, `NativeShop.AllowWalking(on)`, `NativeShop.SetOrbitCamera(on)` and
`NativeShop.SetHoldToClose(on)` change those settings. A shop that sets `holdToClose` itself, in
its open options or with `SetHoldToClose`, wins over the player's own pick in the
[settings menu](/shop/guide/settings). The player's Off never traps them: on a menu whose Back is
hidden or grayed out, holding Back still closes the shop unless the shop or that menu turns
`holdToClose` off itself.

The interrupts are the library's [checks](/lib/guide/interrupts#the-checks) (`damage`, `dead`, `combat`,
`turret`, `carrying`, `water`, `moving`, `horse`, `fade` and the rest, with the `"menu"` preset's modes) plus the shop's own `idle`,
which is off by default. The `close` event's `reason` names the one that closed the shop. The
player is told why with a short notice, such as "You can't use this while in combat.", the same one every
suite UI shows, such as the [catalog book](/catalog/book/opening#handheld) when it can't open; `fade` closes without one.
See also [Closing by itself](#closing-by-itself).

### Per menu

A menu can set `allowWalking`, `orbitCamera`, `closeOnInterrupt` and `interrupts` itself, in the
same form as the open options. They count while that menu shows and while the player is in a menu
gone to from it, over the shop's own options, and going back past the menu brings the shop's own
back. So a row can just go to such a menu instead of closing the shop and opening it again with
other options:

```lua
NativeShop.CreateMenu({
    id = "counter",
    title = "COUNTER",
    allowWalking = true,
    interrupts = { idle = 60000, mounted = true },
    items = buildCounterRows,
})
```

`interrupts` on a menu starts from the shop's interrupts, so `{ idle = 60000 }` only adds idle, and
`false` turns every interrupt off while it counts. When two menus on the way set the same key, the
one deeper in wins. `NativeShop.AllowWalking(on)` and `NativeShop.SetOrbitCamera(on)` change the
shop's own setting, so it shows only where no menu sets that key. `holdToClose` on a menu is
different: it only counts while that menu itself shows. An interrupt that already holds when a menu
turns it on (the player is already mounted) only closes the shop once it starts again, as when a
shop opens.

## Moving between menus

- **Into a menu**: an item with `opens = "id"` (or a handle, or `"resource:id"`), or an inline
  `menu = { ... }`, goes there on Select.
- **Into another resource's menu**: while that resource is not started, the row shows grayed with
  the game's "This option is not available right now." and comes back as soon as it starts.
- **Never to an empty screen**: a menu with no visible rows once its builder ran does not open;
  the player stays where they are and debug mode warns. A menu that is already open and loses
  its last row shows an [Empty row](./list-states#empty) instead.
- **Never to a broken menu**: a menu whose `items` builder raises an error does not open either;
  see [When a builder fails](#when-a-builder-fails).
- **Guards**: a menu's `canEnter` can keep the player out, and its `canLeave` can keep them in,
  closing the shop included; see [Guards](./pickers#guards).
- **Pickers**: `menu:Pick()` goes to a menu and waits for the player to pick a row, then comes
  back here with it; see [Pickers](./pickers#pickers).
- **Back** returns to the previous menu with its focus restored, unless the menu sets a
  [back target](#back-targets) or the previous one was a [step without history](#steps-without-history).
- **Deep open**: `NativeShop.Open("rifles", { path = { "store", "weapons" } })` shows `rifles` at
  once, with `store` and `weapons` behind it for Back. Inline menus get their parents as the
  default path.
- **Focus**: re-entering a menu focuses where the player last was on it, also after the shop
  closed and opened it again, unless `focus` says otherwise. `menu:Focus(idOrPosition)` and
  `item:Focus()` move it from code. See [Focus](#focus).
- **Hide and resume**: `NativeShop.Hide()` closes the UI but keeps the stack and focus, and
  `NativeShop.Resume()` reopens exactly there. `NativeShop.Open()` on a hidden shop starts fresh.

## Controlling Back

### Steps without history

A menu gone to with `history = false` is left out of the way back: once the player moves on from
it, Back skips it. Use it for a confirmation or a result the player should not land on again.

```lua
-- Store > Confirm > Receipt: Back on the receipt goes straight to the store
NativeShop.GoTo("confirm", { history = false })
```

Back on the step itself still goes to the menu before it. `NativeShop.Open` takes the option too.

### Back targets

A menu's `back` key names the menu Back goes to instead of the previous one: an id, a handle or
`"resource:id"`, like `opens`.

```lua
NativeShop.CreateMenu({
    id = "wizard_done",
    title = "SADDLE ORDERED",
    back = "stable", -- Back skips the wizard's steps
    items = { ... },
})
```

- When the target is in the way back, Back returns to it with its focus restored, and the menus
  in between are dropped.
- When it is not, Back goes to it with its parents behind it, as a deep open does. A menu with a
  back target therefore shows Back instead of Exit, even as the first menu.
- Holding Back still closes the shop, and `NativeShop.GoHome()` still goes to the first menu.

## Focus

Each menu remembers where the player last was, per [tab](./tabs) and per `context`. A menu opened
for player 12 and for player 13 (`GoTo("player", { context = 12 })`) remembers focus for each
player apart, so going back to player 12 focuses where they were. A context the menu has not seen
yet starts on its first row, and a menu remembers its last 50 contexts. Contexts are compared by
value, so two tables with the same fields count as one context.

## Closing by itself

Besides the [interrupts](#options), a shop can close because the player left it alone, or because
a check of your own says so.

### Idle

`interrupts = { idle = 120000 }` closes the shop after two minutes without input, with reason
`"idle"`, and tells the player "Closed because you were idle.". It reads the game's own input
timer, so any key, mouse move or controller input counts, also the controls the shop turns off.
Typing on the game's keyboard and a busy menu count too, and a shop always gets the full time
after it opens. A key held down counts once, when it is pressed: holding it does not keep the shop
open. Idle is off by default (`NativeLib.SetInterrupt("idle", ms)`), and once set, it closes any shop,
whatever `closeOnInterrupt` says. Set on a [menu](#per-menu), it only counts while the player is in
that menu or one gone to from it.

### Close conditions

A menu's `closeWhen` runs four times a second while the menu shows or is anywhere behind it. When
it returns a reason, the shop closes:

```lua
NativeShop.CreateMenu({
    id = "keeper",
    title = "GENERAL STORE",
    closeWhen = function(event)
        if #(GetEntityCoords(PlayerPedId()) - counter) > 5.0 then
            return "far", "You walked away from the counter."
        end
    end,
    items = { ... },
})
```

- The first value is the `close` event's reason: a string of your own, or `true` for
  `"condition"`.
- The second, optional, is a text the player is told as a notice.
- `event.menu` and `event.context` are set as for the builder. Like a builder, `closeWhen` must
  return straight away, without `Wait`. An error in it is printed and counts as "stay open".
- It closes any shop, whatever `closeOnInterrupt` says.

## When a builder fails

An `items` builder that raises an error never leaves the player on an empty menu. The error is
printed with the resource, menu and handler, and the player hears the shop's error sound:

- **Going to the menu** (a row's `opens`, `GoTo` or Back): the player stays where they are. The
  row they pressed shows "This menu could not be opened." in red as its tooltip until they leave
  that menu.
- **Refreshing the menu on screen** (`menu:Refresh()`, or data arriving for it), or a builder
  that [waited](./list-states#builders-that-wait) failing after its menu opened: the player goes
  back to the previous menu, where the row that opened it shows that tooltip. On the first menu
  the shop closes with reason `"error"`.
- **Opening the shop on it**: the shop does not open.

When the shop closes or does not open, the player gets the same text as a notice instead, since
the game shows no notices over an open shop.

Pressing the row again tries again, so a builder that fails only for a moment (data not there yet)
recovers by itself. A handler that fails shows the same way on its own row; see
[Checks & Results](./results#when-a-handler-fails).

## Opening with a key

Any menu can open from gameplay with a held key:

```lua
local unbind = NativeShop.BindKey("store", {
    control = "INPUT_PHOTO_MODE",     -- required: the control's name
    text = "Store",                   -- prompt text; default "Open"
    hold = 250,                       -- milliseconds to hold; default Config.bindKeyHoldMs
    options = { allowWalking = true } -- open options, or a function that returns them
})

unbind() -- removes it again
```

Pressing the control shows a hold prompt with `text`. Holding it until it fills opens the menu;
letting go early removes the prompt, and the control does what it normally does, so a tap on the
photo mode key still opens photo mode.

- **Menu key:** `NativeShop.BindKey` and the `BindKey` export read a menu id without a colon as the
  calling resource's own menu, so `"store"` is `"my-resource:store"`. Give the full key
  (`"other-resource:store"`) to bind another resource's menu.
- **One menu per control**, for all resources together. Binding a control another resource has
  bound is refused with a warning, and `BindKey` returns `nil`. Binding it again from the same
  resource replaces the binding.
- When the open fails (another shop is open, an interrupt holds), a warning prints with the reason.
- Nothing happens while the control is disabled, while a shop is open, or while the menu does not
  exist.
- The bound controls are checked every `NativeLib.SetWatchIntervalMs` (50 ms) while no shop is open, so
  a press shows its prompt within that time. A control still held from before (as when a shop
  closes) has to be let go first.
- A binding ends with `unbind()` or when its resource stops. Menu handles have the same method:
  `store:BindKey({ control = "INPUT_PHOTO_MODE" })`.
