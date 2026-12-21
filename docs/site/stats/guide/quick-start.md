# Quick Start

Open the screen from any client script, in a thread:

```lua
CreateThread(function()
    local ok, reason = NativeStats.Open()
    if not ok then
        print("The stats screen didn't open: " .. reason)
    end
end)
```

Open one page alone. Backing out of it closes the
screen:

```lua
NativeStats.Open({ page = "health" })
```

## Adding your own values

Add a builder for a page. It gets the page as the game filled it and changes it:

```lua
local job = { name = "Bounty Hunter", level = 12, xp = 340, nextXp = 500 }

NativeStats.AddBuilder("general", function(page)
    -- A line on the General card
    page.card.lines[#page.card.lines + 1] = { label = "Bounty Hunter", value = "Level " .. job.level }

    -- A group and a row on the General page, with an info box of its own
    page.rows[#page.rows + 1] = { group = "Role" }
    page.rows[#page.rows + 1] = {
        label = job.name,
        value = "Level " .. job.level,
        info = {
            description = "Hunt down outlaws for the law, alive or dead.",
            attributes = {
                { label = "Progress to Next Level", value = ("%d/%d XP"):format(job.xp, job.nextXp) },
            },
        },
    }
end)
```

The builder runs whenever the page is built: when the screen opens, when the page shows, and
every second while it shows, so `job` can change and the screen follows. Fill General Stats the
same way; its card shows once it has rows:

```lua
NativeStats.AddBuilder("stats", function(page)
    page.rows = {
        { group = NativeStats.GetGameText("PMPLAYER_LIFE_STATS") },
        { label = "Bounties Collected", value = "27" },
        { label = "Outlaws Captured Alive", value = "19" },
    }
end)
```

Texts are strings, game texts (`NativeStats.GetGameText("PMPLAYER_LIFE_STATS")`) or your
resource's own translated texts (`NativeLib.Text.GetText(key)`).

## Where to go next

- [Pages](/stats/screen/pages): every key of a page.
- [Builders](/stats/screen/builders): order, the context, and removing them.
