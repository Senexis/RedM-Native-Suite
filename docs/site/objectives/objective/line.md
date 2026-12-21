# The Line

The line is the objective's text, at the bottom center of the screen. It fades in with the
game's objective sound each time it gets a new text (the sound plays at most once every five
seconds); [both can change](#sound-and-fade).

![The objective line Ride to Valentine, with Valentine highlighted and no step dots](/screenshots/objectives/line-text.webp)

```lua
local objective = NativeObjectives.Show({ text = "Ride to ~o~Valentine~s~" })
objective:SetText("Talk to the ~o~Sheriff~s~")
```

- A text is a string, a number, or a game text from `NativeObjectives.GetGameText(key)`. A
  resource that loads `@native-lib/client/init.lua` can also pass its own translated texts with
  `NativeLib.Text.GetText(key)`.
- The game's color codes work: `~o~` (orange), `~COLOR_BLUE~`
  and the others, and `~s~` back to white.
- Setting the text the line already shows does nothing: no fade, no sound.
- An objective with [steps](./steps) that have texts shows the current step's text. Its own
  `text` stays over them until it is set to `nil`.

## Sound and fade

```lua
NativeObjectives.Show({ text = "Keep ~o~quiet~s~", sound = false, fastFade = true })
```

| Key | Default | What it does |
| --- | --- | --- |
| `sound` | `true` | `false` leaves the game's objective sound out. |
| `fastFade` | `false` | `true` fades the line in faster. |

Both change how the line posts, so a change with `objective:SetSound(value)` or
`objective:SetFastFade(value)` applies from the line's next text on.

## The pause menu's objective

::: warning Unverified
No UILOG native has been checked in game yet. That the pause menu's Log tab shows the cached
objective is inferred from the game's scripts and UI files, and the natives this key calls
may even be missing in your RedM build. Try it, and check `/native_objectives state` while
the line shows.
:::

```lua
NativeObjectives.Show({ text = "Ride to ~o~Valentine~s~", pauseMenu = true })
```

With `pauseMenu = true` (`false` by default) the line stores each text it posts as the pause
menu's cached objective, marked as shown on the feed. The cache is cleared when the objective is hidden, replaced, ends or
its resource stops, when its text is set to `nil`, and when `pauseMenu` is set back to `false`,
but only when this resource stored it: another resource's or the game's cached objective stays.

Change it with `objective:SetPauseMenu(value)`, `objective:Set("pauseMenu", value)` or
`objective:Update({ pauseMenu = value })`, and read it with `objective:GetPauseMenu()`. It
applies at once, not from the next text on. `/native_objectives state` prints the cached
objective.

## Timed lines

```lua
NativeObjectives.Show({
    text = "Reach the ~o~Camp~s~ before time runs out",
    durationMs = 60 * 1000,
    onExpire = function()
        TriggerServerEvent("job:late")
    end,
})
```

![The timed objective line Reach the Camp before time runs out, with Camp highlighted](/screenshots/objectives/line-timed.webp)

With `durationMs`, the line shows for that long from its latest text: a new text shows for the
full duration again. When it runs out the objective ends: its dots go, `onExpire` runs once, and
[`native-objectives:expired`](/objectives/reference/events) and `native-objectives:hidden` are
raised. The time keeps running while the game hides the HUD, as in the pause menu.

Without `durationMs`, the line shows until it is hidden. `objective:SetDurationMs(ms)` changes it
and posts the line again; `nil` or `false` shows the line until hidden, and a value that isn't a
number above 0 is refused (`false`). `onExpire` can be set with `objective:Set("onExpire", fn)`.
