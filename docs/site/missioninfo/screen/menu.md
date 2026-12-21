# The Mission Menu

The mission info screen's menu sits at the left of the screen: a header with the mission's name, a line under it, the mission's picture (432 by 242 points),
a description, the player count, and a footer. Each property is a key of the screen's handle:

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `title` | The header | A string or a [text value](/lib/building/texts) | `""` |
| `subtitle` | The line under the header, such as the mission's type | A string or a text value | `""` |
| `image` | The picture | `{ dict, texture }` or `{ dict = ..., texture = ... }` | none |
| `description` | What the mission is about, shrunk to fit when long | A string or a text value | `""` |
| `players` | The player count line | A string or a text value | `""` |
| `footer` | The line at the bottom | A string or a text value | `""` |
| `menuVisible` | Whether the menu shows | `true` or `false` | `true` |
| `readyVisible` | Whether the **Ready Up** prompt shows (see [The prompts](#the-prompts)) | `true` or `false` | `false` |
| `readyEnabled` | Whether it can be pressed; `false` grays it | `true` or `false` | `false` |
| `readyText` | Its text: set it, as it has none of its own | A string or a text value | `""` |
| `profileVisible` | Whether the profile prompt, **View Profile**, shows | `true` or `false` | `false` |

```lua
local screen = NativeMissionInfo.GetScreen()

screen:SetTitle("The Widow's Ledger")          -- Set<Key>(value)
screen:Set("players", "1-4 Players")           -- Set(key, value)
screen:Set({ subtitle = "MISSION" })           -- Set(table)
screen:Update({ footer = "Rhodes" })           -- Update(table)
screen:Get("title")                            -- Get(key)
screen:GetImage()                              -- Get<Key>()
```

Each setter returns `false` when it refused the value, with a warning in the F8 console. `nil`
(or `NativeMissionInfo.unset` in a table) gives a key back to its default. Keys change on screen
as soon as they're set, and they stay while the screen is closed, so set them before you open it.

The texts are plain: color markup such as `~COLOR_RED~` shows as text, and the text stops at the
next `~`. The timers' labels on the [lobby panel](/missioninfo/screen/lobby) are plain too.

## The picture

A map card works here, such as
`{ "map_card_story_clay2_rhodes", "image" }`, and the picture can swap while the screen shows. The
screen waits for the dictionary to load before it shows the picture: `Open` waits up
to `imageWaitMs` for it, and a picture that loads later shows then. A dictionary that doesn't
exist blanks the picture, with a warning in the F8 console. A texture name the dictionary doesn't
have leaves the old picture in place, with no warning, so check the name.

The picture always fills the box: a small texture, such as an 80 by 80 icon, is stretched to
432 by 242. The game's picture widget has no setting to draw it at its own size, so use a
picture of that shape.

## The prompts

The screen's files have two prompts, **Ready Up** and **View Profile**, but the game launches
this screen without input, so they never show or fire; that is also why the player keeps their
controls. The core draws them itself as ordinary prompts at the bottom right, in the same prompt group as the game's mission options,
under the mission's `title`. `readyVisible`, `readyEnabled` and `readyText` drive **Ready Up**, and
`profileVisible` the profile prompt, whose text is the game's **View Profile**.

| Prompt | Control | Event |
| --- | --- | --- |
| **Ready Up** | `INPUT_GAME_MENU_ACCEPT` (`readyControl`) | `readyUp` |
| **View Profile** | `INPUT_GAME_MENU_OPTION` (`profileControl`) | `profile` |

A press sends the event to the
resource that opened the screen; the screen changes nothing itself.

## Opening and closing

```lua
CreateThread(function()
    local ok, reason = NativeMissionInfo.Open()   -- or screen:Open()
end)

NativeMissionInfo.Close()                         -- closes the screen you opened
NativeMissionInfo.IsOpen()                        -- whoever opened it
```

`Open` fails with `"open"` while the screen is open, `"busy"` when the game can't launch it,
`"disabled"` while the suite's UIs are off, `"stopped"` when `native-missioninfo` isn't running,
or an interrupt's reason. `Open({ interrupts = ... })` changes the interrupts for that open (`false`
turns every check off). **Back** closes the screen at once (unless `closeOnBack` is off), and so do
the suite's interrupts: mounting a horse or a vehicle, aiming or firing a weapon, damage, and the
rest of the `"menu"` preset. The pause menu hides the screen, and it shows again once the pause
menu closes. One resource opens it at a time, and only that resource gets its events and can close
it.

## Who sets it

The last resource to set a key wins, and `Get` returns the key as it shows, whoever set it. When
a resource stops, the keys it set go back to their defaults, and the screen it opened closes.
When native-missioninfo restarts, each resource's API gives it the keys that resource set again.
