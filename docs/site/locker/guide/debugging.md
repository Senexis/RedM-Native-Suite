# Debugging

## Debug mode

`setr native_locker_debug 1`, or `NativeLocker.SetDebug(true)` from your resource,
warns about things that work but are probably not meant: a weapon the locker leaves out (not a
gun or a bow, an unknown name, an id another weapon has), an equipped weapon whose slot another
already holds (the locker moves it, and says where), a focused weapon with no footer on the All
tab (the game draws the footer's divider over nothing; give it a `footer`), and calls on a locker
your resource didn't open.

## The state command

`/native_locker state` prints which resource opened the locker (or the server), its tab,
whether the off-hand holster and the horse are on, whether a move waits on the server, and every
weapon with where it is.

## Common problems

| You see | It means |
| --- | --- |
| `Open` returns `"open"` | A locker is already open. |
| `Open` returns `"busy"` | The locker app already runs, or the game didn't allow it. |
| `Open` returns `"noDefinition"` | `Open` got no definition table (the server's `OpenFor` warns instead). |
| `Open` returns `"error"` | The locker's data couldn't be written; the F8 console has the error. |
| `Open` returns `"disabled"` | A resource turned the suite's UIs off. |
| `Open` returns `"canceled"` | A `before` handler of the `open` event stopped it. |
| `Open` returns `"notRunning"` | native-locker isn't started. |
| `Open` returns an interrupt's name, such as `"combat"` | The player's state keeps the locker from opening. See [Configuration](/locker/reference/configuration). |
| A weapon is missing | It isn't a gun or a bow (the locker shows only those), or its name is wrong. Turn on debug mode. |
| No Equip Off-Hand Sidearm prompt | The off-hand holster is off (`offhand = false`), or the player has fewer than two one-handed guns. |
| A divider over an empty footer on the All tab | The focused weapon has no `footer`; the All tab has no count of the game's. |
| Nothing happens on a move | No handler moved the weapons (`ApplyMoves`, or `ApplyMovesFor` on the server), or a handler refused it (its reason shows in the footer). |
