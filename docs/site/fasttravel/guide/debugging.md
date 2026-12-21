# Debugging

## Warnings

A call that isn't valid prints a warning in the F8 console that says what is wrong and what was
done about it:

| Warning | It means |
| --- | --- |
| A fast travel destination must be a table | A list entry wasn't a table; it is left out. |
| A fast travel destination needs an id of its own (a string or an integer) | The destination had no id, or the same id as one before it; it is left out. |
| A fast travel destination needs a label | It is left out. |
| A fast travel destination's price must be a number of dollars, 0 or more | It is free. |
| A fast travel destination's position must be a vector3 | Events leave it out. |
| A fast travel region needs an id and a label | It is left out of the filter. |
| The fast travel menu needs an options table | `Open` didn't get a table; it answers `false, "options"`. |
| The fast travel menu has no event by this name | `AddEventHandler` was given an unknown event. |
| Only "select" has a "before" phase | The other events can't be canceled. |

## Debug mode

`setr native_fasttravel_debug 1` (or `NativeFastTravel.SetDebug(true)` from your resource) also
warns about keys the menu, an update or a destination doesn't take, about `Update`, `Close` and
refusals for a menu your resource didn't open, and about slow `"before"` handlers.

## Tracing

`setr native_fasttravel_trace 1` prints when the menu opens and closes, why it closed, and each
trip.

## The state command

`/native_fasttravel state` prints the open menu's owner, how many destinations it has and shows,
the region, the focused destination and the bounty.

## Common problems

| You see | It means |
| --- | --- |
| `Open` answers `"empty"` | No destination was valid: each needs an id and a label. |
| `Open` answers `"open"` | A menu is open already, maybe another resource's. |
| `Open` answers `"busy"` | The game didn't let the menu's UI app launch, such as while another UI app runs. |
| `Open` answers `"disabled"` | The suite's UIs are turned off. |
| `Open` answers an interrupt's reason, such as `"dead"` | An [interrupt](/lib/guide/interrupts) holds the menu back; change it with the `interrupts` option. |
| A destination is gray | It is `disabled`. The footer shows its reason. |
| Picking a destination closes the menu and nothing else | That is all the menu does: move the player from your `select` handler (see [Traveling](/fasttravel/menu/traveling)). |
