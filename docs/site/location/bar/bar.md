# The Location Bar

The bar is the game's location message: the HUD shows it on the feed's location channel, at the
top center of the screen, with a picture of the place name over a divider line and a line of
text under it. It slides in, stays for a few seconds and slides out.

![The location bar: VALENTINE over THE HEARTLANDS, NH, a divider, and 12:00PM | 9°C under it](/screenshots/location/bar-time.webp)

The bar is a handle with a setter for each property the message carries:

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `location` | The place name's picture | A texture in the game's `feed_location` dictionary, such as `"TOWN_VALENTINE"`; `""` for none | `""` |
| `text` | The line under the name | A string or a [text value](/lib/building/texts), which takes colors such as `~COLOR_RED~` | `""` |
| `durationMs` | How long it shows | A whole number of ms above 0 | `4000` |

```lua
local bar = NativeLocation.GetBar()

bar:SetLocation("TOWN_VALENTINE")      -- Set<Key>(value)
bar:Set("text", "8:05AM | 71°F")       -- Set(key, value)
bar:Set({ durationMs = 6000 })         -- Set(table)
bar:Update({ text = "Hello" })         -- Update(table)
bar:Get("location")                    -- Get(key)
bar:GetDurationMs()                    -- Get<Key>()

bar:Show()                             -- slides it in
bar:IsShowing()                        -- true until it has slid out
bar:Hide()                             -- takes it off
```

Each setter returns `false` when it refused the value, with a warning in the F8 console: a
`location` that isn't a string, a `durationMs` that isn't a whole number above 0. `nil` (or
`NativeLocation.unset` in a table) gives a key back to its default. `bar:Show()` returns `false`
when `native-location` doesn't run; `bar:Hide()` returns nothing.

## Showing it

`bar:Show()` posts the message with the keys as they are. A bar that already shows slides out
first, so the new one slides in. A message can't change once posted: keys set while the
bar shows apply the next time it shows. `bar:IsShowing()` stays `true` while it slides out.

## Place names

The bar draws place names as pictures, not text, so a name is the texture's name. The names
are `TOWN_*` (`TOWN_VALENTINE`, `TOWN_SAINTDENIS`),
`SETTLEMENT_*`, `HOMESTEAD_*`, `HIDEOUT_*`, `LANDMARK_*`, `WATER_*`, `DISTRICT_*` and `STATE_*`.
`example-location` lists the ones it uses in `client/places.lua`.

## Who sets it

The last resource to set a key wins, and `Get` returns the key as it shows, whoever set it. When
a resource stops, the keys it set go back to their defaults, and the bar it showed comes off.
When native-location restarts, each resource's API gives it the keys that resource set again.

Nothing in native-location shows the bar: it shows only when a resource asks. For an example that
picks the place, the line and the moment, see [The Example's Rules](./rules).
