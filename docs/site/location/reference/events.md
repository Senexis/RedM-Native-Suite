# Events

Listen with `NativeLocation.AddEventHandler(name, handler)`, which returns a function that stops
listening.

| Event | Fields | When |
| --- | --- | --- |
| `start` | none | native-location started again. Your API has given it the bar's keys first. |

The bar has no player actions, so it sends no other events.
