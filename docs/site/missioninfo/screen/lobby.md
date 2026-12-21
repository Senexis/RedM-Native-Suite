# The Lobby Panel

The screen's panel at the right is the lobby's: the player's cash and gold, their weapon's ammo, a start timer, a lock timer, the team's
name and count, stacked at the top right. It's hidden by default; `sideVisible` shows it.

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `sideVisible` | Whether the panel shows | `true` or `false` | `false` |
| `walletVisible` | The player's cash and gold, as the game knows them | `true` or `false` | `false` |
| `ammoVisible` | The ammo line | `true` or `false` | `false` |
| `ammoClip` | The ammo in the clip: `0` shows a red 0, `-1` nothing | A whole number | `0` |
| `ammoReserve` | The ammo in reserve: `-1` or `-2` hides it | A whole number | `0` |
| `startTimerVisible` | Whether the start timer shows | `true` or `false` | `true` |
| `startTimerEnabled` | Whether it's lit; `false` grays it out | `true` or `false` | `false` |
| `startTimerText` | Its label | A string or a text value | The game's **Game Start** |
| `startTimerTime` | Its time | A string, such as `"0:30"` | `""` |
| `lockTimerVisible` | Whether the lock timer shows | `true` or `false` | `true` |
| `lockTimerEnabled` | Whether it's lit | `true` or `false` | `false` |
| `lockTimerText` | Its label | A string or a text value | The game's own label (`TEAMS_LOCK_TIMER`) |
| `lockTimerTime` | Its time | A string | `""` |
| `teamName` | The team's name | A string or a text value | `""` |
| `teamCount` | The team's count, such as `"2/4"` | A string or a text value | `""` |
| `queueVisible` | Whether the queue line shows (it doesn't, see below) | `true` or `false` | `false` |
| `queueText` | The queue line | A string or a text value | `""` |

The wallet shows what the game itself knows of the player's money; it has no key for an amount.
The ammo is drawn as the HUD draws it: the clip large, the reserve small and raised beside it.
A timer's time is a text you set, so a countdown is a key you set every second, as the example
does. A timer's label is plain text: color markup such as `~COLOR_RED~` shows as text, and a long
label is cut at the left.

::: warning The panel sits over the HUD's top right
The panel is drawn where the free-roam HUD shows the gold, the cash and the clock, and those show
through it. Keep the panel's lines few, or show it where the HUD's top right is empty.
:::

`lockTimerText` replaces the game's own text for the lock timer's label while it's set, so the
game's lobby shows it too. Clearing it, or your resource stopping, gives the game's text back.

The queue line doesn't show on this screen, so `queueVisible` and `queueText` have no visible
effect.
