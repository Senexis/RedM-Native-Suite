# Results

The results screen shows after a match: the winner, the MVP, the rewards, the vote and up to five
prompts, with the list behind them that the player can bring forward.

```lua
board:Update({
    results = {
        winner = { name = "Blue Team", color = "COLOR_BLUE" },
        mvp = { name = "Arthur" },
        rewards = { gold = 0.12, cash = 25.5, xp = 400 },
        voting = true,
        prompts = { option = "Play Again" },
    },
})
board:Open("results")
```

## Parts

::: details Winner
![The winner's label WINNER over the name SleepyDuck3525 in blue handwriting](/screenshots/leaderboard/winner.webp)
:::

::: details Rewards and MVP
![The rewards 0.12 gold, 25.50 cash and 400 XP with their icons, over the MVP label and the name Sadie in red](/screenshots/leaderboard/rewards-mvp.webp)
:::

| Key | Type | Shows |
| --- | --- | --- |
| `winner` | `{ name, label?, color?, labelColor?, plural? }` | The winner. `label` is the game's "WINNER" by default, or "WINNERS" with `plural = true`. |
| `mvp` | `{ name, label?, color?, labelColor? }` | The MVP. `label` is the game's "MVP" by default. |
| `rewards` | `{ gold?, cash?, xp? }` | The rewards with the game's icons, shown while the details are (the `toggle` prompt). Numbers show with gold and cash with two decimals, XP as a whole number; a text shows as it is. |
| `voting` | boolean | The like and dislike prompts. |
| `revealed` | boolean | The list shows over the results at first. |
| `prompts` | table | `accept`, `back`, `option`, `toggle` and `reveal`: `true` for the game's text, your own text, or `false`. `accept` and `reveal` are on unless you turn them off. |
| `promptsEnabled` | table | The same prompts to `false` to show one disabled. |
| `timer` | `{ label?, text?, seconds? }` | The two texts at the top right of the results: a small label over a large time. `seconds` counts down from when you set it, shown as `00:30` and stopping at `00:00`, such as `{ label = "Next match in", seconds = 30 }`; `text` is a time that doesn't count. |
| `voteEnabled` | boolean | Whether the like and dislike prompts can be used. They can until the player votes; `NativeLeaderboard.unset` gives the default back. |

`board:Update({ results = { mvp = false } })` hides one part; `results = false` clears them all.
`board:Reveal(true)` brings the list forward from your own code.

## Actions

Each prompt is an action. `onAction(action, board, row)` hears it first, in your resource; return
`false` to skip what the board does by default (`row` is only set for `focus`).

| Action | By default |
| --- | --- |
| `accept` | Closes the results, with the game's sound. |
| `back` | Closes the results. |
| `option` | Nothing: it's yours. |
| `toggle`, `reveal` | Brings the list forward, or sends it back. |
| `like`, `dislike` | Keeps the vote (`board:GetVote()`) and turns both vote prompts off. |
| `focus` | Nothing: the [cursor](./screens#the-cursor) moved to the row with the id `row`. |
| `closed` | A screen closed. |
| `replaced` | Another board took over; this one is gone. |

`onAction` must answer at once: start a thread for anything that waits.

```lua
onAction = function(action)
    if action == "option" then
        CreateThread(function()
            TriggerServerEvent("my-match:again")
        end)
        return false
    end
end
```
