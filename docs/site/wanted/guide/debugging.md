# Debugging

## Debug mode

`setr native_wanted_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`, and about the warning's texts changed after the warning has shown
(it keeps the ones it showed; see [The texts](/wanted/display/warning#the-texts)). A refused
value (an unknown key, or a value of the wrong kind) always warns in the F8 console, naming your
resource.

## Tracing

`setr native_wanted_trace 1` prints every key a resource sets, with its handle, value and
resource, to the F8 console.

## The state command

`/native_wanted` prints every message's keys, the warning's and the bounty line's, and the
resource that set each one (`default` for a key nobody set).

## Common problems

| You see | It means |
| --- | --- |
| `message:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| Two messages flicker in turn | Two of them are visible at once. They take the same spot: show one at a time. |
| A message shows another text than you set | Another resource set the key after you: the last to set a key wins. `/native_wanted` names it. |
| The cooldown doesn't drain again | It was still on. Turn it off (`SetShortCooldown(false)`) before the next show. |
| Nothing shows | The game hides the panel with the rest of the HUD: under the pause menu, in the idle camera, in a cutscene or with the HUD turned off. |
| `~COLOR_RED~` shows as text | The title and lines take no color markup. Use `color` for the title. |
| The warning keeps HUNTED and Bounty Hunters | Probably: it had already shown this session before you set its texts (not yet checked in game). See [The texts](/wanted/display/warning#the-texts). |
| The warning keeps your texts after you clear them or your resource stops | Probably the same: it is thought to keep the texts it first showed until the player rejoins (not yet checked in game). |
| A long title or line is cut off at both ends | It's too long for the panel, which clips it. |
