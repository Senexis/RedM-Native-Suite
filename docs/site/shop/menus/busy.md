# Busy

Something that takes a while makes its menu or its row busy. A **busy menu** locks: the player waits until it is done. A **busy
row** keeps to itself, as a moonshiner's still cooking a batch: the player can move around, use
other rows and leave, and the row shows how far along it is.

| | Busy menu | Busy row |
|---|---|---|
| Prompts | All hidden, extras too. A cancelable one shows only Back, reading Cancel | While the row has focus, all hidden but Back. A cancelable one's Back reads Cancel. Other rows keep theirs |
| Rows | All grayed, as disabled rows, unless it is cancelable | The row grayed, as a disabled row, unless it is cancelable |
| Controls | None at all: no focus moves, tabs, steps, Back or holding Back. A cancelable one keeps Back, which only cancels, and its focus stays put | All, so focus, tabs, Back and other rows work. The row's left/right steps and typing are off |
| Spinner | The game's busyspinner with the busy's text, "Processing" unless set, and the progress after it: "Processing 40%" | While it has focus and has no progress yet, the spinner with the busy's text. With `spinner = true`, the spinner with the progress too, the whole time it has focus |
| Progress | In the spinner text | On the row once it has a value: the right text on text rows, the bar on business rows, the tooltip on other styles. With `spinner = true`, in the spinner text only, none on the row (which still grays unless it is cancelable) |
| Starts | On a press whose `busy` is `"menu"` (the default), or `menu:StartBusy()` | On a press whose `busy` is `"item"`, or `item:StartBusy()` |
| Ends | When the handler returns, its `durationMs` is up, the player cancels it, `busy:Finish()` is called, or the shop closes or hides | When the handler returns, its `durationMs` is up, the player cancels it, `busy:Finish()` is called, or its resource stops. **Not** when the player leaves or closes the shop |
| How many | One per menu | Any number of rows, in any menus |

From the press on, the controls are off and presses do nothing. The hidden prompts, the grayed
rows and the spinner wait `Config.busy.showDelayMs` (250 ms) first, so a press that ends sooner
doesn't flash them. The delay counts from the busy's start only: focus moving onto a busy row
that has lasted that long shows its spinner at once. A cancelable busy hides its other prompts and shows Back as Cancel at once. A busy can set its own `showDelayMs`.

```lua
-- A purchase locks the menu by default; the handler only changes the spinner text
{
    label = "Springfield Rifle",
    price = { cash = 210 },
    onSelect = function(event)
        event.busy:SetText("Paying the gunsmith")
        local ok, reason = NativeShop.Request("buy", "springfield")
        if not ok then return false, reason end

        return true, "Bought"
    end,
}
```

## The `busy` key

What a prompt press makes busy while its handler runs. It goes on a menu, a row, or one prompt
in `prompts`, and the innermost one wins. Without one, a press uses `Config.busy.scope`, which is
`"menu"`.

| Value | Meaning |
|---|---|
| `"menu"` | The menu is busy until the handler returns |
| `"item"` | The pressed row is busy until the handler returns |
| `false` | Nothing is busy: the menu takes input while the handler runs, so every press runs the handler |
| `{ scope, text, cancel, spinner, showDelayMs }` | A scope with options: `text` is the spinner text; `showDelayMs` is how long the spinner and the grayed rows wait before they show (`Config.busy.showDelayMs` unless set); `cancel` is `true` or a label for Back's Cancel; `spinner = true` shows a busy row's progress in the spinner instead of on the row |

