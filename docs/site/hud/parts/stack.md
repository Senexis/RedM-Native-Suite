# Score Stack

A stack of rows at the bottom right of the screen, part of the game's multiplayer HUD. Each row is
a dark strip with a text on the left and, on the right, a second text, a time or a small meter.
Use it for any short list next to the HUD: standings, a posse's score, a lap time, a stamina bar.

![The score stack as race standings: four place rows with the first highlighted in yellow, a lap time row and a stamina meter row](/screenshots/hud/standings.webp)

The stack isn't part of the central block, so it has its own handle: show it with a HUD, or
alone.

```lua
local stack, rows = NativeHud.ShowStack({
    rows = {
        { id = "posse", text = "Posse Score", rightText = 1250 },
        { id = "lap", kind = "time", text = "Lap", time = 65300 }, -- 0:01:05
        { id = "stamina", kind = "meter", text = "Stamina", value = 0.6, fillColor = "COLOR_YELLOW" },
    },
})

rows[2]:SetTime(66000)
stack:GetRow("stamina"):SetValue(0.4)
```

Rows are listed top to bottom. A stack without rows doesn't show.

## Rows

Each row is one of three kinds, the stack's three row templates. Every row has a background
color; the other keys depend on its kind.

![The three row kinds: Posse Score 1,250 on a blue strip, Lap 0:01:05 on a black strip, and a Stamina meter on a red strip](/screenshots/hud/stack.webp)

*A `texts`, a `time` and a `meter` row, each with its own `backgroundColor`.*

| Kind | Shows | Keys |
| --- | --- | --- |
| `"texts"` (by default) | Two texts. | `text`, `rightText` |
| `"time"` | A text and a time. | `text`, `time` |
| `"meter"` | A text and a small bar. | `text`, `value`, `fillColor`, `trackColor` |

| Key | Type | Meaning |
| --- | --- | --- |
| `kind` | string | `"texts"`, `"time"` or `"meter"`. |
| `text` | text | The text on the left. |
| `rightText` | text | The text on the right of a `texts` row. |
| `time` | number | The time on the right of a `time` row, in milliseconds. The game shows it as hours, minutes and seconds, `0:01:05` for `65300`, without tenths. The stack doesn't count: write the time you want shown. |
| `value` | number | How full a `meter` row's bar is, 0 to 1. |
| `fillColor` | color | The bar's filled part. Red by default. |
| `trackColor` | color | The bar's empty part. White by default. |
| `backgroundColor` | color | The row's strip, drawn see-through. Black by default. |
| `id` | string or number | Your own name for the row, for `stack:GetRow(id)`. Not shown. |

Texts are plain strings, numbers, or a game text from `NativeHud.GetGameText(key)`. Colors are
names from the game's palette (`"COLOR_BLUE"`) or their hashes. A key of the wrong kind is left
out (with a warning in debug mode). A key set to `false` goes back to the game's default. Keys of
another kind are kept, so a row that changes kind shows them.

## The stack

`NativeHud.ShowStack(definition)` gives back the stack's handle and its rows' handles, top to
bottom. The stack takes:

| Key | Type | Meaning |
| --- | --- | --- |
| `rows` | table | The rows' keys, top to bottom. |
| `visible` | boolean | Whether the stack shows. `true` by default; `false` hides it while its rows stay. |

| Call | Does |
| --- | --- |
| `stack:AddRow(row, position)` | Adds a row at a place from 1 at the top (at the bottom by default; a place out of range is clamped) and gives back its handle, or `nil` for a stack that is gone. |
| `stack:GetRow(id)` | Gives back the row with that `id`, or nil. |
| `stack:GetRows()` | Gives back every row's handle, top to bottom. |
| `stack:SetRows(rows)` | Replaces every row, and gives back `ok` and the new rows' handles. The old rows' handles stop working. |
| `stack:SetVisible(visible)` | Shows or hides the stack while its rows stay. |
| `stack:Hide()` | Takes the stack off. |
| `stack:IsShown()` | Whether this stack is the one on screen. |

`NativeHud.IsStackShown()` says whether any stack is on screen, and `NativeHud.HideStack()` hides
the stack this resource showed. `stack:Set(key, value)`, `stack:Set(table)`, `stack:Update(table)`,
`stack:Set<Key>(value)` and `stack:Get<Key>()` work as on every handle.

## A row

| Call | Does |
| --- | --- |
| `row:Set<Key>(value)` | Sets one key, such as `row:SetText("2nd")` or `row:SetFillColor("COLOR_RED")`. |
| `row:Set(key, value)`, `row:Set(table)`, `row:Update(table)` | Sets one or several keys. |
| `row:Get<Key>()`, `row:Get(key)` | Reads a key; `row:GetPosition()` gives its place from 1 at the top. |
| `row:MoveTo(position)` | Moves the row to another place. |
| `row:Remove()` | Takes the row out. |
| `row:Exists()` | Whether the row is still in the stack on screen. |

Standings that change are rows that move: when a rider overtakes the one ahead, move their row up
and write each row's place again.

```lua
local function overtake(row)
    row:MoveTo(row:GetPosition() - 1)
    for place, each in ipairs(stack:GetRows()) do
        each:SetText(("%d."):format(place))
    end
end
```

## Who owns the stack

There is one stack at a time. Showing a stack replaces the one on screen, whichever resource
showed it, and the old stack's handles go stale: their calls do nothing and return `false` (`nil`
for `AddRow` and `GetRow`). The replaced resource hears `native-hud:stackReplaced` (see
[Events](/hud/reference/events)). `NativeHud.HideStack()` hides only this resource's stack, and a resource's stack goes when the
resource stops.

The stack and the [HUD](/hud/parts/ownership) have separate owners: hiding a HUD leaves the stack,
and the other way round.

## Where it shows

The stack is part of the game's generic multiplayer HUD, at the bottom right. It shows where the game shows that HUD, and hides with it in full-screen menus such as
the map and the pause menu.

The game's UI has a fourth row template, a text with pickups, but no layout for it, so it isn't
offered.
