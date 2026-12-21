# Pickers & Guards

Some menus are questions: pick a horse, confirm a sale, choose a saddle. Others are doors that
only open, or only let the player out, when something holds. The core does both for you, so a
handler can ask the player something and carry on with the answer, and a menu can say no
without a check in every row that leads to it.

```lua
onSelect = function()
    local horse = horses:Pick()              -- waits until the player picks a row
    if not horse then return end             -- Back, or the shop closed

    if NativeShop.Confirm("Sell Buell?") then
        sellOnServer(horse.id)
        return true, "Sold"
    end
end,
```

## Pickers

`menu:Pick(options?)`, or `NativeShop.Pick(menu, options?)`, shows a menu as a picker and waits
until the player picks one of its rows with Select. Then the shop goes back to the menu before
the picker, and `Pick` returns the row's handle and its `data`:

```lua
local horses = NativeShop.CreateMenu({
    id = "horses",
    title = "STABLE",
    subtitle = "Pick a Horse",
    items = {
        { id = "buell", label = "Buell", data = { breed = "Morgan" } },
        { id = "kentucky", label = "Kentucky", data = { breed = "Saddler" } },
    },
})

local item, data = horses:Pick()
if item then
    print(item.id, data.breed) -- "buell", "Morgan"
end
```

- **Select picks**: while the picker shows, Select picks the focused row instead of running its
  `onSelect` or changing its [value](./values), and the Select prompt shows on every row. Disabled
  rows, and rows whose Select is grayed out or hidden, can't be picked. The other prompts work as usual.
- **Sub-menus**: a row that opens a menu still opens it, and Select on a row there picks that
  row. The shop then goes back past both menus. `item.menu` is the menu the row is in.
- **Nothing picked**: Back from the picker, the shop closing, or anything else that leaves the
  picker returns `nil`. Hiding the shop with `NativeShop.Hide()` does too; `NativeShop.Resume()`
  then reopens it on the menu before the picker.
- **From gameplay**: when the shop is closed, `Pick` opens it on the picker, and closes it again
  once the player picks, with the close reason `"picked"`. Back then closes the shop and returns
  `nil`. `options` takes the [open options](./navigation#options) too, such as `allowWalking`.
- **While a handler waits**: a [busy menu](./busy) is set aside while its handler waits for a
  pick, so the player can use the picker. It is busy again once the pick ends.
- `Pick` takes `focus` and `context` like `GoTo`, and `path` when it opens the shop. The picker's
  own `canEnter` runs first; when it refuses, `Pick` returns `nil`.

Only a thread can wait, such as a handler, a guard or a `CreateThread`.

## Confirm

`NativeShop.Confirm(text, options?)` asks a yes-or-no question on a short menu with Yes and No,
in the player's language, and returns `true` only for Yes:

```lua
local sold = NativeShop.Confirm("Sell Buell?", {
    description = "Buell is gone for good once sold.",
    tooltip = "Sell or keep Buell", -- the footer
    confirm = "Sell",   -- the Yes row's label
    cancel = "Keep",    -- the No row's label
})
```

| Option | Default | Meaning |
| --- | --- | --- |
| `title` | the menu on screen's title, else the game's "Confirm" | The dialog's title. |
| `description` | none | Shown under both rows. |
| `tooltip` | "Choose an answer" | The footer under both rows, below the divider. `false` leaves it empty. |
| `confirm`, `cancel` | Yes, No | The two rows' labels. |
| `focus` | `"confirm"` | The row focused first: `"confirm"` or `"cancel"`. |

The question is the dialog's subtitle, so keep it short. No, Back and the shop closing all
return `false`.

## Ask

`NativeShop.Ask(text, choices, options?)` asks the player to choose one of a few choices, and
returns the position of the choice picked and the choice itself:

```lua
local index, choice = NativeShop.Ask("Which Saddle?", {
    "Hunter",
    { label = "Ranch", tooltip = "Sturdy and plain" },
    { label = "Mexican", enabled = false, reason = "Sold out" },
})
if index then
    print(index, choice) -- 1, "Hunter"
end
```

A choice is a text, its label, or a row definition with any [item keys](./items), such as
`description`, `tooltip`, `rightText`, `enabled` and `reason`; a choice's `onSelect` is ignored.
Back and the shop closing return `nil`, and so does an empty `choices`, with a warning. `options` takes `title` (as for Confirm), `description` and `tooltip` (for choices without their
own; the tooltip, the footer, is "Choose an answer" by default) and `focus` (a position, 1 by
default).

Confirm and Ask show over the menu on screen, and Back on them goes back to it. When the shop is
closed, they open it, and close it again once the player answers.

## Guards

A menu's `canEnter` runs before the shop goes into it, and its `canLeave` before the player
leaves it for good. Each answers like a [row check](./results): nothing or `true` lets the player
through, `false` keeps them where they are.

```lua
NativeShop.CreateMenu({
    id = "back_room",
    title = "BACK ROOM",
    canEnter = function(event)
        if not hasKey then return false, "The door is locked" end
    end,
    items = { ... },
})
```

- **A reason** shows in red as the tooltip of the focused row, the row the player pressed, with
  the shop's error sound. `false` without a reason keeps the player where they are and says
  nothing, which suits a player who said no to a confirmation.
- **Guards may wait**, for your server or for the player: a guard can call `NativeShop.Confirm`
  or `menu:Pick()`. The menu on screen is [busy](./busy) while a guard waits, apart from the dialog it shows, and
  goes ahead only if the player is still on the same menu when the guard answers.
- **A guard that raises an error** lets the player through, with the error printed, so a broken
  guard never traps anyone.

### canEnter

Runs when the shop goes forward into the menu: a row that opens it, `GoTo`, `Open` and `Pick`.
Going back to a menu, `GoHome` and `Resume` do not ask it, since the player was there already.

| `event` field | Meaning |
| --- | --- |
| `menu` | The menu the player would go into. |
| `context` | The `context` it is gone to with. |
| `from` | The menu on screen; `nil` when the shop opens on it. |

When it refuses the menu `NativeShop.Open` opens on, the shop does not open, and the reason shows
as a notice instead. The `close` event does not fire, since the shop never showed. A guard of the
first menu can't show a dialog, as there is no shop to show it in yet.

### canLeave

Runs when the player leaves the menu for good: Back from it, Back past it to a
[back target](./navigation#back-targets), `GoHome` from it or a menu above it, and closing the
shop with Back on the first menu or by holding Back. Going forward into another menu does not
ask it, as the menu stays in the way back.

```lua
NativeShop.CreateMenu({
    id = "ledger",
    title = "LEDGER",
    canLeave = function(event)
        if not unsaved then return end

        return NativeShop.Confirm("Discard Changes?", { confirm = "Discard", cancel = "Keep Editing" })
    end,
    items = { ... },
})
```

| `event` field | Meaning |
| --- | --- |
| `menu` | The menu the player would leave. |
| `context` | The `context` it was gone to with. |
| `to` | The menu the player would go to; `nil` when the shop closes. |
| `closing` | `true` when the shop closes. |

When several menus are left at once, each one's `canLeave` runs, newest first, and the first
that refuses keeps the player where they are.

A few closes never ask: `NativeShop.Close()` and the other closes from code, a pick that opened
the shop, the [interrupts](./navigation#options), [idle](./navigation#idle) and
[close conditions](./navigation#close-conditions), since the player can't go on using the shop
after those. A guard can never trap the player: while one waits for its answer, such as on a
confirmation, letting go of Back and holding it again closes the shop at once. The hold that asked
the guard does nothing more on the confirmation, also when it is let go: the player answers with
a new press.
