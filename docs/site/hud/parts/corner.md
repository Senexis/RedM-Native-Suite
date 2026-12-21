# Corner Lines

Two lines in the top right corner of the screen, each a small label and a big value beside it.

![The corner lines: You 3 and Rival 1](/screenshots/hud/side-scores.webp)

```lua
corner = {
    { label = "You", value = 3 },
    { label = "Rival", value = 1 },
}
```

| Key | Type | Meaning |
| --- | --- | --- |
| `label` | text | The small text on the left. |
| `value` | text | The big text on the right. A number shows as a number. |

Texts are plain strings, numbers, or a game text from `NativeHud.GetGameText(key)`. A line left
out, or set to `false`, is empty, and `corner = false` in `hud:Update` empties both. There are only
two lines; a third is left out with a warning in debug mode.

`hud:SetCorner(index, line)` merges keys into one line, so a score changes without repeating its
label:

```lua
hud:SetCorner(1, { value = 4 })
hud:SetCorner(2, false) -- empty the second line
```

## Without a layout

The corner isn't part of the central block, so every layout can show it, and a HUD can show only
the corner: leave `layout` out.

```lua
local hud = NativeHud.Show({
    corner = {
        { label = "You", value = 0 },
        { label = "Rival", value = 0 },
    },
})
```

`hud:SetLayout(layout)` adds the central block later, and `hud:SetLayout(false)` takes it away
while the corner stays. A HUD without a layout is still the one HUD on screen, so it replaces
another resource's HUD the same way (see [Who Owns the HUD](/hud/parts/ownership)).

The game hides the corner where it hides other HUD parts. It shows while the
[HUD context](/hud/reference/configuration) is on, which the HUD keeps on while any HUD shows.