Only prompt handlers make anything busy: `onSelect`, `onOption`, `onToggle`, `onInfo`,
`onModify` and `onPrompt` (for [key and extra prompts](./prompts#key-prompts)). A
[server action](./server-actions) is a Select handler, so it follows the same key. A
[validate function](./values#checks) that waits makes its input row busy, and a
[guard](./pickers#guards) that waits makes the menu on screen busy.

Every prompt handler's event has `event.busy`, the handle of the busy its press started (nil with
`busy = false`):

```lua
{
    id = "crates",
    label = "Crates",
    prompts = { select = { label = "Pack", busy = { scope = "item", cancel = "Stop" } } },
    onSelect = function(event)
        for crate = 1, 8 do
            if event.busy:IsCanceled() then return true, ("Packed %d crates"):format(crate - 1) end

            event.busy:Set(crate / 8, ("%d of 8"):format(crate))
            Wait(1000)
        end

        return true, "Packed 8 crates"
    end,
}
```

## Canceling

With `cancel`, Back reads Cancel (or your label), and pressing it cancels the busy: it ends at
once, and a busy row, or the row a busy menu was pressed on, shows "Canceled." until the handler
shows a result of its own. A handler checks `event.busy:IsCanceled()` to stop.

A cancelable busy menu shows only Back; navigation stays off. Use it for a shop action the player
may stop, such as a fitting, not for a server call that has to finish.

```lua
{
    label = "Tailored Coat",
    busy = { scope = "menu", text = "Fitting", cancel = true },
    onSelect = function(event)
        for step = 1, 5 do
            if event.busy:IsCanceled() then return false, "Fitting stopped" end

            event.busy:Set(step / 5)
            Wait(1000)
        end

        return true, "Fitted"
    end,
}
```

## Starting one from script

| Method | Options | Returns |
|---|---|---|
| `menu:StartBusy(options?)` | `text`, `cancel`, `showDelayMs`, `max`, `durationMs`, `remaining`, `onCancel`, `onDone` | A busy handle |
| `item:StartBusy(options?)` | `text`, `cancel`, `spinner`, `showDelayMs`, `max`, `durationMs`, `remaining`, `onCancel`, `onDone` | A busy handle |

- `text`: the spinner text. A busy row shows it while it has focus and has no progress yet.
- `cancel`: `true` or a label, to let Back cancel it.
- `spinner`: `true` to show a busy row's progress in the spinner while it has focus, instead of on the row.
- `showDelayMs`: how long the spinner and the grayed rows wait before they show, `Config.busy.showDelayMs` (250) unless set.
- `max`: the value that means done, `1` by default, so `busy:Set(0.4)` shows 40%.
- `durationMs`: a time after which it ends by itself, filling its own progress meanwhile.
- `remaining`: `true` shows the time left instead of a percentage.
- `onCancel(event)` and `onDone(event)`: run when the player cancels it and when its
  `durationMs` is up. Their event has `menu` and, for a row, `item`.

A menu or row has one busy at a time: starting one ends the one it has, so `item:StartBusy` in a
handler takes over from the press's busy, and the row stays busy after the handler returns.

```lua
-- A still that cooks for two minutes, with the time left on the right, even after the player
-- walks off
{
    id = "still",
    label = "Copper Still",
    prompts = { select = "Brew" },
    busy = "item",
    onSelect = function(event)
        if not NativeShop.Request("startBatch") then return false end

        event.item:StartBusy({
            durationMs = 120000,
            remaining = true,
            cancel = "Dump",
            onCancel = function()
                NativeShop.Request("dumpBatch")
            end,
            onDone = function(done)
                done.item:ShowResult(true, "Batch ready")
            end,
        })
    end,
}
```

Busy rows are kept by the core while the shop is closed, but not across a restart of their
resource: keep what your script needs to start them again yourself.

## The busy handle

| Method | What it does |
|---|---|
| `busy:Set(value, text?)` | The progress: `value` from 0 to `max`, or nil for just the busy's text. `text` replaces the percentage |
| `busy:SetText(text)` | The spinner text; nil goes back to the default ("Processing", or `Config.busy.text`) |
| `busy:IsCanceled()` | True once the player canceled it, or once it has ended (also for a busy that could not start) |
| `busy:IsActive()` | Whether it still runs |
| `busy:Finish()` | Ends it now. A press's busy also ends when its handler returns |

Texts can be any text: a plain string, a game text, a [translated text](/shop/guide/translations) or
a [format](/shop/guide/formatting).

## Checks

| Name | What |
|---|---|
| `NativeShop.IsBusy()` | True while the menu on screen is busy |
| `menu:IsBusy()`, `item:IsBusy()` | Whether that menu or row is busy |

A handler that waits for the player, on a [picker, Confirm or Ask](./pickers), sets the busy menu
aside meanwhile, so the player can answer; it is busy again once they do.
