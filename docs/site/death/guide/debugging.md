# Debugging

## Debug mode

`setr native_death_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, or a value of the wrong kind) always
warns in the F8 console, naming your resource.

## Tracing

`setr native_death_trace 1` prints every key a resource sets, with its handle, value and
resource, each prompt used, and which name of the flow block loaded.

## The state command

`/native_death` prints whether the screen's flow block loaded (and by which name), then every
key of the screen and the prompts, and the resource that set each one.

## Common problems

| You see | It means |
| --- | --- |
| `screen:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| A warning that the flow block didn't load | The game wouldn't load the screen by either name; `NativeDeath.GetState()` says `"failed"`. Please report it. |
| The screen shows another text than you set | Another resource set the key after you: the last to set a key wins. `/native_death` names it. |
| A prompt shows but pressing does nothing | Nobody listens to its event, or the handler changes nothing. native-death never respawns by itself. |
| The screen's picture is stripes | No kill cam took a photo for it: the picture is only ever the kill cam's photo. Show the screen on `_CREATE_KILL_CAM`, as the example does. |
| The ink stays on screen after the screen went | The resource that played the ink (`MP_DeathInk_Color00`-`10`) didn't stop it: the ink stays until `AnimpostfxStop`, and nothing ends it with the kill cam. Stop it when your screen hides and when your resource stops, as the example does. |
| A divider under the prompts with nothing under it | That is the prompt group's title line. native-death only shows it while `promptTitle` has a text; set one, or leave it empty for no divider. |
| The player respawns before the prompt fills | Another resource respawns them, such as RedM's `spawnmanager`. Turn its auto spawn off. |
