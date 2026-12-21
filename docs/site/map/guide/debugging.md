# Debugging

## Warnings

A card or a zone that isn't valid prints a warning in the F8 console that says what is wrong and
what the map did about it:

| Warning | It means |
| --- | --- |
| A card needs a blip's handle | The card is left out. |
| A card needs a table | The card is left out. |
| A zone needs its name or hash, and a table | The zone entry is left out. |
| A card's type is "mission", "town", "job", "player" or "playlist" | It shows as a mission card. |
| The game has no card for this town | The `town` key is ignored; the card's own keys show. |
| ... has a key of the wrong type | That key is ignored; the rest of the card shows. |
| A card shows at most 2 stickers | The rest are left out. |
| A card's sticker isn't one of the game's stamps | That sticker is left out. |

## Debug mode

`setr native_map_debug 1` (or `NativeMap.SetDebug(true)` from your resource) also warns about
things that work but are probably not meant: keys the map doesn't know, a prompt or stickers on a
card that isn't a `"playlist"` card, another resource's card replacing yours on a blip, and a
picture whose dictionary doesn't exist or didn't load in time.

## Tracing

`setr native_map_trace 1` prints every event the map sends while it is open (what it is about and
its number), and when native-map writes a card, so you can follow what the cursor did.

## The state command

`/native_map state` prints how many cards and zones each resource has, and what the open map
shows: the hovered blip, whether its card is written and its panel open, and the zone, town and
district under the cursor.

## Common problems

| You see | It means |
| --- | --- |
| The card doesn't show on hover | Check that the blip still exists and that `SetCard` returned `true`: setting the card gives the blip the map card info the map needs to focus it. |
| The card shows without its picture | The dictionary doesn't exist or didn't load within `Config.imageWaitMs`; debug mode says which. |
| `Open` returns `false, "open"` | The map is already open. |
| `Open` returns `false, "busy"` | The game didn't launch the map, such as while another UI app is up. |
| `Open` returns an interrupt's name, such as `"dead"` | That [interrupt](/lib/guide/interrupts) holds. They are all off by default. |
| A tag doesn't show | The cursor is over a blip: the game draws the tag only over no blip. |
