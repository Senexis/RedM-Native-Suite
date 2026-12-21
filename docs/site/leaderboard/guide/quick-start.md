# Quick Start

A team match that keeps its board current, lets players hold the leaderboard key to look, and
shows the results at the end.

```lua
-- fxmanifest.lua
dependency "native-leaderboard"
client_script "@native-leaderboard/client/api.lua"
```

```lua
local board = NativeLeaderboard.Create({
    title = "Shootout",
    columns = { "", "Kills", "Deaths", "Score" }, -- the first column has no title: see Rows
    rows = {
        { id = "blue", team = "Blue", color = "COLOR_BLUE", stats = { "", 0, 0, 0 } },
        { id = 1, name = GetPlayerName(PlayerId()), position = 1, stats = { "", 0, 0, 0 }, highlighted = true },
        { id = "red", team = "Red", color = "COLOR_RED", stats = { "", 0, 0, 0 } },
        { id = 2, name = "Micah", position = 2, stats = { "", 0, 0, 0 } },
    },
    mini = { column = 4 }, -- the small leaderboard at the top left of the HUD, with the score
    hold = true, -- holding the leaderboard key shows the standings
})

-- When a score changes, change only that row
board:SetRow(1, { stats = { "", 1, 0, 100 } })
board:SetRow("blue", { stats = { "", 1, 0, 100 } })

-- Any part: Set(part, value), Set(table), Set<Part>(value) and Update(table) do the same
board:SetTitle("Round 2")
print(board:GetTitle(), #board:Get("rows"))

-- At the end, add the results and show them
board:Update({
    hold = false,
    results = {
        winner = { name = "Blue", color = "COLOR_BLUE" },
        mvp = { name = GetPlayerName(PlayerId()) },
        rewards = { cash = 25, xp = 400 },
        voting = true,
    },
    onAction = function(action)
        if action == "accept" then
            TriggerServerEvent("my-match:leave")
        end
    end,
})

CreateThread(function()
    local ok, reason = board:Open("results")
    if not ok then
        print("The results didn't open: " .. reason)
    end
end)
```

Accept closes the results by default; `onAction` hears it first. When the match is over for good,
`board:Remove()` takes everything away.

## Where to go next

- [Rows](/leaderboard/board/rows) for every key a team or player row takes.
- [Results](/leaderboard/board/results) for the results screen and its prompts.
- [Screens](/leaderboard/board/screens) for opening, holding and the mini leaderboard.
