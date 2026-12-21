# The Camera Display

The camera display is the lines the HUD shows at the top of the screen while the player holds a
camera: the camera roll line, and four photo mode lines under it, in the game's photo mode text
style. `NativeCamera.GetDisplay()` gives its one handle.

![The camera display: the roll line 3 / 30 over the lines Filter: Noir and Intensity: 80%](/screenshots/camera/display.webp)

```lua
local display = NativeCamera.GetDisplay()
display:Set({ roll = "12 / 30", label1 = "Filter: Noir" })
display:SetVisible(true)
```

## The keys

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the display shows | `true` or `false` | `false` |
| `roll` | The camera roll line at the top | A string, a number or a [text value](/lib/building/texts) | Blank |
| `label1` to `label4` | The four photo mode lines under it | A string, a number or a text value | Blank |

Every key has its setter and getter (`display:SetRoll(...)`, `display:GetRoll()`).
`display:Set(key, value)`, `display:Set({ ... })` and `display:Update({ ... })` set any of them,
and `NativeCamera.unset` clears one in a patch. `nil` gives a key back to its default. The last
resource to set a key wins; when it stops, the key goes back to its default. A blank line is
written as the game writes it, a space.

A call returns `false` and warns in the F8 console when the key isn't one of the table above or the
value is the wrong kind (`visible` takes a boolean, the lines a text). Keys set while
`native-camera` isn't started are kept and given to it when it starts.

## The HUD

`visible` turns on the HUD context `Config.hudContext` sets (`HUD_CTX_PLAYER_CAMERA_MODE` by default),
which shows the display's lines and hides most of the rest of the HUD: the radar
fades, the reticle, money, honor, wanted panel and feeds go. `Config.hudContext` changes the context
([Configuration](/camera/reference/configuration)).
