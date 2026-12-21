# The Prompts

The death screen's prompts stack at the bottom right, top to bottom in this order:

| Prompt | Name | Control | Text | Mode |
| --- | --- | --- | --- | --- |
| Toggle Respawn | `"switchRespawn"` | `INPUT_MULTIPLAYER_DEAD_SWITCH_RESPAWN` | **Toggle Respawn** | `"press"` |
| Parley | `"parley"` | `INPUT_MULTIPLAYER_DEAD_PARLEY` | **Parley** | `"hold"`, `LONG_TIMED_EVENT` |
| Press Charges | `"pressCharges"` | `INPUT_MULTIPLAYER_DEAD_PRESS_CHARGES` | **Press Charges** | `"hold"`, `LONG_TIMED_EVENT` |
| Respawn | `"respawn"` | `INPUT_MULTIPLAYER_DEAD_RESPAWN` | **Respawn** | `"autoFill"`: fills by itself in 15 seconds, or held for 570 ms |
| Feud | `"feud"` | `INPUT_MULTIPLAYER_DEAD_FEUD` | **Feud** | `"hold"`, `LONG_TIMED_EVENT` |

![The death prompts Toggle Respawn, Parley, Press Charges, Respawn with its fill ring, and Feud, stacked at the bottom right](/screenshots/death/prompts.webp)

The screen's own file has no prompts: native-death adds them.
While a prompt shows, native-death sets the dead player's control context (`OnlineDeathCamera`)
every frame, since the `INPUT_MULTIPLAYER_DEAD_*` controls only work in it.
It loads the text blocks the default texts are in (`PLYST`, `GFMP`) when it starts.

The prompts can show a title under them, below a divider. It is empty by default, so no divider
shows. Set the screen's `promptTitle` to add one.

Each is a handle, `NativeDeath.GetPrompt(name)`, with these keys:

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the prompt shows | `true` or `false` | `false` |
| `enabled` | Whether it can be used; `false` grays it out | `true` or `false` | `true` |
| `text` | Its label | A string or a [text value](/lib/building/texts) | The game's, above |
| `control` | The control it shows and listens to | A control's name or hash | The game's, above |
| `mode` | A press, a hold, or a hold that also fills by itself | `"press"`, `"hold"` or `"autoFill"` | Above |
| `holdType` | How long a `"hold"` takes, by the game's timings | A name or hash, such as `"LONG_TIMED_EVENT"` | Above |
| `holdMs` | How long holding an `"autoFill"` prompt takes | Milliseconds, above 0 | `570` |
| `autoFillMs` | How long an `"autoFill"` prompt takes to fill by itself | Milliseconds, above 0 | `15000` |
| `screenWaitMs` | How long a prompt made visible while the screen hides waits for the screen | Milliseconds, `0` or more | `20000` |

```lua
local respawn = NativeDeath.GetPrompt("respawn")
respawn:Update({ autoFillMs = 10000, visible = true })
respawn:SetText("Respawn at Valentine")
```

Changing `control`, `mode`, `holdType`, `holdMs` or `autoFillMs` starts the prompt again, so an
`"autoFill"` prompt fills from empty. `text` and `enabled` change at once.

## When they show

The prompts come with the screen. A prompt whose `visible` turns `true`
while the screen's `visible` is `false` waits: it shows the moment the screen does, or after
`screenWaitMs` (20 seconds by default) if the screen never shows.
So you can make the prompts visible right when the player dies and show the screen once the
kill cam's picture is ready; the prompts show with it, and Respawn's 15 seconds count from
then. A prompt made visible while the screen shows, or with `screenWaitMs = 0`, shows at once,
and a prompt that shows stays when the screen hides.

With the default timings the player who touches nothing respawns 15 seconds after the screen
shows, or 570 ms into holding Respawn.

## Using a prompt

When the player presses a prompt, holds it until it fills, or an `"autoFill"` prompt fills by
itself, native-death sends the event named after the prompt (`"respawn"`, `"switchRespawn"`,
...) to every resource that listens, carrying the screen and the prompt:

```lua
NativeDeath.AddEventHandler("parley", function(event)
    event.prompt:SetVisible(false)
    event.screen:Update({ helpText = "You parleyed", helpTextVisible = true })
end)
```

The event changes nothing by itself: a prompt stays as it is until a handler changes it, and a
hold that was used can be held again. See [Events](/death/reference/events).

## Who sets it

As with [the screen](./screen#who-sets-it), the last resource to set a key wins and a stopped
resource's keys go back to their defaults, so prompts it showed go away.
