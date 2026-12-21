# The Screen

The game's death screen fills the screen with the frozen frame of the moment the player died,
turned and inked. Over it, one line under another: **Killed by**, the killer's name, the
killer's posse and how the player died, each between dividers, then the kills and deaths
between the two players. A help text box can sit over it. The screen is one handle with a setter
for each property the game's screen reads:

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the screen shows; it turns and inks in | `true` or `false` | `false` |
| `action` | The line over the killer | A string or a [text value](/lib/building/texts) | The game's **Killed by** |
| `opponent` | The killer's name | A string or a text value | `""` |
| `posse` | The killer's posse | A string or a text value | `""` |
| `cause` | How the player died | A string or a text value | `""` |
| `kills` | The first number of the tally | A whole number, 0 or more | `0` |
| `deaths` | The second number of the tally | A whole number, 0 or more | `0` |
| `ratioVisible` | Whether the tally shows | `true` or `false` | `false` |
| `helpText` | The help text box's text, which takes colors such as `~COLOR_RED~` | A string or a text value | `""` |
| `helpTextVisible` | Whether the help text box shows | `true` or `false` | `false` |
| `opponentLines` | The dividers around the killer's name | `true` or `false` | `true` |
| `posseLines` | The dividers around the posse | `true` or `false` | `true` |
| `causeLines` | The dividers around the cause | `true` or `false` | `true` |
| `variation` | Nothing: a field the screen doesn't show | A whole number | `0` |
| `promptTitle` | A title under the prompts, below a divider; empty shows neither | A string or a text value | `""` |

```lua
local screen = NativeDeath.GetScreen()

screen:SetOpponent("Wade Barrow")           -- Set<Key>(value)
screen:Set("cause", "Shot")                 -- Set(key, value)
screen:Set({ kills = 2, deaths = 3 })       -- Set(table)
screen:Update({ ratioVisible = true })      -- Update(table)
screen:Get("cause")                         -- Get(key)
screen:GetVisible()                         -- Get<Key>()

screen:SetVisible(true)                     -- shows it
screen:SetVisible(false)                    -- hides it
```

Each setter returns `false` when it refused the value, with a warning in the F8 console. `nil`
(or `NativeDeath.unset` in a table) gives a key back to its default. Keys change on screen as
soon as they're set, also while the screen shows. The help text box hides while the pause menu is
open and shows again a moment after it closes.

![The death screen after another player's kill: Killed by Wade Barrow, The Barrow Boys, Shot with a Cattleman Revolver and the tally 2 over 3, with the help text box at the top left](/screenshots/death/screen-player.webp)

::: details Killed by an animal
![The death screen reading only Mauled by a bear, with no killer, posse or tally, and only the Toggle Respawn and Respawn prompts](/screenshots/death/screen-animal.webp)
:::

## The frozen frame

The picture behind the text is the game's own: the kill cam (`_CREATE_KILL_CAM`) takes it.
Nothing else fills it: without a
kill cam the screen shows whatever the game's texture held, which looks like stripes. So open
the screen on a kill cam, as `example-death` does (also for `/death show`); see
[The Example's Rules](./rules). While the screen shows, native-death calls the native the game
calls every frame with it.

## Who sets it

The last resource to set a key wins, and `Get` returns the key as it shows, whoever set it. When
a resource stops, the keys it set go back to their defaults, so a screen it showed hides. When
native-death restarts, each resource's API gives it the keys that resource set again; when it
stops, the screen hides.

`NativeDeath.GetState()` says whether the screen can show: `"ready"` once its flow block loaded,
`"loading"` before, `"failed"` when the game wouldn't load it, `"stopped"` when native-death doesn't run.

Nothing in native-death shows the screen: it shows only when a resource asks. To show it from a
player's death, see [The Example's Rules](./rules).
