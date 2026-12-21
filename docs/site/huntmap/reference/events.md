# Events

Listen with `NativeHuntMap.AddEventHandler(name, handler)`, which returns a function that stops
listening.

| Event | Fields | When |
| --- | --- | --- |
| `start` | none | native-huntmap started again. Your API has given it the keys you set first. |

With `dependency "native-huntmap"` in your manifest, your resource stops when native-huntmap
stops, and RedM doesn't start it again: start your resource again after native-huntmap, and it
sets its keys anew. `start` only reaches a resource without that line.

The map has no choices for the player, so it sends no other events. When the map is put away,
the `onClose` you passed to `NativeHuntMap.Open` gets `{ reason, shown }`: see
[Opening the map](/huntmap/display/zones#opening-the-map).
