# Debugging

## Debug mode

`setr native_honor_debug 1` warns in the F8 console when a level isn't a whole number from 1 to
16. `NativeHonor.SetLevel` returns `false` for one either way.

## The state command

`/native_honor state` prints the level, the resource that set it, whether the bar is up, and each
resource's shows with the time they have left.

## Common problems

| You see | It means |
| --- | --- |
| The bar doesn't show | The level didn't change (setting the level it has shows nothing), the call had `show = false`, or the call was refused. Use `NativeHonor.Show` to show it. The bar also hides with the rest of the HUD, such as in menus and cutscenes. |
| The bar stays up | A resource holds it with `NativeHonor.Show()` and never hid it. `/native_honor state` names it. |
| The level went back to the middle | The resource that set it stopped, which clears it. |
| `NativeHonor.Hide()` doesn't hide the bar | Another resource holds it, or the show came from the server API (`ShowFor`): that is kept under the server-side resource's name, so end it with `HideFor`. |
