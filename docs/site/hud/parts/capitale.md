# Capitale Counter

The game's capitale icon with a text beside it, from the generic multiplayer HUD. The icon is the
game's own and can't change; the text can be anything, such as "3/10".

![The capitale counter: the capitale icon with the text 5/10](/screenshots/hud/capitale.webp)

```lua
local hud = NativeHud.Show({
    capitale = { text = "3/10" },
})

hud:SetCapitale("4/10")
hud:SetCapitale(nil) -- take the counter off
```

| Key | Type | Meaning |
| --- | --- | --- |
| `text` | text | The text beside the icon. A number shows as a number. |

The part also takes the text alone, `capitale = "3/10"`. Texts are plain strings, numbers, or a
game text from `NativeHud.GetGameText(key)`. `false`, or `hud:SetCapitale(nil)`, takes the counter
off.

`native-hud` writes the text only. Count the capitale, and pick what the text says, in your own
resource:

```lua
local held, limit = 3, 10
hud:SetCapitale(("%d/%d"):format(held, limit))
```

## Without a layout

The counter isn't part of the central block, so every layout can show it, and a HUD can show only
the counter: leave `layout` out. Like every part it belongs to the one HUD on screen, so another
resource's HUD replaces it (see [Who Owns the HUD](/hud/parts/ownership)).

The counter shows while its HUD context, `Config.capitaleContext`, is on (see
[Configuration](/hud/reference/configuration)). The HUD turns that context on while the part is
set and off when it goes. The game hides the counter where it hides other HUD parts.
