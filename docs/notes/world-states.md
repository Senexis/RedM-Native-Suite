# World states

How the world states example ([`[examples]/[shop]/example-world-states`](../../resources/%5Bexamples%5D/%5Bshop%5D/example-world-states/))
recreates the game's online world state script, what it covers, and what a resource can't do.

## Where the data comes from

The game's online script keeps the world in step with a set of world state flags. One function,
`UPDATE_WORLD_STATE`, walks every flag and loads or removes map pieces, swaps navmeshes, switches
interior entity sets, locks doors, places path blockers and so on. Senexis supplied decompiled
copies of that script and the short update script that owns the interior flags. Like the other
decompiled scripts, they are never committed.

A converter, kept in the project's shared files (`reference/world-states-converter/`, never
committed, as it reads the decompiled script), walked the function once for every flag and
combination of flags and recorded what each walk changes. Conditions that are not flags were
fixed to the online world:

| Condition | Taken as |
| --- | --- |
| Online session, free roam | Always true |
| A UGC (creator) session | Always false |
| Endless Summer active | False, so the Before Endless Summer pieces stay |
| "Is this map piece active" guards | True, so both the load and the remove run; the later one wins |
| Interior flag checks | The flags the same walk set before |

The walk splits into segments at the script's own `print` labels. A segment without a flag is one
of the online world's default pieces (`online_*` entries, on by default). A segment with one flag
is a toggle with its on and off effects. Segments whose flags rule each other out (an
`if ... elseif` chain, or flags that only make sense together) became one options entry:
Beecher's Hope's eleven stages, the shows, the Saint Denis vault, the jail cells (released,
unlocked, locked), Fort Wallace's doors, the Valentine bank with its saloon doors, the Saint Denis
docks with the Korrigan and the dock trains, and the event areas with the Fort Riggs hideout.

