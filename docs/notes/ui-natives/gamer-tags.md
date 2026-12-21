# Gamer tag natives (MP overhead displays, 17)

What the game's scripts, the UI files and txAdmin show about the HUD natives that draw a name, icons
and a health bar over a ped. The library wraps all 17 in `NativeLib.Natives.GamerTag`
(`native-lib/client/natives/gamer_tag.lua`) and keeps tags alive in `NativeLib.GamerTag`; the guide
is [lib/building/gamer-tags](../../site/lib/building/gamer-tags.md).

Written 2026-12-03 from scripts, UI XML, txAdmin's resource and alloc8or's natives database
(`natives.json`, build 1207; CodeX's `natives.txt` agrees on every hash and parameter count), then
run in game (b1491) the same day: see [Verified in game](#verified-in-game). The sections before it are
the research; where they say unverified, the last sections have the answer.

Sources: txAdmin `monitor/resource/menu/client/cl_player_ids.lua` (RedM branch; the toggle is
`cl_base.lua`, `txAdmin:menu:togglePlayerIDs`); the online scripts `script_mp_rel` (`net_main_offline.c`,
`net_fetch.c`, `net_stable_mount.c`, `fme_dead_drop.c`, `fme_hot_property.c`, `tg_p.c`), the story
scripts `script_rel` (`bjack_sp.c`, `poker_sp.c`, `industry3.c`); UI `Widgets/hud/mp/gamer_tag_host_ymt.xml`,
`gamer_tag_template_ymt.xml`, `Screens/hud/mp_hud_generic_root_ymt.xml`.

## Natives (namespace HUD)

A leading underscore means the hash has no official name, so the repo calls it by hash with the name
as a trailing comment. The database has no doc text for any of them except the lists quoted.

| Native | Hash | Parameters | Returns |
| --- | --- | --- | --- |
| `CREATE_FAKE_MP_GAMER_TAG` | 0x53CB4B502E1C57EA | Ped ped, char* username, BOOL pointedClanTag, BOOL isRockstarClan, char* clanTag, int clanFlag | int id |
| `_CREATE_MP_GAMER_TAG` | 0xD877AF112AD2B41B | Player player, char* username, BOOL pointedClanTag, BOOL isRockstarClan, char* clanTag, int clanFlag | int id |
| `_CREATE_MP_GAMER_TAG_ON_ENTITY` | 0xE961BF23EAB76B12 | Entity entity, char* text | int id |
| `REMOVE_MP_GAMER_TAG` | 0x839BFD7D7E49FE09 | int* id (the database says int; scripts and txAdmin pass a pointer) | void |
| `IS_MP_GAMER_TAG_ACTIVE` | 0x6E1C31E14C7A5F97 | int id | BOOL |
| `_IS_MP_GAMER_TAG_ACTIVE_ON_ENTITY` | 0x502E1591A504F843 | int id, Entity entity | BOOL |
| `_SET_MP_GAMER_TAG_VISIBILITY` | 0x93171DDDAB274EB8 | int id, int visibility (`eUIGamertagVisibility`: NONE, ICON, SIMPLE, COMPLEX) | void |
| `_SET_MP_GAMER_TAG_TYPE` | 0x25B9C78A25105C35 | int id, Hash type (GENERIC_PLAYER, DEADDROP, HOTPROPERTY, MINIGAMES) | void |
| `_SET_MP_GAMER_TAG_COLOUR` | 0x84BD27DDF9575816 | int id, Hash colour | void |
| `SET_MP_GAMER_TAG_NAME` | 0xEA6F4B8D4B4B5B3E | int id, char* string | void |
| `_SET_MP_GAMER_TAG_NAME_POSSE` | 0x1EA716E0628A6F44 | int id, char* text | void |
| `SET_MP_GAMER_TAG_BIG_TEXT` | 0xA0D7CE5F83259663 | int id, char* string | void |
| `_SET_MP_GAMER_TAG_TOP_ICON` | 0x5F57522BC1EB9D9D | int id, Hash icon | void |
| `_SET_MP_GAMER_TAG_SECONDARY_ICON` | 0x95384C6CE1526EFF | int id, Hash icon (SPEAKER, TROPHY; the database spells it THROPY, which draws nothing) | void |
| `_MP_GAMER_TAG_ENABLE_REVIVE_TOP_ICON` | 0xFFF6579CF0139FCE | int id | void |
| `_MP_GAMER_TAG_DISABLE_REVIVE_TOP_ICON` | 0x1F9A64C2804B3471 | int id | void |
| `_SET_MP_GAMER_TAG_UNK_ALLOW_LOCALIZED` | 0xEF7AB1A0E8C86170 | int id, BOOL allow ("nullsub, doesn't do anything") | void |

Related and not wrapped: `_GET_HUD_VISIBILITY_SLOT_STATE` (0x7EC0D68233E391AC, int slot, returns int):
the tag chooser calls it with slot 21 (2 hides every tag; 1 raises the level to 3 or 2) and slots 54 and
55 (2 hides). `VOICE::_0xEF6F2A35FAAF2ED7` (Player, returns BOOL) is the "is talking" check behind the
SPEAKER icon; txAdmin uses `MumbleIsPlayerTalking`. No native sets the health value, the revive
percentage or the rank, and none reads a tag's state.

## txAdmin's sequence

Toggling on starts one thread that, every 250 ms, runs `showGamerTags()`:

1. `GetActivePlayers()` within 300 m of the player's coordinates.
2. For each player: no cached tag, a different cached ped (the ped changes when a player leaves and
   re-enters the networked area), or `IsMpGamerTagActive(tag)` false (pause menu) means
   `CreateFakeMpGamerTag(ped, '[<server id>] <name>', false, false, 0)`; the name is cut to 75 characters.
   Only 5 arguments are passed (clan tag 0, no clan flag). The result is cached with the ped.
3. Within `txAdmin-menuPlayerIdDistance` (default 150 m): visibility 3; if the player talks, secondary
   icon `SPEAKER` and colour `COLOR_YELLOWSTRONG`, else secondary icon nil and colour 0. Outside: visibility 0
   (the tag stays allocated).
4. Toggling off removes each cached tag that is still active with
   `REMOVE_MP_GAMER_TAG(Citizen.PointerValueIntInitialized(tag))` and empties the cache.

What it shows: the name is fixed at creation; level 3 draws the name and a health bar nobody sets, so
the engine supplies it; removal takes a pointer to an int; a tag can die silently (pause menu), so the
caller polls.

## The game's sequences

**Player tags** (`net_main_offline.c`, run per player slot, handle kept per player index): create when
`IS_MP_GAMER_TAG_ACTIVE` is false, never during the pause menu and at most once per frame; the name is
`GET_PLAYER_NAME`, overridden by a per-slot string; clan data from `NETWORK_CLAN_PLAYER_GET_DESC`
(first boolean `desc.f_12 == 0`, second `desc.f_11 == 1`, tag `desc.f_9`, flag `desc.f_17`). A ped
override uses `CREATE_FAKE_MP_GAMER_TAG`, the default `_CREATE_MP_GAMER_TAG`; then top icon
`GENERIC_PLAYER` and the slot's type. If `!_IS_MP_GAMER_TAG_ACTIVE_ON_ENTITY(tag, ped)` the slot is reset
(`REMOVE_MP_GAMER_TAG(&handle)`) and created again next frame.

Top icon priority: `REVIVE` (target incapacitated), `DEADEYE` (deadeye flag), a decor-supplied icon,
`POSSE_LEADER`, else `GENERIC_PLAYER`. Visibility 0 to 3 comes from the HUD slots 21, 54 and 55, a
per-slot override, the distance, whether the local player aims at, lassos or melee targets the player
(3 for a player, 2 for an entity), mount or vehicle, the tutorial session, posse membership, tuning
distances `Global_1901671.f_100.f_5..f_11`, tracked ped visibility and `IS_SPHERE_VISIBLE`.

Applying a level: 0 sets visibility 0. 1 sets visibility 1, the top icon and the common set. 2 and 3 set
the visibility, the top icon, the common set and `_0xEF7AB1A0E8C86170`. The common set: `SET_MP_GAMER_TAG_NAME`
(a var string `GAMERTAG_DEFENSIVE_PLAYER` = "~COLOR_WHITE~↕~s~ ~1p~" with a defensive-mode arrow, else the
plain name), `_SET_MP_GAMER_TAG_COLOUR` (only when it changed), the revive icon enable or disable,
`SET_MP_GAMER_TAG_BIG_TEXT`, `_SET_MP_GAMER_TAG_NAME_POSSE` (from `NETWORK_GET_GANG_ID` and
`NETWORK_IS_GANG_ACTIVE`) and `_SET_MP_GAMER_TAG_SECONDARY_ICON` (`SPEAKER` or a decor icon). Removal checks
`IS_MP_GAMER_TAG_ACTIVE`, then `REMOVE_MP_GAMER_TAG(&handle)` and zeroes the cached fields.

**Entity tag with a name** (`net_fetch.c`): if active, only update. A ped gets
`CREATE_FAKE_MP_GAMER_TAG(ped, name, false, false, "", 0)`; anything else `_CREATE_MP_GAMER_TAG_ON_ENTITY(entity, name)`
and type 342524734 (a hash whose name is not known). Then colour, top icon and visibility. Dead Drop
(`fme_dead_drop.c`) and Hot Property use the entity create with types `DEADDROP` and `HOTPROPERTY`; the minigame
seat names (`tg_p.c`) use `CREATE_FAKE_MP_GAMER_TAG(ped, name, true, false, "", 0)`, visibility 2, top icon
`GENERIC_PLAYER`, type `MINIGAMES`, colour `COLOR_WHITE`.

**Player horse tag** (`net_stable_mount.c`): `CREATE_FAKE_MP_GAMER_TAG(horse, name, true, false, "", 0)`, top icon
`PLAYER_HORSE` (`PLAYER_HORSE_TEMP` for a temporary mount), colour `COLOR_FRIENDLY`, then per tick visibility 0
while the player is on the transport, else the same chooser as for players; the visibility is set only when the
level changed. `SET_MP_GAMER_TAG_NAME` renames it.

**Story** (`bjack_sp.c`, `poker_sp.c`, `industry3.c`): table seats use `IS_MP_GAMER_TAG_ACTIVE`, type, top icon,
secondary icon and `REMOVE_MP_GAMER_TAG(&h)`; the create is not in the scripts (the engine's table code makes
the tags). Not a model for a mod.

## Hashes the scripts use

| What | Values |
| --- | --- |
| Visibility | 0 NONE (nothing), 1 ICON (the top icon only), 2 SIMPLE (name, icons), 3 COMPLEX (name, health bar, posse name, big text). Which parts each of 2 and 3 shows is unverified |
| Type | `GENERIC_PLAYER`, `DEADDROP`, `HOTPROPERTY`, `MINIGAMES`, 342524734 and 0 (the story scripts) |
| Top icon | `GENERIC_PLAYER`, `POSSE_LEADER` (GXT "Leader"), `REVIVE`, `DEADEYE`, `PLAYER_HORSE`, `PLAYER_HORSE_TEMP`, `GENERIC_OBJECTIVE`. The widget's texture dictionary is `overhead` and the revive icon `OVERHEAD_REVIVE`; the hash is probably a texture name in it |
| Secondary icon | `SPEAKER`, `TROPHY` (the database's `THROPY` draws nothing), or a decor-supplied hash |
| Colour | `eColor` entries: `COLOR_WHITE` (self, minigame seats), `COLOR_FRIENDLY` (default and horse), `COLOR_POSSE_ENEMY`, `COLOR_POSSE_NEUTRAL`, `COLOR_NOTORIETY_LOW`, `_MEDIUM`, `_HIGH`, `COLOR_WINNING_PLAYER`, `COLOR_YELLOWSTRONG` (txAdmin's talking colour; not in the scripts read). 0 resets |

The host movie `GamerTags` has a visibility behavior on `HUD_VISIBILITY_SLOT_MP_GENERIC_HUD`, so hiding that HUD
slot hides every tag.

## UI files

- `gamer_tag_host_ymt.xml`: movie `GamerTags` (`UIOBJECT_SCENE_MP`, depth 9, safe frame), `VB_Gamertags` binds
  `Visible` to `GamerTagManager.Visible`; `Gamertags_Host` creates one `gamertag` item per entry of the
  databinding list `GamerTagManager.GamerTags`. It is instanced by `mp_hud_generic_root_ymt.xml`.
- `gamer_tag_template_ymt.xml` (one tag): `GamerTagIndex` (feeds `uiGamerTagPositionBehavior`, which places the
  tag over the head), `Visibility.TagVisible`, `IconVisible`, `SecondaryIconVisible`, `NameVisible`,
  `HealthVisible`, `PosseNameVisible`, `BigTextVisible`, `ReviveIconVisible`, `BlipName` (top icon),
  `SecondaryBlipName`, `PlayerName`, `NameAllowsLocalizedCharacters`, `PosseName`,
  `PosseNameAllowsLocalizedCharacters`, `BigText`, `HealthPercentage`, `RevivePercentage` and `Color`, from which
  every part takes its color.
- Inferred mapping (unverified): the visibility level sets the `Visibility.*` flags, top icon sets `BlipName`,
  secondary icon `SecondaryBlipName`, name `PlayerName`, posse name `PosseName`, big text `BigText`, colour
  `Color`, revive enable `ReviveIconVisible`. The engine owns the list, so don't write it; reading it through
  `NativeLib.Natives.Databinding` could confirm the fields.

## Unknowns

1. What a type changes in the drawn tag.
2. The full list of top icons in `overhead`, and whether an invalid hash draws nothing.
3. Where the health bar value comes from (probably the tagged ped's health, engine side) and whether it works on
   a non-ped.
4. What each visibility level shows.
5. Whether the creates work on any ped (NPCs, non-networked) and the maximum number of tags (the scripts keep up
   to 32 player slots).
6. Whether the name accepts a GXT or var string with color codes (likely, from `GAMERTAG_DEFENSIVE_PLAYER`).
7. What the clan arguments draw, and whether a tag draws without a clan.
8. Whether `REMOVE_MP_GAMER_TAG` zeroes the id and whether the plain int works (the library uses the pointer).
9. Whether free-roam RedM has the MP HUD root, and the HUD slot gating (txAdmin shows it works on RedM servers).
10. The cause of a tag vanishing with the pause menu or a ped change.
11. Whether a tag draws over the local player's own ped.
12. Whether the colour takes a hash that is not an `eColor` entry.
13. Whether `_SET_MP_GAMER_TAG_UNK_ALLOW_LOCALIZED` does anything (the widget has `NameAllowsLocalizedCharacters`).

## Verified in game

Run 2026-12-03 on b1491 with frozen `a_m_m_valtownfolk_01` peds, a scripted camera and screenshots,
through `NativeLib.Natives.GamerTag`, `NativeLib.GamerTag` and `example-gamertags`.

| Wrapper | Result | Observed |
| --- | --- | --- |
| `CreateForPed` | PASS | Returns 1 to 96, 0 when full. Defaults: no icon, white, level from the slot. The clan arguments (a clan tag, either boolean, flag 1) draw nothing |
| `CreateForPlayer` | PASS | `PlayerId()` gives a tag over the own ped, visible in third person |
| `CreateOnEntity` | PASS | A prop gets the `GENERIC_OBJECTIVE` icon, the name and a full health bar at level 3 |
| `Remove` | PASS | The pointer form deactivates the tag at once. A plain int raises "exception at address ..." (caught by pcall, no crash) and the tag stays |
| `IsActive`, `IsActiveOnEntity` | PASS | True after create; false after Remove and after the ped dies; true at level 0 and through the pause menu; the entity check is false for another entity |
| `SetVisibility` | PASS | 0 nothing (still active), 1 the top icon and the big text (nothing without an icon), 2 the icons, name and big text, 3 adds the health bar and the posse name below it; 9 clamps to 3. **Clears the secondary icon** |
| `SetType` | UNCLEAR | Accepted; `GENERIC_PLAYER`, `DEADDROP`, `HOTPROPERTY`, `MINIGAMES` and 0 changed nothing visible on a ped or a prop tag |
| `SetColour` | PASS | Recolours every part, after about a second. `WHITE` and `FRIENDLY` white, `POSSE_ENEMY`, `NOTORIETY_HIGH` and `RED` red, `POSSE_NEUTRAL` and `NOTORIETY_LOW` dark blue, `NOTORIETY_MEDIUM` pink, `WINNING_PLAYER` and `YELLOWSTRONG` yellow; an invalid hash **magenta**; 0 white |
| `SetName` | PASS | Drawn as written, in capitals; `~COLOR_RED~` codes work; a label key is **not** resolved (it shows the key); a var string works |
| `SetPosseName` | PASS | The line under the bar at level 3; "" clears it |
| `SetBigText` | PASS | Above the icon at levels 1 to 3; "" clears it; hidden by the revive icon at level 2 |
| `SetTopIcon` | PASS | `GENERIC_PLAYER` dot, `POSSE_LEADER` star, `REVIVE` plus, `DEADEYE` eye with an X, `PLAYER_HORSE` grey horse, `PLAYER_HORSE_TEMP` white horse, `GENERIC_OBJECTIVE` chevron; an invalid hash, nil or false draws nothing without an error |
| `SetSecondaryIcon` | PASS | `SPEAKER` left of the name, `TROPHY` a trophy; `THROPY` nothing; nil or 0 clears it |
| `EnableReviveIcon` | PASS | A plus in a magenta ring replaces the top icon and **hides the health bar**; clears the secondary icon |
| `DisableReviveIcon` | PASS | The normal look is back; clears the secondary icon |
| `SetAllowLocalized` | UNCLEAR | true and false look the same: accents draw either way, Cyrillic draws, CJK is boxes either way |

**Facts that answer the unknowns above**

- Limit: 96 slots (ids 1 to 96; the 97th create returns 0). 41 tags on 41 entities all drew at once; with
  45 tags on 2 peds only the newest on each drew. Two tags on one prop both drew and overlapped.
- Slot reuse: a new tag in a freed slot starts with the old tag's colour, icons, posse name and big text.
  `NativeLib.GamerTag` resets every field when it creates a tag.
- The secondary icon is cleared by `SetVisibility`, `EnableReviveIcon` and `DisableReviveIcon` and kept by
  every other setter. `NativeLib.GamerTag` applies level and revive first and the secondary icon last, and
  sets it again after any level or revive change.
- Health: the bar follows the ped's health (30 of 75 drew about 40 percent); a prop's bar is full.
- Own ped: a tag over the player's own ped draws.
- The game removes a tag when its ped dies, even with the revive icon on, and a dead ped gets none.
  `NativeLib.GamerTag` does not re-create the tag of a dead target (`IsEntityDead`) and re-creates it with
  all stored fields once the target lives; it still drops the tag when the entity no longer exists.
- Pause menu: tags are hidden while it is open and the same handles are active after it closes; nothing is
  re-created.
- HUD: `DisplayHud(false)` hides every tag. `_GET_HUD_VISIBILITY_SLOT_STATE` for slots 21, 54 and 55 read 0
  normally and 2 after `DisplayHud(false)`; which slot is the tags' own was not isolated.
- Types: `fme_hot_property.c` sets `HOTPROPERTY` right after creating an entity tag, yet no type showed any
  difference: UNCLEAR.
- `NativeLib.GamerTag`: Show, ShowOnEntity, Update, Hide, IsShown, Remove and RemoveAll PASS; the 250 ms
  check re-created a killed game tag within 600 ms under the same id and dropped the tag when its prop was
  deleted; stopping the resource removed its tags. `/gamertags` (tags over three NPCs and the own ped, every
  look subcommand, talk, off) showed no flicker over 12 s.
- Shared slots: the 96 slots are shared with raw callers (for example the player names overlay of
  `example-admin-menu`). When the game drops a tag and another creator is given its slot, the first holder must
  forget it: `NativeLib.GamerTag` clears the handle of every other tag holding a slot it just created, as the
  game's own script does, and removes a slot only while it is active on the tag's own target.
