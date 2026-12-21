# Debugging

## Warnings

A key the shelves can't show is refused: the setter returns `false` and `AddItem` returns `nil`,
with a warning in the F8 console that names the key and what it takes.

## Debug mode

`setr native_shelf_debug 1`, or `NativeShelf.SetDebug(true)`, warns about handlers that hold up
the game longer than `NativeLib.SetSlowWarningMs`.

## Tracing

`setr native_shelf_trace 1` prints every key and mode set and every shelf event.

## The state command

`/native_shelf state` prints the store mode and who set it, and each good with the price and
flags it answers with and the resource that added it.

## Common problems

| You see | It means |
| --- | --- |
| A good shows no prompt | No resource added its item, or the name is not the good's item (see the event's `item` for the item the shelf asks about). |
| The shelves are empty | The store's entity sets are off. `native-shelf` doesn't turn them on; turn them on as the example does. |
| Buy is dimmed though `buyEnabled` is on | The player can't afford the good: the game checks the price against the player's money. |
| A change shows only on the next look | Each good's answer is kept; `native-shelf` asks every good again after a change, which takes a frame. |
| Buy shows "Claim" | The good's price is 0. |
