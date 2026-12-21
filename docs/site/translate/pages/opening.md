# Opening & Closing

```lua
local opened, reason = NativeTranslate.Open(page, {
    interrupts = { combat = false }, -- over the resource's interrupts; false turns every check off
    onClose = function(event)
        print(event.reason, event.shown)
    end,
})
```

`Open` returns the page's handle, or `false` and a `reason`. `options.interrupts` is a table over
the resource's interrupts, or `false` for none; `options.onClose` is optional.

| `reason` | Means |
| --- | --- |
| `"busy"` | Another page is open (whichever resource opened it), the game's own overlay is, or the game refused the launch. |
| `"disabled"` | A resource turned the suite's UIs [off](/lib/guide/interrupts#turning-every-ui-off). |
| `"bad page"` | The page has no layout by that name, or is no table. |
| `"error"` | The overlay did not launch, or `native-translate` gave no answer. |
| `"stopped"` | `native-translate` isn't running. |
| an interrupt's name | One of the [interrupts](/translate/reference/configuration#library-settings) holds, such as `"combat"`. The player is told why. |

## Changing an open page

The handle takes every setter form the suite's handles take. Each change writes the page again;
the layout stays as it opened. Rows and struck-through lines the new rows leave out are emptied on
screen.

```lua
opened:SetRows({ "Dear Arthur,", "Come home soon." }) -- or opened:Set("rows", { ... })
opened:Set({ heading = "Extra!" })                   -- or opened:Update({ ... }), for a newspaper
opened:SetDeck(4)                                    -- a minigame page's card set
print(opened:GetLayout(), #opened:Get("rows"))
opened:Close()                                       -- or check opened:IsOpen()
```

The handle's methods:

| Call | Does |
| --- | --- |
| `page:Set(key, value)`, `page:Set({ ... })`, `page:Update({ ... })` | Changes keys; each replaces the page's own. Returns `false` once the page closed. |
| `page:Get(key)`, `page:Get<Key>()` | Gets a key as it was set (`layout`, `rows`, `heading`, `subheadings`, `body`, `articles`, `article`, `deck`); `nil` once the page closed. For a newspaper, `article` is the article on show. |
| `page:Close()` | Closes the page with the overlay's close animation; `false` when it already closed. |
| `page:IsOpen()` | Whether this page is still open. |

## Closing

The overlay closes on Back, the `minigame` page too, though it shows no Back prompt (see
[Minigame](/translate/pages/layouts#minigame)). `NativeTranslate.Close()` closes the page your resource opened, and
`NativeTranslate.IsOpen()` tells whether any page is open. A page goes when the resource that
opened it stops.

`onClose` gets `event.reason` and `event.shown` (whether the overlay showed at all):

| Reason | Means |
| --- | --- |
| `"player"` | The player closed it. |
| `"script"` | `NativeTranslate.Close()`. |
| `"disabled"` | A resource turned the suite's UIs off. |
| `"error"` | The overlay didn't show within `Config.showTimeoutMs`, or a minigame page's card set didn't load or doesn't exist. |
| `"stop"` | `native-translate` stopped. |
| an interrupt's name | An interrupt started, such as `"damage"`. The player is told why, except for a black screen. |

With `interrupts = false` no check counts and the player is told nothing, as when the overlay is
part of another UI that has its own checks, such as the catalog's Read.
