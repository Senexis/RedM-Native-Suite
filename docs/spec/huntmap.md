# native-huntmap

Status: **built** and tested in game: the in-game test set ran on 2026-11-29
([in-game-results.md](../notes/in-game-results.md)). What it showed is under
[In-game answers](#in-game-answers). Which way of putting the map away looks right (HM10-HM12)
and the game's own map (HM16) are still open in [testing/huntmap.md](../testing/huntmap.md).

`native-huntmap` shows the game's hand-drawn hunt map (`legendary_animal_map_flow`, from
[unbuilt-ui.md](../notes/unbuilt-ui.md)): the folded paper map Red Dead Online's naturalists take
out to see where the legendary animals roam. The core is UI only: one handle per marked area (zone)
with a key per datastore field, and an open that has the player take the map out. It knows nothing
of animals, unlocks or treasure. `example-huntmap` marks a treasure hunt, and the legendary animals
as Red Dead Online marks them.

The facts below come from the game's files and `legendary_animal_map` script; the in-game answers
at the end say what the test set showed.

## The game's UI

- The flow block `legendary_animal_map_flow` (file hash `0xC593B0CB`, the joaat of
  `MP_LEGENDARY_ANIMAL_MAP/LEGENDARY_ANIMAL_MAP_FLOW`) loads the scene
  `mp_legendary_animal_map/mp_legendary_animal_map`, the texture dictionary `Animal_Map_Dynamic`
  and the template `mp_legendary_animal_map/mp_animal_zone_template`. Its one entry point,
  `legendary_animal_map`, goes to the scene; Back leads to its exit.
- The scene (`MV_AnimalMap`, 1080 high) renders to the model `s_twofoldMap01x` through the render
  target `twofoldmap01x_ct` (a `uiRenderTargetModelBehavior`), so it shows on the paper map in
  the player's hands, not on screen.
- It draws `Animal_Map_Dynamic/ANIMAL_MAP` stretched as the background, and over it
  `CANVAS_Animal_Overlay` instances `mp_animal_zone_template` 28 times, as `IMG_Animal_Zone1` to
  `IMG_Animal_Zone28`, each at a fixed spot and bound by context to
  `ScriptDatastoreRoot.DynamicAnimalMap.Zone1` to `Zone28`.
- The zone template's file isn't in the game files we have. From the script, each zone reads two
  fields:

  | Field | Type | What the script writes |
  | --- | --- | --- |
  | `animalType` | hash | The drawing the zone shows, a pencil sketch of an animal; a hash per zone, two per animal. Likely a texture of `Animal_Map_Dynamic` (the instances are named `IMG_`), but no name we tried hashes to one. |
  | `isVisible` | bool | Whether the animal's unlock is unlocked. |

The zones' spots (`PosX`, `PosY`). In game, `PosX` runs from south to north on the drawn map and
`PosY` from west to east, so zone 1 (40, 25) is in far western New Austin, not the top left:

| Zone | Spot | Zone | Spot | Zone | Spot | Zone | Spot |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 40, 25 | 8 | 250, 245 | 15 | 375, 350 | 22 | 310, 555 |
| 2 | 120, 105 | 9 | 210, 305 | 16 | 405, 410 | 23 | 260, 575 |
| 3 | 40, 150 | 10 | 250, 405 | 17 | 410, 490 | 24 | 200, 465 |
| 4 | 125, 220 | 11 | 295, 265 | 18 | 410, 570 | 25 | 240, 520 |
| 5 | 105, 295 | 12 | 270, 330 | 19 | 340, 425 | 26 | 210, 555 |
| 6 | 180, 250 | 13 | 385, 285 | 20 | 350, 510 | 27 | 130, 490 |
| 7 | 155, 330 | 14 | 420, 330 | 21 | 300, 485 | 28 | 155, 540 |

## The game's script

`script_mp_rel/legendary_animal_map`:

1. Requests the flow block by the hash of `MP_LEGENDARY_ANIMAL_MAP/LEGENDARY_ANIMAL_MAP_FLOW`
   and waits up to 10 seconds for it.
2. Enters it at the entry `joaat("LEGENDARY_ANIMAL_MAP")` and creates the state machine of the same
   hash.
3. Adds the container `DynamicAnimalMap` with `Zone1` to `Zone28`, and writes each zone's
   `animalType` and `isVisible`. 14 animals, each with an unlock and two zones with a drawing of
   their own:

   | Animal | Zones | Animal | Zones |
   | --- | --- | --- | --- |
   | 1 | 1, 7 | 8 | 15, 18 |
   | 2 | 5, 23 | 9 | 13, 21 |
   | 3 | 6, 10 | 10 | 2, 19 |
   | 4 | 14, 24 | 11 | 4, 9 |
   | 5 | 26, 28 | 12 | 25, 27 |
   | 6 | 8, 22 | 13 | 3, 17 |
   | 7 | 16, 20 | 14 | 11, 12 |

   `isVisible` is `UNLOCK_IS_UNLOCKED` of the animal's unlock. The unlocks are hashes we can't
   name; the in-game answers say what some of the drawings show.
4. Starts `START_TASK_ITEM_INTERACTION(ped, DOCUMENT_MAP_ROLE_NATURALIST_LEGENDARY_ANIMAL,
   DOCUMENT_INSPECT@PAPER_W48-2_H32-2_FOLDVERTICALHORIZONTAL_INTRO, 1, 0, -1.0)`: the player takes
   out the folded map and unfolds it.
