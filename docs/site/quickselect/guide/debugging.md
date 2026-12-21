# Debugging

## Warnings

A call that isn't valid prints a warning in the F8 console that says what is wrong and what was
done about it:

| Warning | It means |
| --- | --- |
| An item wheel item is an item name or hash, with a count of 0 or more | `SetItem` was given something else; nothing changed. |
| SetHorseInfo needs the horse's entity | The horse was not an entity handle. |
| The tackle is "bait", "lure" or nil | `SetTackle` was given something else. |
| Set has no such key | `Set` or `Update` was given a key other than `tackle`, `blocked`, `putAway`, `horsePanel` or `items`. |
| The wheels have no event by this name | `AddEventHandler` was given an unknown event. |
| Only "putAway" has a "before" phase | The other events happen in the game first, so there is nothing to cancel. |

## Debug mode

`setr native_quickselect_debug 1` (or `NativeQuickSelect.SetDebug(true)` from your resource) also
warns when the game didn't take an item into the inventory, and when a `"before"` handler is slow.

## Tracing

`setr native_quickselect_trace 1` prints when the wheel opens and closes, why it closed, and every
UI event the wheels send.

## Common problems

| You see | It means |
| --- | --- |
| Your item isn't in the item wheel | Its count is 0, or the game didn't take it (debug mode says so). Items the game can't put in the satchel don't show. |
| The wheel closes as soon as it opens | A resource blocks the wheels (`IsBlocked`), the suite's UIs are off, or an [interrupt](/lib/guide/interrupts) set to `true` or `"open"` holds. |
| `select` comes with a hash, not your name | The item isn't yours: another resource set it last, or the player had it from the game. |
| Every fishing wheel slot reads "Empty" | The player has no fishing tackle in the game inventory. `SetTackle` only marks a slot; put tackle there with `SetItem`, such as `UPGRADE_FSH_BAIT_WORM` (see [Tackle](/quickselect/wheels/fishing#tackle)). |
| The horse panel is empty | `SetHorsePanel(false)` left it to another resource, no horse is close, or it is a mule or donkey. The name, coat and handling show only after `SetHorseInfo`. |
