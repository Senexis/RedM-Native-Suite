# Quick Start

A letter the player reads with a command:

```lua
RegisterCommand("letter", function()
    local ok, reason = NativeTranslate.Open({
        rows = {
            { text = "A Letter From Home", style = "header" },
            "Dear Arthur,",
            "The farm is doing well. Come home before winter.",
            { text = "Your brother, John", style = "center" },
        },
    }, {
        onClose = function(event)
            print("The letter closed: " .. event.reason)
        end,
    })

    if not ok then
        print("The letter did not open: " .. tostring(reason))
    end
end)
```

The page opens over the game, and Back closes it.

## Where to go next

- [Layouts & Rows](/translate/pages/layouts) for the catalog, journal and newspaper pages, and
  every row style.
- [Opening & Closing](/translate/pages/opening) for errors, close reasons and interrupts.
