# Quick Start

A newspaper the player reads in hand:

```lua
RegisterCommand("paper", function()
    local ok, reason = NativeDocuments.Open({
        kind = "newspaper",
        paper = "nh",
        edition = 3,
        articles = { "D_RBRAN" },
    }, {
        onClose = function(event)
            print("The newspaper closed: " .. event.reason)
        end,
    })

    if not ok then
        print("The newspaper did not open: " .. tostring(reason))
    end
end)
```

The player takes the newspaper out and unfolds it, and Back folds it away.

## Where to go next

- [The Journal](/documents/display/journal) and [The Newspaper](/documents/display/newspaper) for
  each kind's keys.
- [Opening & Closing](/documents/display/opening) for your own prop, changes and close reasons.