5. Waits while `IS_PED_RUNNING_TASK_ITEM_INTERACTION` is true; the player puts the map away with
   the interaction's Put Away prompt (F).
6. Cleans up: destroys the state machine, releases the flow block and removes the container.

## What we build

- **Zones** (`client/zones.lua`): 28 handles, ids 1 to 28. Keys:
  - `visible` writes `isVisible`; default `false`.
  - `animal` writes `animalType`, a hash or a name we hash; default each zone's hash from the
    script.

  The last resource to set a key wins; a resource that stops gives its keys back. The container is
  only written while the map is open, all at once when it opens, then one key per change.
- **The map** (`client/map.lua`): `Open` runs the script's steps 1 to 4 in a thread, then treats
  the map as shown once `IS_PED_RUNNING_TASK_ITEM_INTERACTION` turns true, and closed when it turns
  false again ("player"). It closes with "error" when the flow block doesn't load in 10 s, or the
  interaction doesn't start within `Config.showTimeoutMs`. `Close` and the interrupts put the map
  away with `ClearPedTasks(ped, true, false)`; `/native_huntmap close` switches to
  `ClearPedSecondaryTask` or `ClearPedTasksImmediately` until Senexis picks one (HM10-HM12).
  Cleanup is the script's step 6.
- **API** (`client/api.lua`): `NativeHuntMap.GetZone(i)` with `Set(table)`, `Set(key, value)`,
  `Set<Key>`, `Get`, `Get<Key>`, `Update`; `Open(options)`, `Close()`, `IsOpen()`,
  `AddEventHandler("start")`; `ZONE_COUNT`, `unset`. The API keeps the keys a resource set and
  sends them again when native-huntmap restarts. With a hard dependency (`dependency
  "native-huntmap"`, as the example has), the resource stops with native-huntmap and RedM doesn't
  start it again, so that only helps a resource without one.
- **Interrupts**: the `"menu"` preset with `carrying = false`, as native-translate has it for a
  paper in the player's hands.

## In-game answers

From the in-game set of 2026-11-29 (HM1-HM15, in daytime; HM3 skipped):

- The flow block loads, and the item interaction runs for a player who doesn't own the
  naturalist's map. The player takes out a folded paper map ("Overland Guide and Trail Map for the
  United States") and unfolds it in both hands, in first person, filling the screen. The prompts
  at the bottom right are Zoom (mouse), Put Away (F) and the title Legendary Animal Map. The radar
  stays at the bottom left.
- A marked area is a pencil sketch of an animal (wolf, moose, elk, bison, fox, panther,
  alligator, bear, ram, beaver and others), with no circle and no shading. With every zone
  visible, every area shows a drawing.
- The spots read with `PosX` from south to north on the drawn map and `PosY` from west to east.
  Zone 1 (40, 25) is in far western New Austin, zone 7 (155, 330) near Blackwater, zone 23
  (260, 575) in Lemoyne, zones 26 and 28 in the bayou.
- What the drawings show, by animal: 1, a cougar near Blackwater (zone 7) and a boar-like head in
  western New Austin (zone 1); 2, a boar near Blackwater and an ox-like animal in Lemoyne; 3, two
  elk, a head in West Elizabeth and a full body in the Heartlands; 5, alligators in the bayou;
  14, two bears, in Big Valley and near Valentine.
- `animalType` takes any zone's hash: zone 7 with zone 1's hash shows zone 1's drawing at zone
  7's spot. Three zones given one hash show the same drawing (rams, beavers).
- A change shows at once while the map is open, without putting it away. The F8 console works with
  the map out.
- F (Put Away) ends the interaction, `IS_PED_RUNNING_TASK_ITEM_INTERACTION` turns false and the
  map closes with `player`.
- `ClearPedTasks`, `ClearPedSecondaryTask` and `ClearPedTasksImmediately` each put the map away
  within about 250 ms of `Close`, with `script`. The F8 console covered the first moment, so
  whether it folds or drops wasn't seen. Typed in the chat (round 3, HM10), `ClearPedTasks` shows
  one black frame (the map's close camera cut), then the player stands with no map about 300 ms
  later, with no fold seen in frames 300 ms apart: it looks like a drop. The other two weren't
  looked at that way.
- Damage puts the map away with `damage`, and the top left says "You can't use this while taking
  damage." Water wasn't tried.
- Restarting native-huntmap stops example-huntmap (a hard dependency), and RedM doesn't start it
  again. Started again, the example opens a blank map, as it starts with nothing unlocked. So the
  `start` re-give doesn't happen for a resource with a hard dependency.
- Restarting the resource that opened the map puts it away with `stop`.

## Still open

- Which way of putting the map away looks right (HM10-HM12). It becomes the only one, and
  `/native_huntmap close` goes.
- Whether the game's own naturalist map still works next to native-huntmap, and what it marks
  (HM16). Needs the role and its map, by hand.
- Animals 1 and 2 each show two species, where 3 and 14 show one each. The zone pairs and the
  hashes are the script's as we read them, and the core, the example and this spec agree. Either a
  legendary animal's unlock covers two species, or the pairs are off; the game's own map (HM16)
  would tell.
