# Core cleanup

Round 4 of the cleanup and consistency pass of 2026-10-31 (CU6, CU12, CU14, CU15, CU20, CU24,
CU27). Round 1 (CU1, CU13's location half, CU17, CU19, CU21-CU23, CU25) passed on 2026-11-29,
round 2 (CU3-CU5, CU9-CU11, CU13's playstyle half, and CU7 and CU8 after a fresh game launch)
and round 3 (CU2's keys, CU16, CU18, CU26) on 2026-11-30; see
[in-game-results.md](../notes/in-game-results.md). Nothing here should look different from
before except where a step says so.

## Setup

Start every `native-*` resource and every example as for the menu run, with
`setr native_lib_debug 1` in `server.cfg` so warnings print. Keep F8 open: no step should print
an error unless it says so. When restarting, restart `native-lib` first and then the others in
server order, so the client has native-lib before its dependents.

## Keys several resources set

Each display below keeps its keys in `NativeLib.OwnedKeys`. The point of each step: a key a
resource set shows, a wrong value is refused with a sentence, and restarting the resource that
set it gives the key back to its default.

| ID | Do | Expect |
| --- | --- | --- |
| CU6 | Open the bounty board from `example-bounties`, then `stop example-bounties` (not `restart`: round 3's restart stood the posters again on start, so their hiding couldn't be told apart), then `start example-bounties` | The board closes back to gameplay and every poster hides once the example stops; they show again after the start. |
| CU12 | Open the emote wheel with `example-emotes`'s slot names set (the example's command that renames a slot), then `restart example-emotes` | The slot's name shows, then the game's own name comes back. |

## Log names, exports and spellings

| ID | Do | Expect |
| --- | --- | --- |
| CU14 | `setr native_huntmap_trace 1` and `setr native_missioninfo_trace 1` (the trace, not debug: round 3 with the debug convars printed nothing, as nothing warned), `restart native-huntmap` and `restart native-missioninfo` (and their examples), then `/huntmap all`, close it, and `/missioninfo`, Back | They print lines, and every one starts with **[NativeHuntMap]** or **[NativeMissionInfo]**, never `[NativeHuntmap]` or `[NativeMissioninfo]`. |
| CU15 | Use the shop demos, the catalog demo, and `example-abilities`, `example-roles` and `example-rewards` once each | All work as before; no "A call from another resource failed" line in F8. |

## The fast travel trip (now the example's)

| ID | Do | Expect |
| --- | --- | --- |
| CU20 | On a horse, do CU19 to another station | The horse travels with you. |

## The locker's sidearm rule (now the example's)

| ID | Do | Expect |
| --- | --- | --- |
| CU24 | Equip the Schofield to the sidearm slot, then focus the Cattleman | The Schofield is the sidearm now: its prompts are off and the Cattleman's are back (it moved to the off-hand or the horse). The footer shows the sidearm line for both while equipped. |

## The shared API helpers

Every suite API file loads NativeLib into the resource that loads it (unless that resource loads
it itself) and takes its helpers from `NativeLib.ApiHelpers`.

| ID | Do | Expect |
| --- | --- | --- |
| CU27 | Run the all-in-one bundle (`native-suite`) instead of the separate resources, then do CU25 | Same result: the helpers load from the bundle. |

Report each ID with what you saw. For any step that behaves differently from before, say what
differed and paste F8.
