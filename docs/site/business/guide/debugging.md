# Debugging

## Warnings

A definition that isn't a table, or has no known business, prints a warning in the F8 console,
and `NativeBusiness.Show` returns `nil`. A menu definition that isn't a table prints one too, and
`NativeBusiness.OpenTrader` returns `nil, "bad menu"`. A trader menu that the game won't launch
prints a warning with the game's answer, and `OpenTrader` returns `nil` and `"busy"` or `"error"`.

## Debug mode

`setr native_business_debug 1` also warns about things that work but are probably not meant: keys
a business doesn't take, values it can't show (a threshold other than 25 or 50, an unknown flavor
or stew quality), a bar that isn't a table, and calls on a board that was hidden or replaced. The
trader menu's keys get the same checks (an unknown key, an unknown wagon, a part that isn't a
table, a value of the wrong kind), and calls on a menu that closed are warned about. Those keys
are left out; the rest shows.

## Tracing

`setr native_business_trace 1` prints each HUD context the boards turn on or off, the trader menu
opening and closing (with the reason), each prompt used, and any event the menu sends that has
no meaning yet, by its hash.

## The state command

`/native_business state` prints which resource owns the board on screen, its business, the HUD
context and every key it holds, then the open trader menu's owner, whether it shows, the focused
row, the delivery distance and the close reason.

## Common problems

| You see | It means |
| --- | --- |
| Nothing shows | Another resource showed a board after yours, or the game hides the HUD right now. `/native_business state` says who owns it. |
| The trader's bars don't show | It is a `stewPot` board: the stew pot is the trader panel's status line alone. |
| A divider doesn't show | Only `25` and `50` place one. Debug mode warns about other values. |
| The flavor's name doesn't show | `flavoring` is set: its time bar shows in the name's place until you set `flavoring = false`. |
| The trader menu doesn't open | Its second answer says why: `"busy"` (a trader menu or the game's own is open), `"disabled"` (a resource turned the suite's UIs off), an interrupt's name such as `"mounted"`, `"error"` (see the F8 warning), `"bad menu"` (the definition isn't a table) or `"stopped"` (`native-business` isn't started). |
| A prompt does nothing | The menu only tells you: answer it in `onAction` and update the menu. A prompt is off while its row's key, `leader` or `locked` turns it off. |
