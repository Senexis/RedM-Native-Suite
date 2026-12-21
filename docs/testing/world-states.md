# World states

The world states example (`/world_states`), which recreates the game's online world state script
as a menu. After the consistency pass: changes go to the server as callbacks (with the
`worldstates` ace, a rate limit and an audit line), so a refusal shows on the row; menus refresh
by themselves when the server broadcasts; Status and Clashes are polled; List By and Element
States are steppers and the inspector layers are toggles; Switch and Reset All ask a confirm
dialog (starting on No) instead of a hold. World state entries stay Select rows (the value is the
server's).

Round 3. Round 1 (2026-11-30, alone) passed most of A to H, K, M and N's Unlock Buildings and
Reset All, and round 2 the inspector's list, the element states and the mines teleport once 2D
draws showed; see [in-game-results.md](../notes/in-game-results.md) (World states 1 and 2). This
file keeps the steps not run or only half seen, and retests of fixes not seen in game yet (WS94b
from 277434aa; the labels' stacking from 2e728ae9, WS102). The guard zone label's lines (WS83) and
the Changed World States label (WS84) passed in World states 3.

With a world states menu open the mouse can't turn the camera (the orbit camera holds it): to
look at a change behind you, close the menu or turn with the keys.

Sections A to I and K to Q work alone; **J needs a second player**. Many natives are called by
name for the first time here, so an "attempt to call a nil value" names one RedM lacks.

Setup as in the [README](README.md) (the `worldstates` ace). "Option Y" means: Select on the row
to open its options, then Select on Y. "Teleport" means: press the Option prompt (Teleport) on
that row. Every tooltip should fit on one line; note any that doesn't. For every step that asks
whether something changed in the world, a screenshot before and after helps.

## A. Menu

| Id | Do | Question |
| --- | --- | --- |
| WS1 | `/world_states`, then walk | You can walk with it open, the orbit camera around you? (The rows passed.) |
| WS2 | Online Defaults | "Active", with Switch (Option) grayed as it is the mode in use? |
| WS8 | Back, a district such as Heartlands | Treasure map spots as one row per spot (Bard's Crossing), each opening its spots? |
| WS9 | Back, Online Defaults | Search and Filter rows on top, then the online world's pieces (Initial Map Pieces first) and the Valentine bank and saloon windows, all "On"; the windows also under Valentine? |
| WS10 | `/demos examples` | A World States row that opens the same menu? |

## B. Teleport and a toggle: Valentine doctor lockdown

| Id | Do | Question |
| --- | --- | --- |
| WS19 | Search `rocky seven`, Teleport, Select on Rocky Seven five times a second apart | No path blocker error in F8, the hideout changes each time? Too fast may be refused with "Wait ... before trying again." (the rate limit): note it if so. |
| WS20 | `ensure example-world-states` | No "path blocker could not be removed" warning or native exception? |

## C. Search and options: Beecher's Hope

| Id | Do | Question |
| --- | --- | --- |
| WS22 | search `zzz` | "No Results" ("No world states and map pieces match …")? |
| WS23 | search `bandit` | At most 50 rows plus an "N More" row? |
| WS27 | search `beecher`, Beecher's Hope, Teleport, Option Camp With Supplies | The shack gone, and a camp (canvas gazebo, wagon and supplies) about 30 m north-west of where it stood, up the slope? |
| WS28 | Beecher's Hope, House Finished; walk inside | The interior furnished? (The outside passed.) |
| WS29 | House Fully Decorated | The inside changes to the fully decorated house? |
| WS31 | search `bank lights` | Rhodes Bank Lights Off with "Hidden, as it changes nothing seen", and no place lists it? |
| WS32 | search `riggs`, Event Areas & Fort Riggs | Neither, Event Areas and Both, no Fort Riggs Hideout, tick on Event Areas? |

## D. Doors: Valentine jail cell

Passed in round 1 (WS33-WS36).

## E. Interior sets: Valentine bank and saloon

The bank's shutters passed in round 1 (WS37, WS38).

| Id | Do | Question |
| --- | --- | --- |
| WS39 | Valentine Bank Windows and Valentine Saloon Windows, Teleport | Windows as in real online (saloon windows there, bank windows right)? (Both read "On" by default.) If the saloon windows don't show, Reset All first. |
| WS40 | Select on each, then again | They change when off and come back when on? |
| WS41 | Valentine General Store Open, Valentine Butcher Open; Saint Denis Photographer Furniture; Teleport to each | All "On" by default, shops open and the studio furnished? |

## F. Boats: Saint Denis docks

| Id | Do | Question |
| --- | --- | --- |
| WS43 | search `docks`, Saint Denis Docks, Teleport, Option Korrigan Docked; close the menu and turn to the water; open the map | The Grand Korrigan at the docks with its map icon? (Round 1 applied it but it was behind the camera.) Then Option Empty Docks. |

## G. Hideouts, treasure and Guarma

| Id | Do | Question |
| --- | --- | --- |
| WS47 | search `bard`, Bard's Crossing 1, Teleport, Select | The treasure spot's props appear? |
| WS48 | search `guarma`, Guarma Mode, Select; Select again | Sea, horizon and map switch to Guarma's (you stay on the mainland); then back? |

## H. Saving, stopping and Reset All

| Id | Do | Question |
| --- | --- | --- |
| WS50 | Twin Rocks on, then `stop example-world-states` | The camp goes, nothing else visible changes? `start example-world-states` after. |

## I. Permission

| Id | Do | Question |
| --- | --- | --- |
| WS53 | `remove_ace group.admin worldstates allow`, close and reopen `/world_states` | The place rows are not grayed? |
| WS54 | Online Defaults | Tooltip "Needs the worldstates permission" in red; Select (Open) still white, Switch grayed? Open still opens the list? |
| WS55 | Valentine, the doctor's lockdown | Select ("Enable") grayed, the red reason as tooltip, the row itself not grayed? Select does nothing? |
| WS56 | (same) Teleport, then Info twice | Teleport works; Info switches the description and back? |
| WS57 | an options row (Beecher's Hope), Open | The list opens; Apply grayed on every option with the red reason? |
| WS58 | first menu: Unlock Buildings, Reset All, List By | Unlock and Reset grayed with the red reason? |
| WS59 | Map Pieces, any piece | Change grayed, Teleport works, the red reason? |
| WS60 | Clashes, if it lists rows | Grayed with the red reason? |
| WS61 | `add_ace group.admin worldstates allow`, close and reopen | Within a second the Online Defaults tooltip is no longer red and Switch is usable on Story Start? |
| WS62 | Valentine, the doctor's lockdown, Select twice | On (and the map piece changes), then Off? |
| WS63 | Unlock Buildings and Reset All | Usable again (Unlock grayed only when "All Open")? |

## J. Two players

| Id | Do | Question |
| --- | --- | --- |
| WS64 | both near the Valentine doctor; you turn the lockdown on | The other player sees it change, and their open menu shows "On" by itself? |
| WS65 | the second player joins after a change | They see the changed world without opening the menu? |
| WS66 | the second player (no ace) tries Select on a world state | Grayed with the red reason; nothing reaches the server? |

## K. Story mode

| Id | Do | Question |
| --- | --- | --- |
| WS69 | Teleport to any Valentine row | Valentine like a new story game: online-only pieces gone, the saloon windows there? |
| WS72 | Endless Summer active: Teleport to Rhodes and the Downes ranch | Rhodes after the epilogue, the Downes ranch with its new family? Anything from an earlier chapter? (Beecher's Hope passed.) |
| WS73 | Story Start (Open) | Besides story world states, online ones whose flags story mode has too (saloon windows, Beecher's Hope)? Round 1 counted 794 rows (792 world states) where this step expected about 250: look through for online-only ones that don't belong. |
| WS74 | search `camp ground`, Clemens Point Camp Ground, Teleport | At Endless Summer: After the Gang, worn ground with flowers, no hole? |

## L. Volumes, inspector and camp grounds

| Id | Do | Question |
| --- | --- | --- |
| WS76 | Valentine, Volumes | Valentine's volumes (Barber Avoidance, Bank, Butcher, Hotel Prompt), all "On"? |
| WS77 | first menu, Inspector, Volume Outlines: Enable | The Inspector row shows a **1** number badge? (The outlines passed.) |
| WS78 | Inside List: Enable; walk into the butcher's yard and out | The list changes as you walk in and out (name, shape and size, the world state, its restrictions with flag names such as Beha_Unalerted); overlapping ones all listed? (Round 2 saw it read and its distances update, but didn't reach the yard.) |
| WS79 | walk around Valentine a minute | No townsfolk wander into the butcher's, the barber's chair or the shops' prompt spots? |
| WS80 | with outlines and the list on, Noclip for five minutes over Valentine, Saint Denis and the countryside | No crash, the nearest outlines always draw? |
| WS82 | Speed Zones and Path Blockers: Enable; Teleport to Rhodes, walk to the main street; then search `alley` | A purple circle around Rhodes' roads **labeled** with its speed zone; near Saint Denis' alley an orange box "Path blocking volume"? (Round 2 saw Valentine's circle with no label, and the orange label of Valentine's butcher yard blocker.) |
| WS85 | search `mines`, Annesburg Mines Guard Zone (the On one), Teleport, walk into the mine | The law warns you, then turns on you further in? (Round 2 passed the landing in the mine yard; nobody was around at the entrance.) |
| WS86 | Select (off), walk in again; Select (on) | No warning this time? |
| WS87 | search `trelawny`, Trelawny's House, Option Trashed, Teleport | The house inside Rhodes trashed? |
| WS88 | search `camp ground`, Clemens Point Camp Ground, Teleport (online active) | Green ground with ferns and a bush, no hole in the ground or riverbank? |
| WS89 | Option After the Gang, then Gang in Camp | Worn with flowers, then worn with tall grass, never a hole? Back to Before the Gang. |
| WS90 | the same for Horseshoe Overlook and Beaver Hollow Camp Ground | Ground everywhere at the camp spot in each option? |

## M. Lists by type and by script

| Id | Do | Question |
| --- | --- | --- |
| WS92 | Towns | The towns' world states, or their places when there are many; a place lists only its own? |
| WS94b | List By Script, Online Scripts, then Story Scripts | A Search row on top of each (round 1's 154 and 581 rows had none); `valentine` finds the valentine script? |
| WS96 | List By Type, Script Changes, Saint Denis, Saint Denis Doors, Option Locked, Teleport | The doors nearby locked? Option Left Alone: they open again? |
| WS97 | close, reconnect, `/world_states` | List By kept? Set it back to Place. |
| WS99 | Filter Changed; switch one back to its default from there | Only changed ones; it leaves the list at its default? |
| WS100 | Filter On, then Off | Only toggles in that state; options rows only under Changed? |
| WS101 | a place (Valentine) and a group in it | The same Filter, and Search when long? |

## N. Readable inspector, element states and Unlock Buildings

| Id | Do | Question |
| --- | --- | --- |
| WS102 | Inspector, All Layers: Enable; Valentine Doctor Lockdown on, Element States Changes, in the street outside the doctor's; then look at the sky and a bright wall | Labels near one spot stack, none over another (round 2: the doctor's Shop Off Limits and Prompt volume labels overlapped), each readable on both, dark backdrop and shadow? (The list, its backdrop and its place passed.) |
| WS103 | any Rhodes row, Teleport, walk into the main street | The list adds "In 1 speed zone" with Rhodes' zone? (Valentine's showed.) |
| WS105 | Element States, step to All; stand in Valentine's main street | Green and red labels for map pieces, doors and entity sets near you, nearest first; doors read Locked, Unlocked, Held Open or Free? |
| WS107 | All; the Valentine restaurant (search `restaurant`, Teleport) in Story Start, then Endless Summer | Do its map pieces read the same in both? If the building looks different, which labels differ? |
| WS110 | Unlock Buildings on; the Strawberry doctor (`strawberry doctor`), the Saint Denis doctor's office (`doctor's office`) | Both open, with insides and open doors? (Round 1: Strawberry read Off and Changed, the door looked closed from the side.) |
| WS111 | Story Start (Switch); Valentine Doctor Lockdown on, then Unlock Buildings | The lockdown goes off; no building appears that wasn't there? |

## O. Map pieces

| Id | Do | Question |
| --- | --- | --- |
| WS113 | Map Pieces | Nearby, Map Pieces, Doors, Interior Sets, Navmesh Swaps and the rest, each with a count in its tooltip? |
| WS114 | Map Pieces (the kind) | Opens after a moment, places with counts? How long? |
| WS115 | Valentine, a page, any row | Its hash, a note when there is one, its position, how the game has it now, the world states that change it? |
| WS116 | Option on a row | Teleports to the piece? |
| WS117 | Back, Nearby | Pieces near you, nearest first, of every kind? |
| WS118 | a piece you can see (Element States All), Select | Loaded, Removed, then Left Alone, and the piece appears and goes? |
| WS119 | search `valentine`, then `chimney` | World states first, then map pieces (kibook's notes searched too)? |
| WS120 | Doors, a Valentine door, Select to Locked; twice more | Locks; then left alone? |
| WS121 | Interior Sets, Valentine, a general store dressing set, Select | The shelf's goods appear or go? |
| WS122 | set a piece, Reset All | Back to how the world states have it? |

## P. Crash trace

The game crashed three times at `RDR2_b1491.exe+26EDBF7` while drawing something already freed.

| Id | Do | Question |
| --- | --- | --- |
| WS123 | F8 `setr worldstates_trace 1`, restart the resource | `[ExampleWorldStates] Trace <time>: set ...` lines as the defaults apply? |
| WS124 | play as before the crash for 30 minutes or more | Any `Something else keeps switching an entity set back` warning? Which set? |
| WS125 | if it crashes | Send the crash zip; its log ends with the last calls. |

## Q. Overlapping volumes and hashes

| Id | Do | Question |
| --- | --- | --- |
| WS126 | Volume Outlines on, Annesburg's post office and Big Valley's Bard's Crossing, online and in Story Start | One outline each, not two on top? |
| WS127 | at MacLean's House or Downes Ranch, walk into the guard zone | One outline (the warning volume), and Inside List names both its registration and warning volumes? |
| WS128 | Element States All near an unnamed piece or door | It reads "Unnamed Map Piece 0x..." (or Door), the hash in hex, never a plain number? |
| WS129 | Map Pieces, a list with unnamed pieces | "Unnamed ... 0x..." every time? |
| WS130 | anywhere: a debug warning in F8 | None from the world states menus (the offline tests found none)? |

## Questions

- **WS114:** how long opening Map Pieces took.
- **WS107:** do the restaurant's labels differ between Story Start and Endless Summer?
- **WS124:** any entity set warning, and which set.
- **WS19:** does the rate limit (a refusal after quick presses) get in the way when switching
  things on and off quickly?
- Anything odd that no step asks about: a map piece popping in or out elsewhere, a world state
  under the wrong place, or a default that differs from the real online game.
