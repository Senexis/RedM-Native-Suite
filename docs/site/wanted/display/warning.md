# The Bounty Hunter Warning

The bounty hunter warning shows in the location bar's spot, at the top center of the screen:
**HUNTED** in red over a divider line, with a red skull and **Bounty Hunters** under it. It's a handle like the messages:

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the warning shows | `true` or `false` | `false` |
| `title` | The large text | A string or a [text value](/lib/building/texts) | The game's **HUNTED** |
| `text` | The line beside the skull | A string or a text value | The game's **Bounty Hunters** |

```lua
local warning = NativeWanted.GetWarning()

warning:SetVisible(true)
Wait(4000)
warning:SetVisible(false)
```

The skull, the colors and the layout are the game's own.

![The bounty hunter warning: HUNTED in red over a divider line, a red skull and Bounty Hunters](/screenshots/wanted/hunted.webp)

## The texts

The warning's texts aren't fields the game's scripts set: the game's UI file names its own text
keys (`LAW_UI_HUNTED` and `LAW_UI_BOUNTY_HUNTERS`). `title` and `text` replace those keys' texts,
and clearing one (or your resource stopping) gives the game's text back.

::: warning Not checked in game
The warning is thought to keep the texts it shows the first time in a game session, and so a change
to them to show only once the player rejoins. This is inferred, not tested. Set the texts before
the warning first shows. In debug mode, a change after it has shown warns in the F8 console.
:::
