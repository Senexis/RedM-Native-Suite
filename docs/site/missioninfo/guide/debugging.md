# Debugging

## Debug mode

`setr native_missioninfo_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, or a value of the wrong kind)
always warns in the F8 console, naming your resource.

## Tracing

`setr native_missioninfo_trace 1` prints every key a resource sets, every event the screen sends
and when it opens and closes, to the F8 console.

## The state command

`/native_missioninfo` prints whether the screen is open and which resource opened it, and every
key with the resource that set it.

## Common problems

| You see | It means |
| --- | --- |
| `Open` returns `false, "busy"` | Another UI app holds the screen, or the game can't launch it now. |
| `Open` returns `false, "disabled"` | The suite's UIs are turned off. |
| `Open` returns an interrupt's reason, such as `"mounted"` | An [interrupt](/lib/guide/interrupts) holds the screen back; pass `{ interrupts = ... }` to `Open` to change them. |
| `Open` returns `false, "stopped"` | `native-missioninfo` isn't running. |
| `Open` returns `false, "open"` | The screen is already open, maybe by another resource: `/native_missioninfo` names it. |
| `screen:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| The picture stays blank | Its texture dictionary doesn't exist (the F8 console warns) or hasn't loaded yet; it shows once it loads. |
| The old picture stays | The dictionary has no texture of that name. The game shows no warning for that. |
| `~COLOR_RED~` shows as text | The screen's texts are plain, with no color markup, the timers' labels too. |
| The gold, cash and clock show through the lobby panel | A known limitation: nothing hides the free-roam HUD's top right. See [The Lobby Panel](/missioninfo/screen/lobby). |
| A small picture fills the whole box | The game's picture widget stretches every texture to the box. |
| The queue line doesn't show | The game's screen can't show it. See [The Lobby Panel](/missioninfo/screen/lobby). |
| A prompt doesn't show | Set its key: `readyVisible` (and `readyText`) or `profileVisible`. See [The prompts](/missioninfo/screen/menu#the-prompts). |
| The screen closes when you mount or draw a gun | The `mounted` and `aiming` interrupts; `closed` names the one. |
| A key shows another value than you set | Another resource set it after you: the last to set a key wins. |
