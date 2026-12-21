# The Marked Areas

The map has 28 zones, each at a fixed spot of the drawing. A zone is a handle:

```lua
local zone = NativeHuntMap.GetZone(1) -- 1 to NativeHuntMap.ZONE_COUNT (28)
```

`GetZone` returns `nil` for any other index.

## Keys

| Key | Setter | Default | Meaning |
| --- | --- | --- | --- |
| `visible` | `SetVisible(boolean)` | `false` | Whether the area is marked on the map. |
| `animal` | `SetAnimal(hash \| name)` | the game's own drawing for the zone | The drawing the area shows: a hash, or a name that is hashed. |

Set one key, several, or patch them:

```lua
zone:Set("visible", true)
zone:Set({ visible = true, animal = NativeHuntMap.GetZone(2):GetAnimal() })
zone:Update({ animal = NativeHuntMap.unset }) -- back to the game's drawing
zone:SetVisible(false)
print(zone:GetAnimal())
```

Nil gives a key back to its default (`NativeHuntMap.unset` does the same in a patch). A setter
returns `false` when the key or value is refused (F8 says why). The last resource to set a key
wins, and when a resource stops, the keys it set go back to their defaults. The keys stay set while
the map is closed, and show when it opens; a change shows at once while it's open.

## The zones

The map has 14 animal drawings, each in two zones: a pencil sketch
of an animal, such as a wolf, an elk, a bear or an alligator, with no circle or shading around it.
Each zone has a default drawing of its own. The spots are where the map's scene
places each zone, in the scene's own units: the first number runs from south to north on the
drawn map, the second from west to east. Zone 1 is in far western New Austin, zone 7 near
Blackwater, zone 23 in Lemoyne.

![Pencil sketches of wolves, elk, a moose, a ram, bears, a bison, a beaver and a cougar over Ambarino, New Hanover and the Heartlands](/screenshots/huntmap/animals.webp)

| Zone | Animal | Spot | Zone | Animal | Spot |
| --- | --- | --- | --- | --- | --- |
| 1 | 1 | 40, 25 | 15 | 8 | 375, 350 |
| 2 | 10 | 120, 105 | 16 | 7 | 405, 410 |
| 3 | 13 | 40, 150 | 17 | 13 | 410, 490 |
| 4 | 11 | 125, 220 | 18 | 8 | 410, 570 |
| 5 | 2 | 105, 295 | 19 | 10 | 340, 425 |
| 6 | 3 | 180, 250 | 20 | 7 | 350, 510 |
| 7 | 1 | 155, 330 | 21 | 9 | 300, 485 |
| 8 | 6 | 250, 245 | 22 | 6 | 310, 555 |
| 9 | 11 | 210, 305 | 23 | 2 | 260, 575 |
| 10 | 3 | 250, 405 | 24 | 4 | 200, 465 |
| 11 | 14 | 295, 265 | 25 | 12 | 240, 520 |
| 12 | 14 | 270, 330 | 26 | 5 | 210, 555 |
| 13 | 9 | 385, 285 | 27 | 12 | 130, 490 |
| 14 | 4 | 420, 330 | 28 | 5 | 155, 540 |

A zone given another zone's hash shows that zone's drawing at its own spot. A hash that isn't
one of the game's drawings may show nothing.

## Opening the map

```lua
local ok, reason = NativeHuntMap.Open({
    interrupts = { combat = false }, -- optional: checks over the config, or false for none
    onClose = function(event) end,   -- { reason, shown }
})
```

`Open` returns `true`, or `false` and a reason: `"busy"` (a map is open already, whichever
resource opened it), `"disabled"` or an interrupt's reason (see below), and `"stopped"` when
`native-huntmap` doesn't run. `NativeHuntMap.IsOpen()` says whether a map is open.
`NativeHuntMap.Close()` puts away the map the calling resource opened, and returns `false` when
it has none open.

The player takes out the folded map and unfolds it in both hands, filling the screen. The prompts show at the bottom right: Zoom (the mouse)
and Put Away (F). The radar stays. The map is open as long as the player holds it. It closes
when:

| Reason | When |
| --- | --- |
| `"player"` | The player put the map away (Put Away, F). |
| `"script"` | The resource that opened it called `NativeHuntMap.Close()`. |
| `"error"` | The map's flow block didn't load, or the map didn't come out in time. |
| `"stop"` | native-huntmap or the resource that opened it stopped. |
| `"disabled"` | The map was turned off for the player. |
| an interrupt's reason | One of the [interrupts](/lib/guide/interrupts), such as `"damage"`: taking damage puts the map away, and the top left says "You can't use this while taking damage." |

`shown` says whether the map came out in the player's hands at all.
