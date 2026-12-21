# The Example's Hunts

`example-huntmap` decides what the map marks, in `client/hunts.lua`. `native-huntmap` only shows
the areas.

## Legendary animals

The example marks both zones of an animal once the player has its unlock. It keeps the unlocks in
a list that `/huntmap animal <1-14>` and `/huntmap all` fill:

| Animal | Zones | Animal | Zones |
| --- | --- | --- | --- |
| 1 | 1, 7 | 8 | 15, 18 |
| 2 | 5, 23 | 9 | 13, 21 |
| 3 | 6, 10 | 10 | 2, 19 |
| 4 | 14, 24 | 11 | 4, 9 |
| 5 | 26, 28 | 12 | 25, 27 |
| 6 | 8, 22 | 13 | 3, 17 |
| 7 | 16, 20 | 14 | 11, 12 |

The animal numbers don't name the drawings. Animal 3 draws two elk
(West Elizabeth and the Heartlands), 5 draws two alligators in the bayou and 14 two bears (Big Valley
and near Valentine). Animal 1 shows a cougar near Blackwater and a boar-like head in western New
Austin, and animal 2 a boar near Blackwater and an ox-like animal in Lemoyne.

```lua
for animal, zones in ipairs(ANIMAL_ZONES) do
    if unlocked[animal] then
        NativeHuntMap.GetZone(zones[1]):SetVisible(true)
        NativeHuntMap.GetZone(zones[2]):SetVisible(true)
    end
end
```

## A treasure hunt

`/huntmap treasure` marks `treasureAreas` zones at random (3 by default) and draws them all with
the first one's drawing, so the map reads as a set of places to look, one of them the right one.
It sets the unlocked animals aside while it runs; `/huntmap animal` or `/huntmap all` brings them
back.

![The Legendary Animal Map held open, with three areas in Ambarino, Lemoyne and New Austin all drawn with the same animal sketch](/screenshots/huntmap/treasure.webp)

## Swapping a drawing

`/huntmap swap <zone> <from>` marks a zone and draws it with another zone's own drawing. It shows
that each zone takes any drawing, so a server can put the animal it wants where it wants.

## Clearing

`/huntmap clear` forgets the unlocks and the hunt, and gives every zone back its own drawing.

## Notices

Each command tells the player what changed at the top left, as `notice.*` in
`locales/en.lua`. Turn them off with `notify = false` in `config.lua`.
