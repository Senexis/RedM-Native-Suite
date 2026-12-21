# The Table

The table game HUD is one of the game's flow blocks, `minigames/minigames_preloader_flow`. It is
loaded with the data it reads built first. One table
shows at a time, for the resource that opened it.

```lua
local tableHandle = NativeMinigames.Open("poker", 1)
```

![A poker table on the flop: the seats at the bottom left with their lines (Called, Checked, a faded Folded seat) and your two cards face up, the community cards, the pot and your stack at the top right](/screenshots/minigames/table.webp)

| Game | Entry point | Seats | Tokens a seat | Community cards | Total rows | Sets |
| --- | --- | --- | --- | --- | --- | --- |
| `"poker"` | `card_set_1` to `card_set_9` | 6 | 2 cards | 5 | 6 | 9 |
| `"dominoes"` | `dominos_set_1` to `dominos_set_6` | 4 | 15 tiles | none | 2 | 6 |
| `"fillet"` | `fivefingerfillet` | 2 | 5 lives | none | 4 | 1 |

These are the HUD's only limits: `tableHandle:GetLimits()` gives them
for the open table. Opening a table again from the same resource replaces it; another resource's
open table refuses it until that one closes.

## The table's keys

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `playersVisible` | Whether the player stack shows. It hides while the [rules menu](./totals#the-rules-menu) shows, whatever this says | `true` or `false` | `true` |
| `totalsVisible` | Whether the totals stack shows | `true` or `false` | `true` |
| `tokenDictionary` | The texture dictionary every token is drawn from | A dictionary's name | The set's (`card_set_1`, `dominos_set_1`, `minigames_hud` for fillet) |

```lua
tableHandle:SetTotalsVisible(false)       -- Set<Key>(value)
tableHandle:Set("playersVisible", true)   -- Set(key, value)
tableHandle:Update({ totalsVisible = true })
tableHandle:GetTokenDictionary()          -- Get<Key>()
```

The entry point loads the set's dictionary: another dictionary in `tokenDictionary` shows only
when something else loaded it.

## The parts

| Call | Gives |
| --- | --- |
| `tableHandle:GetPlayer(index)` | A seat, from the bottom of the player stack. See [The Seats](./seats). |
| `tableHandle:GetCommunityCard(index)` | A community card (poker only). See [The Seats](./seats#tokens). |
| `tableHandle:GetTotal(index)` | A row of the totals stack. See [The Totals, Timer & Menu](./totals). |
| `tableHandle:GetTimer()` | The score timer at the top. See [The Totals, Timer & Menu](./totals#the-score-timer). |
| `tableHandle:GetMenu()` | The rules menu. See [The Totals, Timer & Menu](./totals#the-rules-menu). |

Each setter returns `false` when it refused the value, with a warning in the F8 console. `nil`
(or `NativeMinigames.unset` in a table) gives a key back to its default. Keys change on screen as
soon as they're set.

## Closing

`NativeMinigames.Close()` (or `tableHandle:Close()`) takes the HUD and its menu off the screen
and removes the datastore. The table also
closes when the resource that opened it stops. When `native-minigames` restarts, the API opens
the table again and gives it every key you set.
