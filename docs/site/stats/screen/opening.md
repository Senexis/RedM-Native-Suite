# Opening & Closing

## Opening

`NativeStats.Open(options)` opens the screen. Call it from a thread: it waits for the game to
allow the app.

| Option | Meaning |
| --- | --- |
| `page` | `"general"`, `"health"`, `"stamina"`, `"deadeye"` or `"horse"`: open that page alone. Backing out of it closes the screen. General Stats has no page of its own to open. |
| `interrupts` | A table of check to `true`, `"open"`, `"close"` or `false` over `NativeLib.GetInterrupts()`, or `false` to turn every check off for this open. See [interrupts](/lib/guide/interrupts). |

It gives back `true`, or `false` and why:

| Reason | Meaning |
| --- | --- |
| `"open"` | The screen is open already. |
| `"disabled"` | A resource turned the suite's UIs off. |
| `"unknownPage"` | `page` isn't one of the pages above. |
| `"hidden"` | A builder hid the page (`hidden = true`), or the `stats` page (General Stats) has no rows. |
| `"busy"` | The game won't launch the app now, as when another UI app runs. |
| an interrupt's reason | Such as `"dead"` or `"combat"`. |

From the server, `NativeStats.OpenFor(player, options)` opens it on a player's client the same way.

## While it is open

`NativeStats.IsOpen()` gives back whether it
is open and the page it last showed. The page that shows and the cards are built again every
`Config.refreshIntervalMs`.

## Closing

The screen closes when the player backs out of it, when `NativeStats.Close()` or the server's
`NativeStats.CloseFor(player)` closes it, when an [interrupt](/lib/guide/interrupts) starts, and
when a resource turns the suite's UIs off. The `native-stats:closed` [event](/stats/reference/events)
says why.

## When the game opens it

The game can launch the stats app itself. `native-stats` takes such a launch over and fills it,
unless an interrupt applies or the suite's UIs are off, when it closes it again.
