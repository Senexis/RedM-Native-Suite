# The Example's Rules

`example-location` shows the bar by rules of its own. Everything here is the
example's; native-location only shows what the example sets. Copy what your server needs.

## The name

The example names the place with the first of:

1. A **forced name** a script sets
   (`ExampleLocation.SetNameOverride("TOWN_BLACKWATER")`).
2. A **landmark** the player stands at, such as Mount Hagen or Fort Brennand: an ellipse around its center, from
   `client/places.lua`.
3. The **region** the player is in, from the volumes in `client/regions.lua`, such as
   Valentine, Flatneck Station or Hanging Dog Ranch. A town or settlement names the place only in
   its built-up part; Sisika Penitentiary names all of its island. Pronghorn Ranch, Shepherd's
   Rise and Beecher's Hope are not named unless `showEpilogueNames` is on.
4. The **water**, when nothing above names the place, or first while the player fishes: Flat
   Iron Lake, Dakota River. Long rivers take the district's name: the Kamassa River in Roanoke
   Ridge, Bluewater Marsh or Bayou Nwa.
5. The **district**: Heartlands, Big Valley.
6. The **state**, when the bar warns on the way into another state.

When nothing names the place, the bar shows Grizzlies (`DISTRICT_GRIZZLIES`).

## The line under it

The line is the first of:

![The location bar: Valentine over The Heartlands, NH, a divider and Wanted Dead or Alive in red](/screenshots/location/banner-wanted.webp)

1. The **kind of water** (Lake, River or Swamp), while the water names the place for fishing.
2. A **law warning**, unless the bar showed one last: **Wanted Dead or Alive** in a district or
   state where the player is, **Restricted Area** in a restricted region, or **BOUNTY: $12.50**
   while the player has a bounty. Right after a warning slides out, the bar shows again with the
   time.
3. The **time and temperature**: `8:05 AM | 71 °F`, or `08:05 | 21 °C` with the 24-hour clock and
   Celsius. The units follow the player's [units settings](/lib/guide/settings), which follow the
   game's by default.

The law is your server's. The example keeps it in setters:

```lua
ExampleLocation.SetBounty(12.5)                         -- dollars; 0 clears it
ExampleLocation.SetDeadOrAlive("STATE_NEW_HANOVER", true) -- or a district: "HEARTLANDS"
ExampleLocation.SetRestricted("REGION_BLU_SISIKA", true)  -- or a district: "GUARMAD"
```

## When it shows

| When | What shows |
| --- | --- |
| The player reveals the HUD | The bar for where they stand. While the HUD stays revealed it shows again each time it slides out; when the HUD hides again, it comes off. |
| On the way into a town or settlement's built-up part | The town's name, once until the player leaves the town. Not for Pronghorn Ranch, Beecher's Hope and Manicato. |
| On the way into another state while the bounty makes the player wanted | The state's name, with the bounty. The bounty makes the player wanted from the threshold for wanted level 1 (`GetWantedLevelThreshold(1)`, in cents). |
| On the way into a restricted district | The district's name, with Restricted Area. |
| After a warning | The bar again, with the time. |

Nothing shows while the screen is faded out, the pause menu is open or the player is dead.

## How the example finds the place

| Part | How |
| --- | --- |
| Regions | `client/regions.lua`: every region's type and volumes (one cylinder or box, or several), each in the form the example reads them. `tools/gen_regions.lua` writes it. The example builds the volumes when it starts and deletes them when it stops. |
| Landmarks, names | `client/places.lua`: tables by region, landmark, water zone, district and state. |
| Districts, water | `GetMapZoneAtCoords(x, y, z, 10)` and `_GET_WATER_MAP_ZONE_AT_COORDS` (0x5BA7A68A346A5A91, by hash: RedM has no name for it). |
| Revealing the HUD | `_GET_HUD_VISIBILITY_SLOT_STATE(6)` (0x7EC0D68233E391AC, by hash), the location bar's HUD slot: `1` when revealed, `2` when hidden again. |
| Fishing | The player holds a fishing rod. |
