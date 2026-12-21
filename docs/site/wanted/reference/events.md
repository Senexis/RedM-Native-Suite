# Events

Listen with `NativeWanted.AddEventHandler(name, handler)`, which returns a function that stops
listening.

| Event | Fields | When |
| --- | --- | --- |
| `start` | none | native-wanted started again. Your API has given it the keys you set first. |

The display has no player actions, so it sends no other events.
