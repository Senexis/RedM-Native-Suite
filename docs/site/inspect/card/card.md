# The Inspect Card

The weapon inspect card is a panel with the weapon's name between two dividers, five stat bars,
the condition bar, and a tip under a divider. It sits at the bottom left of the screen, where the
radar is. It takes no input: the player can still move and look around while it shows.
`NativeInspect.GetCard()` gives its one handle.

```lua
local card = NativeInspect.GetCard()
card:SetTitle("Litchfield Repeater")
card:Show()
```

## Showing it

| Call | What it does |
| --- | --- |
| `card:Show()` | Puts the card on screen. The game loads its flow block first, so it comes up a moment later. It stays until a resource hides it, or the resource that showed it stops. Returns `false` when `native-inspect` isn't started; the card shows when it starts. |
| `card:Hide()` | Takes the card down. Returns `false` when `native-inspect` isn't started. |
| `card:IsShown()` | Whether the card is on screen or on its way, whichever resource showed it. |

Keys can be set before `Show` and while the card shows; they're written at once. If the flow block
doesn't load within `Config.flowTimeoutMs`, the card warns in the F8 console and gives up:
`IsShown()` is `false` again.

## The keys

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the panel shows while the card is up | `true` or `false` | `true` |
| `title` | The weapon's name at the top. A line break (`~n~`) shows as a space | A string or a [text value](/lib/building/texts) | Empty |
| `tip` | The line at the bottom | A string or a text value | Empty |
| `damage`, `range`, `fireRate`, `reloadTime`, `accuracy` | Each stat bar's value: the bright fill | A number from 0 to 100 | `0` |
| `damageMax`, `rangeMax`, ... | How far each bar's track goes | A number from 0 to 100 | `0` |
| `damagePerfectCondition`, `rangePerfectCondition`, ... | Each bar's value in perfect condition: the red part from the value up to it, which shows the wear | A number from 0 to 100 | `0` |
| `condition` | The condition bar's value | A number from 0 to 100 | `0` |
| `conditionMax` | How far the condition bar's track goes | A number from 0 to 100 | `0` |

Every key has its setter and getter (`card:SetFireRateMax(80)`, `card:GetFireRateMax()`).
`card:Set(key, value)`, `card:Set({ ... })` and `card:Update({ ... })` set any of them, and
`NativeInspect.unset` clears one in a patch. The last resource to set a key wins; when it stops,
the key goes back to its default.

A call returns `false` and warns in the F8 console when the key isn't one of the table above or the
value is the wrong kind (a bar takes a number from 0 to 100, `visible` a boolean, `title` and
`tip` a text, which can also be a number).

The bars are labeled **Damage**, **Range**, **Fire Rate**, **Reload**, **Accuracy** and **Condition**.
The card has no key for these labels, so they can't be changed.

## How the bars read

Each stat bar shows three parts: a bright white fill up to the value, a red part from there up
to the value in perfect condition, and a gray track on to the maximum. A clean weapon has its
value equal to its perfect condition, so it shows no red; on a dirty one the red part is the wear,
what cleaning would give back.

![The example's demo card Custom Rifle: five stat bars with white fills, red parts up to their perfect condition and gray tracks, the Condition bar, and the tip Every bar, set by hand](/screenshots/inspect/demo-card.webp)

*`/inspect demo` in example-inspect.*

## The HUD

While the card shows, `native-inspect` turns on the HUD context `Config.hudContext` sets
(`HUD_CTX_INSPECT_ITEM` by default), which takes the radar away. The radar comes back when the card
goes. `Config.hudContext` changes or turns it off.

The card hides while the pause menu is open and comes back after it closes. The weapon wheel
shows over it.
