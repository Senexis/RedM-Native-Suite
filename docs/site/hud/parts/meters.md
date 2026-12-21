# Meters & Avatars

A meter is a ring with an icon inside; an avatar is the icon alone, for players.

![Six player avatars around the timer, two of them crossed out, with a blue meter showing a house icon and a red meter showing the text 2 next to the timer](/screenshots/hud/timerAvatars.webp)

*The `timerAvatars` layout: avatars 5 and 6 have `overlay = true`, meter 2 has `text = "2"` and no icon.*

```lua
meters = {
    [1] = { value = 0.75, color = "COLOR_YELLOW", icon = { "blips_mp", "BLIP_MP_BASE" }, text = "3" },
}
avatars = {
    [1] = { icon = { "generic_textures", "TEMP_PEDSHOT" }, overlay = true },
}
```

| Key | Meters | Avatars | Meaning |
| --- | --- | --- | --- |
| `value` | yes | | ring fill 0-1; without it, no ring |
| `color` | yes | | ring color |
| `thirds` | yes | | splits the ring into thirds |
| `dimmed` | yes | | the whole meter faded |
| `pulse` | yes | | see `hud:Pulse(index)` |
| `icon` | yes | yes | `{ dictionary, texture }` |
| `iconColor` | yes | yes | icon tint |
| `iconDimmed` | yes | yes | the icon faded |
| `iconBackground` | yes | yes | a disc behind the icon (the widget's black 70% circle, which hardly shows on the dark HUD) |
| `alternateIcon` | yes | yes | `{ dictionary, texture }` the icon swaps with |
| `alternateIconColor` | yes | yes | its tint |
| `overlay` | yes | yes | `true` crosses the icon out with the game's cross; `{ dictionary, texture }` draws another |
| `overlayColor` | yes | yes | its tint (the meter's color by default) |
| `text` | yes | yes | a short text in the icon's place; it shows only when there is no `icon` or `alternateIcon`, since the two overlap |
| `blink` | yes | yes | blinks while true |

`hud:SetMeter(index, keys)` and `hud:SetAvatar(index, keys)` merge keys into one; `false` hides
it, and `meters = false` or `avatars = false` in `hud:Update` hides them all. An index past the
layout's count is left out (with a warning in debug mode). `hud:Pulse(index)` plays a meter's pulse
once and returns `false` for a meter that isn't set. Icon texture dictionaries load before they
show; an icon whose dictionary doesn't exist stays empty. `value` is clamped to 0-1.

