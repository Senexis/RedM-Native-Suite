# Events

Listen with `NativeFishing.AddEventHandler(name, handler)`, which returns a function that stops
listening.

| Event | Fields | When |
| --- | --- | --- |
| `start` | none | native-fishing started again. Your API has given it the keys you set first, and shown the card again if you showed it. |

The card has no player actions, so it sends no other events.