The script only reads its flags; another script sets them. When the game starts,
`net_main_offline` adds a list of initial world states (`ADD_INITIAL_WORLD_STATE`), which the
game applies before the update script first runs, and a few location scripts set their own
(the photographers' furniture, the Saint Denis and Van Horn boats). That is why the Valentine
saloon windows were off at first: their flag is on that list, not in the update script. Every
entry whose flag is on one of these lists is `default = true`; an options entry starts at the
option whose flags are all on, as `default = <index>` (Beecher's Hope at Shack, Event Areas at
Event Areas). The list also clears the lockdowns, the trashed Trelawny house and the Colter
school interior, which are off already. The Valentine bank windows are not on it, but stay on
by default as they were seen in game. Flags on the list that only story entries read stay off
in the online world, as the online script leaves them alone; eight more on it (the Lakay and
Blackwater MP flags among them) change nothing the update script does, so they have no entry.

The result is 367 entries in [`shared/world_states.lua`](../../resources/%5Bexamples%5D/%5Bshop%5D/example-world-states/shared/world_states.lua),
in the script's order, and 161 interior entity sets in [`shared/entity_sets.lua`](../../resources/%5Bexamples%5D/%5Bshop%5D/example-world-states/shared/entity_sets.lua).
Map piece names come from femga's RDR3 Discoveries where the name hashes back to the same value;
the rest stay as hashes.

## Story mode

Story mode has its own world state script (`script_rel/long_update.c`), with the same flags
and many of its own. A second converter step (`sp_translate.py`) turns that C into the Lua-like
text the converter reads, and the same walk records each flag. Story entries come after the
online ones in the table, have `story = true`, and change nothing while off, so they never undo
an online default. Flags both scripts have keep their online entry; `sp_defaults.py` gives those
entries a `storyDefault` and `endlessDefault` too (false, or their first option, when story mode
leaves them off), so they show in the story lists. Story mode's no-flag pieces
(615 map pieces, 122 interior flags, 84 navmeshes, 45 doors and more) are one entry, Story World
(`story_world`), which comes first in the table: it holds the off side of every flag, so the
entries for those flags have to win over it.

Story mode has two sets of defaults, both worked out by `sp_defaults.py`:

- **Story Start** (`storyDefault`): a new game. `startup_sp` adds the same kind of initial world
  state list as the online game (49 flags, such as the Valentine saloon windows, the shack at
  Beecher's Hope and the intact jails).
- **Endless Summer** (`endlessDefault`): after the epilogue (81 flags, such as the fully
  decorated house at Beecher's Hope, the graves, the repopulated Downes ranch and the Endless
  Summer pieces of Rhodes, Strawberry and Braithwaite Manor). `init_all_sp` holds the whole story
  flow, strand by strand, with every flag each mission sets or clears. The flags are applied in
  that order on top of a new game's, with the game's rules for flags that rule each other out
  (Beecher's Hope, Downes ranch, the Colter stages and so on), and the Endless Summer strand
  (19, which rebuilds the Bacchus bridge and decorates Beecher's Hope) last. The strands run side
  by side in the game, so where two strands set the same thing, the later one in the file is a
  guess; the in-game test set checks the main ones. 191 map pieces differ between the two.

The Valentine restaurant looks the same in both, as in the game: its map pieces
(`val_03_default_rest` and the lockdown piece) only switch with `WS_VALENTINE_LOCKDOWN_RESTAURANT`,
which only the town schedule in `medium_update` sets, closing nine Valentine businesses at night.
No mission changes it, and the other map pieces at the building are in no script.

The server keeps a **world mode**, Online, Story Start or Endless Summer, saved in the resource's
KVP. It picks which defaults apply: `default`, `storyDefault` or `endlessDefault`. Switching it
(the Switch prompt on the Online Defaults, Story Start or Endless Summer row) clears every
override and sends the new mode to everyone, so the world goes straight to that mode's defaults.

## Gang camp grounds

Story mode's camp script lays the ground at every gang camp (`long_update.c`, the first function
the CaravanCamp one calls), for the camp the gang is at and for every other one, outside the
world state flags. The converter only follows the flags, and the online world never sets these
pieces, so RedM loaded none of them and left holes, most visibly at Clemens Point, where both its
grounds (green and worn) and grass are such pieces.

A fourth converter step (`camps.py`) reads that function and writes an options entry per camp
whose pieces no other entry covers, in the Camps category, before the location scripts:
Horseshoe Overlook, Clemens Point and Beaver Hollow (Shady Belle's one piece is already its
hideout's). The options are the gang away (Clemens Point and Beaver Hollow have a before and an
after, as the script picks one by the story), then setting up, in camp and leaving. The script
leaves pieces alone in some of those, so each takes them from the state before it. The online
world and Story Start have the camps before the gang (or away, at Horseshoe Overlook), and
Endless Summer has Clemens Point and Beaver Hollow after it.

The check that found them, run over the whole map: every map piece any of the decompiled scripts
names, minus the ones the world states already set (336), grouped by where they are. Nearly all
are the four gang camps: their ground, and the tents, wagons and upgrades the script adds while
the gang is there (not holes, so left out). The rest are the story homesteads (covered by their
flags but for a few dressing pieces), Armadillo's fire debris an online mission clears, and
Valentine's leatherworker. Comparing map pieces at the same spot (variants of one piece) against
what the online world loads, and kibook's redm-ipls hole fixes against the online defaults, found
no other piece missing: the others are hideouts and camps between missions, or the online world
deliberately has them off and loads another variant (such as the Emerald Ranch house's ground).

## Location scripts

The online location scripts, one per town, homestead, camp, trapper, traveling salesman and
wilderness population area (113 in all, `script_mp_rel_tty`), mark out the world with volumes.
A third converter step (`volumes.py`) walks each script the way it calls its own functions,
putting call arguments in for parameters, and records every volume made from fixed numbers, its
custom name, the parts of an aggregate, and what the script does to it. `emit_volumes.py` writes
them as `volumes` effects, one entry per volume in a Volumes group under its place (528 entries,
`category = "volumes"`, on by default):

- **Ambient restrictions**: spawn and avoidance restrictions, and the unnamed third one
  (`0x2161278C6322F740`) the scripts call with them, with the scripts' own flags. These keep
  ambient people out of shops, prompts and homesteads.
- **Path blocking volumes**, **relationships** (`REL_NO_RELATIONSHIP` on shop volumes),
  **respawn exclusions** and **anti-grief volumes** that block players and horses.
- **Guard zones** (15): each zone's registration, restricted, warning and threat volumes, in one
  entry with the zone's position.
- **Plain volumes** that only mark a zone for the script (shop, prompt, off-limits, porch). They
  change nothing by themselves; the Inspector shows them (see The menu).
- **Road speed zones** (4) and **model hides** (6), as their own entries in the Towns category.

The town scripts' own world changes are entries too: Armadillo's online sheriff's office set,
Trelawny's house (tidy or trashed by `WS_TRELAWNY_1_HOUSE_TRASHED`), the Valentine butcher yard
blocker and map piece (off during the Valentine shootout in game), Mary's door block removed,
Blackwater's daytime map piece (the script removes it from 0:00 to 6:00) and the map piece Adler
Ranch loads while story mode's Colter is snowed in or burning (added to those options).

Left out, as they are about people or have no known effect: volume owners and locks for regional
characters, popzones and population sets, the unnamed volume natives `0xB469CFD9E065EB99` (a
location id), `0x3EFABB21E14A6BD1`, `0x6D5F9E69BA1BE783`, `0x4A8FEFC43FD8AC9B`,
`0x53D05D60E5F5B40C` and `0x998202B206872672`, the law region the scripts set per player
(`_SET_LAW_RBS_VOLUME`), Saint Denis turning off its Bronte goons scenario group (only on
cleanup), and volumes made from positions read at run time.

Story mode has its own copy of 101 of these scripts (`script_rel`). `story_volumes.py` reads
them the same way: a volume, zone, speed zone or model hide story mode sets up just as online
does marks the online entry as on in story mode too (178); the others (368) are story entries
in a Story Volumes group under their place, on at Story Start and Endless Summer and left alone
online. Story mode also has the Dairy Farm's gate lock and chain hidden.

Many volumes perfectly overlap: story mode's copy of an online volume, two location scripts that
make the same one (Bard's Crossing in both Big Valley and Heartland), a prompt volume the size
of its shop, and guard zones whose registration and warning volumes are the same box.
`dedupe_volumes.py` runs last: a volume with the same shape in another entry takes the first
one's name (258 renamed, 250 shapes), so the client makes it once and keeps it while any entry
wants it. Copies within one entry stay apart, as the game may want a guard zone's registration
and warning volumes on their own; the inspector shows one of each shape, the warning volume
first and the registration ones last. Copies that can be on together, in the same world mode,
share one value with every action any had; a story copy and an online one keep their own
actions, so switching both on shows a clash, and the later one wins. A test fails if two
entries have same-shaped volumes under different names.

Hashes always show as eight hex digits, such as `0x0A1B2C3D` (`States.FormatKey`), however the
data writes them: the inspector, the element states and the Map Pieces lists.

## Flags replaced by what they do

The example never sets a world state flag. Each entry holds what its flag does:

- **Interior flags** are a bit set in the script's globals that the short update script turns
  into entity sets: each flag has an interior position, an optional interior type and a set name.
  The example keeps the set names in the entries and checks their interiors every second
  (`Config.interiorCheckMs`), switching each set when the interior is loaded, and ready too for
  the one set that refreshes the interior's lights (`six_lights_off`). Flags 20, 103, 178 and 185
  have no set in the online script and are left out.
- **Doors** go through `SET_STATE_OF_DOOR_ID`, which registers the door and sets its state, open
  ratio, swing rate, flags and whether it is shut. "Released" hands the door back to the game.
- **Path blockers, path blocking volumes and scenario blockers** are created and removed by the
  example with the script's own sizes, headings and flags (7 for paths, 15 for scenarios).
- **Guarma** sets the water type, the Guarma horizon and the map zone together. The script's fog
  of war calls are left out, as RedM has no fog of war (Senexis).
- The remaining calls, which have nothing to read back (the unnamed natives `0x6C3F12ECEB6D2E2A`,
  `0xAFE2AE66F6251C66` and `0x4BDEBEA5702B97A9`, a map region discovery and one `CLEAR_AREA`), run
  once each time their entry switches.

## Applying and putting back

Entries apply in table order and the later one wins where two change the same thing, as in the
script. The client compares what the entries want with what it applied before and only makes the
calls that differ, `Config.operationsPerFrame` a frame, waiting out a load scene. The first time
it changes a target it reads how the game had it (map pieces, navmesh swaps, entity sets,
vegetation, scenario groups, interior lights, doors, water type), so turning an entry back, or
stopping the resource, puts that back. Sound zones are cleared, map icons and blockers it added
are removed. Static sound emitters and cull boxes have no getter, so they stay as last set.

Two things follow the location scripts exactly:

- A guard zone keeps its volumes' handles, so a volume is never deleted while a zone has it. The
  zone is removed first, as the scripts' cleanup does, and made again when the volume is made
  again (a reapply, a mode switch or Reset All).
- `REMOVE_NAVMESH_BLOCKING_OBJECT` takes a pointer to the blocker's handle (the scripts pass
  `&handle`). Passing the handle itself made the game read it as an address, which failed on
  every removal.

### The RDR2+26EDBF7 crash

Three in-game crashes (2026-10-21) stopped at the same place, `RDR2_b1491.exe+26EDBF7`, with the
same stack each time. The guard zone order above was first thought to cause it, but the third
crash came with that fixed. The dumps name the thread: a `Subrender` thread, so the game was
drawing something whose memory had been freed (a virtual call through a garbage table), not
running guard AI. The dumps hold no game symbols or heap, so they can't say what was drawn.

The only thing the client changes over and over while nothing else happens is the interior
check, which switches the wanted entity sets again every second. A set that a game script also
switches (the scripts set many on their own, often once when the player arrives) would be
created and destroyed every second while it is drawn. Two changes follow:

- The check leaves a set alone after switching it back three times while its interior stayed
  loaded, and prints a warning naming it.
- `setr worldstates_trace 1` prints every call the client makes with the game timer (`set`,
  `revert`, `switch` and `call` lines), so the log before a crash shows what changed last.
  The CitizenFX log in the crash zip keeps these lines.

A **clash** is two entries that set the same target differently while at least one of them is
changed from its default. The defaults layer on top of each other on purpose, so those don't
count. The Clashes menu lists each pair with the later (winning) entry, and every row's
description names the entries it can clash with. An example the script has itself: the Valentine
doctor lockdown removes a map piece that the Valentine online cover, later in the script, loads
again.

The server keeps only the values changed from the defaults, saves them in the resource's KVP and
sends every change to all players, so everyone sees the same world. Clients ask through Native
Shop server callbacks: `sync` (anyone, once as the client starts) and `set`, `piece`, `unlock`,
`reset` and `mode`, which need the ace, are rate limited (`Config.rateLimit`) and audited. The
answers to everyone stay the events `worldstates:sync`, `worldstates:changed` and
`worldstates:pieceChanged`, and every menu refreshes on them with `refreshOn`. Switch and Reset
All ask with NativeShop.Confirm first.

## The menu

The main menu lists a Search row, List By, Online Defaults, Story Start, Endless Summer, then the
world states as List By says, then Map Pieces, Clashes, Inspector, Unlock Buildings, Reset All
and Status.

- **List By.** Select goes through three ways of listing the world states, which the client
  keeps in its KVP (`worldstates:listBy`): by place (one row per place, as before), by type (one
  row per kind in `Config.categories`) and by script (Online Scripts and Story Scripts, each
  opening the list of its scripts, each script opening its world states). A list by type or by
  script with more than `Config.listSplitAt` world states opens by place first.

- **Inspector.** Shows, to the player only, what the world states did near them that can't be
  seen, within `Config.inspectorDistance`. Each layer has its own toggle; All Layers shows or
  hides them all at once (hiding also turns the element states off). Its text sits on a dark
  backdrop with a shadow (the game has no drop shadow native for script text, so the text is
  drawn twice), and a label whose text would overlap a nearer one on screen moves up above it,
  so labels near one spot stack. A label keeps inside the screen's sides, and its lines longer
  than 60 characters split at their commas (a guard zone's puts each role on its own line).
  Volume Outlines outlines the volumes
  (red: ambient restrictions, yellow: blocks players or paths, blue: only a zone). Inside List
  lists what the player stands in at the top left of the screen (the top right while a menu
  shows there): every volume (several can overlap),
  with its name and the script's, its shape, size and turn (for an aggregate, the part the
  player is in), the world state it comes from, and what is done to it; then the speed zones
  (within their radius), guard zones (in one of their volumes, named by its role), model hides
  and blockers there are.
  The restrictions' include and exclude flags are the game's population flags (PFF_*, named by
  Senexis), with the combined names (AllPeds, WildAnimals, AllBehaviours and so on) used where
  all their bits are set. Speed Zones (purple), Path Blockers (orange: path blockers, path
  blocking volumes and scenario blockers), Model Hides (white) and Guard Zones (green) outline
  what this resource applied and label it, with the world state it comes from. Changed World
  States labels each world state changed from its default with its value (cyan), over the middle
  of its changes that have a position within 100 m of its location, else at its location (where
  Teleport lands, so often over the player's head).

  **Element States** (None, Changes, Disabled, Enabled, All) labels the elements near the player
  with how the game has them now: green on, red off, gray when the game can't tell. Map pieces
  and doors come from every one femga's RDR3 Discoveries lists (`client/map_elements.lua`,
  8051 map pieces and 1707 doors with their positions, made by the converter's
  `map_elements.py`), so it shows the whole game's, not only those the world states know.
  Entity sets come from `entity_sets.lua` (unloaded interiors are left out); navmeshes,
  vegetation modifiers, scenario groups and proxy lights the world states change stand at their
  world state's location. A door is off when locked, on when unlocked, held open or not
  registered. What only exists while something makes it (volumes, guard zones, speed zones,
  model hides, blockers) is on when this resource made it. Changes lists what this resource
  set, with the world state it comes from. `Effects.GetState` reads a target through the same
  `get` the effects use to put things back.

- **Unlock Buildings.** Opens the closed buildings the way the game opens them, never by
  unlocking doors one by one: it goes off on every lockdown (the Valentine bank to Open) and
  moves each world state in `Config.unlockBuildings` from its closed values to its open one
  (the Valentine bank curtains, general store, butcher and magic lantern door, the Saint Denis
  doctor's office both ways, the Strawberry doctor, the Saint Denis art exhibit, the Annesburg
  settler's house, the Lone Mule Stead cellar, the serial killer's cabin and Fort Wallace's
  gates). Only a world state at a closed value changes, worked out from the mode's defaults and
  the overrides, so it works in every mode, follows the other toggles, and never brings in a
  building that isn't there. The row counts the closed ones. Banks other than Valentine's have
  no world state that opens them: only their missions unlock their doors.

- **Map Pieces.** Every piece of the world one row at a time, so the resource is a superset of
  the map piece lists and resources (Senexis: list every piece on its own, never one toggle
  that loads them all). `client/map_elements.lua` holds every map piece femga's RDR3 Discoveries
  and kibook's redm-ipls list (8080, with kibook's notes on what many are; 29 have no known
  position), every door femga lists (1707), and the interior sets redm-ipls switches that
  `entity_sets.lua` doesn't have (432, as `interiorSets` keyed `set@interior type`, as the same
  shop dressing set is in many interiors). The pieces the world states change are added from
  the table, with the location of the first world state that changes them, so every navmesh
  swap, vegetation change, scenario group, interior light, sound and cull box is there too. The
  menu lists Nearby (within `Config.inspectorDistance`, nearest `Config.piecesNearby`), then
  each kind (Map Pieces, Doors, Interior Sets, Navmesh Swaps, Vegetation Changes, Scenario
  Groups, Interior Lights, Sounds, Cull Boxes) by place, with lists over
  `Config.piecesPerPage` opening by page. Each row shows how the game has the piece now, its
  hash, note and position, and the world states that change it; Select goes Left Alone, then
  on (Loaded, Unlocked, On), then off; Option teleports to it. Search finds pieces by name, hash
  or note after the world states. The server keeps the values apart from the overrides (KVP
  `pieces`, by ids such as `ipls:#123` or `scenarioGroups:$name`); they win over every world
  state, a hash written either way being the same piece, and Reset All and Switch clear them.
  The first time a kind opens, each piece's place is looked up, which takes a moment for the
  8080 map pieces. Volumes, guard zones, speed zones, model hides, blockers and map icons are not
  listed: their values are more than on or off, and each is its own world state already.
  Labels stand on a line above their spot, nearest 40 first; outlines are capped at 1000 lines a
  frame. Map pieces and doors have no positions in the data, so the changed world states stand in
  for them.
- **Online Defaults.** Every entry with `default` set: the online world's own pieces, the
  toggles it starts with on and the options lists that start past their first option. They also show under their places.
- **Story Start** and **Endless Summer.** Both list Story World, every story entry and every
  entry either one turns on, which also show under their places. These rows and Online Defaults
  have a held Switch prompt that sets the world mode; the active one's right text is "Active".

- **Places.** Each entry's place comes from the game's own map zones at its location: the town
  (zone type 1) first, then the district (type 10), named and ordered by `Config.places`. An
  entry's `place` field wins. Entries with no location go under Everywhere. Treasure maps stay
  grouped by spot inside their district.
- **Location.** The converter gives each entry a `location`, a `vector3`; Teleport faces heading
  0 (north) unless the entry has its own `heading`. It
  collects every known position of what the entry changes: map pieces (femga's imap list),
  entity sets, doors (femga's door list), blockers and map icons. It picks the spot most of them
  are at (within 150 m) and averages it. When that spot is only interiors and doors, the
  teleport goes inside. Otherwise it goes 12 m south of the spot, facing north at it. In game,
  the teleport holds the player there until the collision around them has loaded (at most
  `Config.teleportWaitMs`), then
  searches the ground from just above the location, then from 25 m above, then from 1000 m. A
  guard zone whose location is inside its own volumes (the zone's position) lands 10 m outside
  them, facing their middle, on the highest ground there. The Annesburg mines' zone is the
  mine's tunnels under the hill, so both its entries have a hand-set location and heading in
  the yard outside the main entrance, facing it (keep them when converting again). Ten entries
  have no known position:
  they change only navmeshes, scenarios, sounds or the world settings.
- **Rows.** Select changes a toggle; without the permission it is grayed, but the row stays
  usable. An options row shows the option applied as its right text and opens a list of the
  options, with the game's tick on the applied one; Select applies another. Option teleports. Info switches every row's description between the summary (what it
  changes) and the details (kind, place, the game's flags, whether it is changed, what it can
  clash with). The tooltip is one short line: changed, the default, overridden by another entry,
  or the missing permission.
- **Search.** The search row opens the keyboard. Its results, up to `Config.searchMaxResults`,
  are matched on label, place, kind, group, flags and scripts, and listed under it.
- **Hidden.** An entry with `hidden = true` changes nothing seen in game, so only a search
  finds it, which keeps its flag findable. The converter hides toggles whose effects are all
  empty (Rhodes Bank Lights Off sets interior sets short_update.c doesn't list) and leaves out
  options past the default that change nothing (Fort Riggs Hideout without Event Areas, which
  the script only loads together).

## Scripts

Every story script (script_rel) and online script (script_mp_rel_tty) was scanned for the natives
that change the world: map pieces, interior sets, navmesh swaps, scenario groups, sound zones and
zone lists, sound emitters, cull boxes, doors and map icons. The scan reads literal arguments,
arguments passed down through wrapper functions, and arrays filled with literals; it can't follow
values the scripts work out at run time. 673 scripts change something.

- **Tags.** Each entry's `scripts` lists the scripts that change any of its targets, as
  `online:name` or `story:name`. The location scripts' volumes are tagged with the script that
  sets them up. Entries the scan can't place (the treasure spots and two more, set through flags
  in a loop) are tagged with the world state script they come from, `online:long_update` or
  `story:long_update`.
- **Script Changes.** What the scripts change that no other entry does became 531 entries in a
  new kind, Script Changes, at the end of the table. Each covers one kind of target and one set
  of targets; scripts that change the very same set the same way share it, so library code
  common to hundreds of scripts is one entry. Each is named after its script or place, or after
  how many scripts share it ("Sound Zone Lists of 404 Scripts"). A toggle applies what the
  scripts do (a removal turns into `false`), and leaves the world alone while off. Doors whose
  state the scripts work out at run time are an options entry instead: Left Alone, Unlocked and
  Locked. None is on by default in any mode, and they stay out of the story lists.
- **Left out.** Targets the menu can't apply: names the scripts join at run time, interior sets
  whose interior the script's own function doesn't look up (55 were found and added to
  entity_sets.lua), named kinds given only as hashes, and map icons, whose positions the scan
  doesn't read.

## What a resource can't do

These parts of the script have no effect a resource can reproduce, so the example leaves them out:

- Regional characters: setting and clearing their flags, despawning them and their schedules
  (`SetPerscharSchedule`).
- Hideout animal restrictions and the grizzly animal spawning the script manages.
- Region blips the script shows for some states.
- `CLEAR_WORLD_STATE_FLAG` and the outfits some states put on.
- The vegetation spheres one helper adds, and a scenario blocking volume made from a volume the
  script keeps in its globals.
- The minimap level of Beecher's Hope's map icon, which comes from a global; the icon shows at
  level 0.
- The check that keeps the script from changing a map piece while the player is in the respawn
  sequence or can see it; the example only waits out load scenes.

## Core

The example needed no core changes and found no gaps: toggles, ticks, hold prompts, context
menus, live row updates and `menu:Refresh()` covered every menu.
