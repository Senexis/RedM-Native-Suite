# Rows

## Title & columns

```lua
NativeLeaderboard.Create({
    title = "Showdown",
    titleColor = "COLOR_GOLD",
    columns = { "", "Kills", { text = "Deaths", color = "COLOR_RED" }, "Score" },
    rows = { ... },
})
```

`columns` takes up to five titles, left to right; a title is a text or `{ text, color }`. The
title row shows them over the list.

::: tip The first column
The first column shows no title and takes a text. Give it an empty title and start your numbers
in the second.
:::

## Rows

`rows` is the list, in the order it shows: the board never sorts, so put rows in the order you
rank them and give each player its `position`. A row is a team, a player or a blank.

### Players

| Key | Type | Shows |
| --- | --- | --- |
| `id` | any | The row's id, for `board:SetRow`. |
| `name` | text | The player's name. |
| `color` | color | The name's color (white). |
| `position` | text | The place at the left, such as `1`. |
| `stats` | list | Up to five values (numbers or texts), under the columns. |
| `highlighted` | boolean | The row stands out: the player's own row. A board with a [cursor](/leaderboard/board/screens#the-cursor) highlights the cursor's row instead. |
| `avatar` | `{ dict, texture }` | The picture by the name. |
| `dimmed` | boolean | The picture faded, as for a player who is out. |
| `avatarAlpha` | integer | The picture's exact alpha, 0-255, over `dimmed`. |
| `level` | text | The rank badge with the player's level. |
| `spectating` | boolean | The spectating icon in the badge's place. |
| `rankVisible` | boolean | Shows or hides the rank badge; by default it shows with a `level` while not `spectating`. `NativeLeaderboard.unset` gives it back. |
| `blip` | string or `{ name, color }` | A blip icon by the name, such as `"BLIP_AMBIENT_KING"`. |
| `headset` | `true` or color | The headset icon, as for a player who talks. |
| `crossed` | `true` or color | A big cross over the picture (red). |
| `mark` | `"tick"` or `"cross"` | A small mark over the picture, in the name's color. |

### Teams

A row with `team` is a team's header: `team` is its name, `color` its color (also the values'
color), and `stats` the values under the columns (the team's totals; the board doesn't add them
up). Put each team's players after it.

![The Team Shootout standings: Blue Team and Red Team header rows with their totals, each followed by its three players](/screenshots/leaderboard/teams.webp)

### Blanks

`{ blank = true }` is an empty row. A list with fewer than three rows is filled with blanks to
four.

## Changing rows

```lua
board:SetRow(2, { stats = { "", 3, 2, 900 }, crossed = true }) -- merge keys into one row
board:SetRow(2, false)                                     -- remove it
board:SetRows(newRows)                                     -- replace every row
```

`SetRow` returns `false` for an id the board doesn't have (with a debug warning), and
`NativeLeaderboard.unset` as a value clears that key of the row. Only the fields that changed are
written. The game's list is filled again only when the rows' order, or which rows there are,
changes; rows keep their place on screen when only their values
change. `SetRows` keeps each row with the same `id` as before, so replacing the rows with the same
players in the same order costs no more than `SetRow`.
