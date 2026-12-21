# The Totals, Timer & Menu

## The totals stack

The totals stack sits at the top right of the screen, under the HUD's cash. Poker's five community
cards come first. Each slot keeps its place even with no texture, so a card the table hasn't dealt
shows as a gap unless it's `faceDown`. Then comes a row per total, each a text over an amount.

![The totals stack with two rows: Open Ends 1|0 and Edge Score 1](/screenshots/minigames/dominoes-ends.webp)

*The example's dominoes, with the line's open ends and their sum as rows.*

![Poker's community cards K, 8 and J over the rows Pot $2.50 and Your stack $19.50](/screenshots/minigames/poker-totals.webp)

*The example's poker, on the flop.*

```lua
tableHandle:GetTotal(1):Update({ text = "Pot", money = "$5.00" })
tableHandle:GetTotal(2):SetVisible(false)
```

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the row is in the stack | `true` or `false` | `true` |
| `text` | The row's text | A string or a [text value](/lib/building/texts) | `""` |
| `money` | The row's amount | A string or a text value | `""` |

The HUD lists every row from the start, empty ones too; a row that isn't `visible` leaves the
stack.

## The score timer

The score timer sits at the top of the screen: a timer with a score on each side.

![The score timer: a blue score of 0 and a red score of 1 on either side of a red 0:03](/screenshots/minigames/fillet-score.webp)

```lua
tableHandle:GetTimer():Update({ visible = true, text = "0:10", leftScoreVisible = true, leftScore = "3" })
```

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the timer shows | `true` or `false` | `false` |
| `text` | The timer's text | A string or a text value | `""` |
| `low` | The timer's text in red | `true` or `false` | `false` |
| `message` | The line under the timer | A string or a text value | `""` |
| `messageLow` | The line in red | `true` or `false` | `false` |
| `leftScoreVisible`, `rightScoreVisible` | Whether a score shows | `true` or `false` | `false` |
| `leftScore`, `rightScore` | A score | A string or a text value | `""` |
| `leftScoreColor`, `rightScoreColor` | A score's background color | A color's name, such as `"COLOR_RED"` | `"COLOR_MP_OBJECTIVE_FRIENDLY"`, `"COLOR_MP_OBJECTIVE_ENEMY"` |
| `leftScoreTextColor`, `rightScoreTextColor` | A score's text color | A color's name | The template's own until set |

## The rules menu

The rules menu is a side menu of its own flow block, `minigames/minigames_menu_flow`, entered at
poker's page (`menu_poker`) for every game: it has a picture and a description under the header,
all of them yours to fill.

The menu sits over the player stack at the bottom left, and the seats would show through it, so
the player stack hides while the menu shows and comes back when it closes (unless
`playersVisible` is `false`). The menu has no divider over the footer, so the footer line sits under the description without one.

```lua
tableHandle:GetMenu():Update({
    header = "Poker",
    subHeader = "Texas Hold'em",
    description = "Each player is dealt two cards...",
    visible = true,
})
```

![The rules menu over the table: Poker, Texas Hold'em, the dealer chip picture, the rules and the footer "Blinds 25¢ & 50¢" with no divider over it; the seats hide while it shows](/screenshots/minigames/rules-menu.webp)

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the menu shows | `true` or `false` | `false` |
| `header` | The menu's title | A string or a text value | `""` |
| `subHeader` | The line under the title | A string or a text value | `""` |
| `footer` | The line at the bottom | A string or a text value | `""` |
| `description` | Poker's description | A string or a text value | `""` |
| `textureDictionary` | Poker's picture's texture dictionary | A dictionary's name | `""` |
| `texture` | Poker's picture | A texture's name | `""` |

A game text (`NativeLib.Text.GetGameText(key)`) is written as the field's label key, any other
text as its raw text.
