# The Law Messages

The game's wanted panel sits at the top right of the screen. It holds three law
messages, each 408 by 130 points, all in the same spot: a large title over a divider line and a
line of text under it. A message slides in when it shows and out when it hides, so the game
shows one at a time, and the next one replaces the last. Each message is a handle with a setter
for each property the game's HUD reads:

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the message shows; it slides in and out | `true` or `false` | `false` |
| `title` | The large text | A string or a [text value](/lib/building/texts), without color markup | The game's **WANTED** |
| `color` | The title's color, and the cooldown's drain | `"white"`, `"red"` or `"darkRed"` | `"white"` |
| `line1` to `line4` | The four lines under the title | A string or a text value, without color markup | `""` |
| `line` | Which line shows; changing it scrolls up or down to it | `1` to `4` | `1` |
| `knownPulse` | The title's pulse for a suspect the law knows, looping while on | `true` or `false` | `false` |
| `unknownPulse` | The title's pulse for a suspect it doesn't, looping while on | `true` or `false` | `false` |
| `shortCooldown` | The title's color draining away, short | `true` or `false` | `false` |
| `longCooldown` | The title's color draining away, long | `true` or `false` | `false` |

```lua
local message = NativeWanted.GetMessage(3) -- 1, 2 or 3

message:SetTitle("WANTED")                -- Set<Key>(value)
message:Set("color", "red")               -- Set(key, value)
message:Set({ line1 = "BOUNTY $25.00" })  -- Set(table)
message:Update({ line2 = "Murder" })      -- Update(table)
message:Get("line")                       -- Get(key)
message:GetVisible()                      -- Get<Key>()

message:SetVisible(true)                  -- slides it in
message:Flash()                           -- flashes the background once
message:SetLine(2)                        -- scrolls to line 2
message:SetVisible(false)                 -- slides it out
```

![A law message with WANTED in red over a divider and the line BOUNTY $25.00](/screenshots/wanted/wanted.webp)

*The message the code above sets: a red title and `line1`.*

Each setter returns `false` when it refused the value, with a warning in the F8 console. `nil`
(or `NativeWanted.unset` in a table) gives a key back to its default. Keys change on screen as
soon as they're set, also while the message shows.

## The flash

`message:Flash()` flashes the message's background once: it turns white in a tenth of a second and fades back in less than half a second, and the
game's `Wanted_Spotted` sound plays with it: the HUD plays it, so don't play it yourself as well.
It's an action, not a key: call it again for another flash, and another sound.

## Colors

The title and the cooldown's drain take one of three colors: `"white"` (the default), `"red"` or
`"darkRed"`. The pulses go from that color to white and back.

The title and the lines are plain text: `~COLOR_RED~` shows as text, and the line is cut off at
the next `~`. Use `color` for the title's color.

## Long texts

The title and the lines are centered in the panel. A text too long for it is clipped on both
sides, not shrunk, so keep them short.

## The cooldown

The cooldown empties the title's color from left to right, leaving it gray: in about 10 seconds
for the short one and 35 for the long one. Hide the message when it ends.

![The WITNESS message during the cooldown: the title gray from the left through WI, still red after, over the line Murder](/screenshots/wanted/cooldown.webp)

## Who sets it

The last resource to set a key wins, and `Get` returns the key as it shows, whoever set it. When
a resource stops, the keys it set go back to their defaults, so a message it showed slides out.
When native-wanted restarts, each resource's API gives it the keys that resource set again; when
it stops, every message slides out.

Nothing in native-wanted shows a message: it shows only when a resource asks. For an example that sets them in
sequence, see [The Example's Steps](./steps).

## What the HUD does

The game hides the panel with the rest of the HUD: under the pause menu, and while the game's
idle camera runs (when the player has pressed nothing for a while). It comes back after.
