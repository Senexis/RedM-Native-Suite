# Events

Listen with `NativePlaystyle.AddEventHandler(name, handler)`, which returns a function that stops
listening.

| Event | Fields | When |
| --- | --- | --- |
| `start` | none | native-playstyle started again. Your API has given it the icon's keys first. |

The icon has no player actions, so it sends no other events. The playstyle's own changes are the
example's: see [Switching](/playstyle/playstyle/switching#following-changes).
