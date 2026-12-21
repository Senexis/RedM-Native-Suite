# Debugging

Every suite resource prints its warnings to the F8 console (on the client) or the server console,
under its own name: `[NativeShop]`, `[NativeEmotes]`, `[NativeSatchel]` and so on. A warning says
what is wrong and what the resource did about it, with the details on the lines below. A warning
prints once per session of the resource: the same warning with the same details again (a server
callback that fails the same way twice, a menu built again) prints nothing more.

## Convars

Each resource reads its own convars, named after it (`native_abilities_`, `native_bounties_`, `native_business_`, `native_camera_`, `native_catalog_`, `native_crafting_`, `native_death_`, `native_documents_`, `native_emotes_`, `native_fasttravel_`, `native_fishing_`, `native_honor_`, `native_hub_`, `native_hud_`, `native_huntmap_`, `native_inspect_`, `native_leaderboard_`, `native_ledger_`, `native_lobby_`, `native_location_`, `native_locker_`, `native_map_`, `native_minigames_`, `native_missioninfo_`, `native_objectives_`, `native_playermenu_`, `native_playstyle_`, `native_quickselect_`, `native_rank_`, `native_rewards_`, `native_roles_`, `native_satchel_`, `native_shelf_`, `native_shop_`, `native_stats_`, `native_tithing_`, `native_translate_`, `native_wanted_`):

| Convar | Meaning |
| --- | --- |
| `<resource>_debug 1` | Debug mode: warnings about things that work but are probably not meant, and handlers that run longer than `slowWarningMs` before their first `Wait`. |
| `<resource>_trace 1` | Prints the resource's own steps, to follow in the console what happened and in which order. |
| `<resource>_damage_check` | How the `damage` [interrupt](./interrupts#how-each-check-is-noticed) notices damage. |
| `<resource>_combat_check` | What the `combat` interrupt counts as combat. |
| `<resource>_language` | The language of texts the resource's server side shows. |

Set them with `setr` in `server.cfg`, such as `setr native_emotes_debug 1`, or in the client
console. A resource's own API can also turn debug mode on from script, such as
`NativeEmotes.SetDebug(true)`.

## Each resource's tools

| Resource | Its debugging page |
| --- | --- |
| `native-abilities` | [Debugging](/abilities/guide/debugging) |
| `native-bounties` | [Debugging](/bounties/guide/debugging), with `/native_bounties` |
| `native-business` | [Debugging](/business/guide/debugging), with `/native_business state` |
| `native-camera` | [Debugging](/camera/guide/debugging), with `/native_camera` |
| `native-catalog` | [Debugging](/catalog/guide/debugging) |
| `native-crafting` | [Debugging](/crafting/guide/debugging) |
| `native-death` | [Debugging](/death/guide/debugging), with `/native_death` |
| `native-documents` | [Debugging](/documents/guide/debugging), with `/native_documents state` |
| `native-emotes` | [Debugging](/emotes/guide/debugging), with `/native_emotes` |
| `native-fasttravel` | [Debugging](/fasttravel/guide/debugging), with `/native_fasttravel state` |
| `native-fishing` | [Debugging](/fishing/guide/debugging), with `/native_fishing` |
| `native-honor` | [Debugging](/honor/guide/debugging), with `/native_honor state` |
| `native-hub` | [Debugging](/hub/guide/debugging), with `/native_hub state` |
| `native-hud` | [Debugging](/hud/guide/debugging), with `/native_hud state` |
| `native-huntmap` | [Debugging](/huntmap/guide/debugging), with `/native_huntmap` |
| `native-inspect` | [Debugging](/inspect/guide/debugging), with `/native_inspect` |
| `native-leaderboard` | [Debugging](/leaderboard/guide/debugging), with `/native_leaderboard state` |
| `native-ledger` | [Debugging](/ledger/guide/debugging), with `/native_ledger` |
| `native-lobby` | [Debugging](/lobby/guide/debugging), with `/native_lobby state` |
| `native-location` | [Debugging](/location/guide/debugging), with `/native_location` |
| `native-locker` | [Debugging](/locker/guide/debugging), with `/native_locker state` |
| `native-map` | [Debugging](/map/guide/debugging), with `/native_map state` |
| `native-minigames` | [Debugging](/minigames/guide/debugging), with `/native_minigames` |
| `native-missioninfo` | [Debugging](/missioninfo/guide/debugging), with `/native_missioninfo` |
| `native-objectives` | [Debugging](/objectives/guide/debugging), with `/native_objectives state` |
| `native-playermenu` | [Debugging](/playermenu/guide/debugging), with `/native_playermenu` |
| `native-playstyle` | [Debugging](/playstyle/guide/debugging), with `/native_playstyle` |
| `native-quickselect` | [Debugging](/quickselect/guide/debugging) |
| `native-rank` | [Debugging](/rank/guide/debugging), with `/native_rank state` |
| `native-rewards` | [Debugging](/rewards/guide/debugging) |
| `native-roles` | [Debugging](/roles/guide/debugging) |
| `native-satchel` | [Debugging](/satchel/guide/debugging) |
| `native-shelf` | [Debugging](/shelf/guide/debugging), with `/native_shelf state` |
| `native-shop` | [Debugging](/shop/guide/debugging): validation, debug mode, tracing, performance |
| `native-stats` | [Debugging](/stats/guide/debugging), with `/native_stats state` |
| `native-tithing` | [Debugging](/tithing/guide/debugging), with `/native_tithing state` |
| `native-translate` | [Debugging](/translate/guide/debugging), with `/native_translate` |
| `native-wanted` | [Debugging](/wanted/guide/debugging), with `/native_wanted` |

## Common problems

| You see | It means |
| --- | --- |
| `native-lib isn't installed or isn't started before this resource.` | Start `native-lib` before the suite's resources in `server.cfg`. |
| An open refused with `"disabled"` | A resource turned every suite UI off. See [Turning every UI off](./interrupts#turning-every-ui-off). |
| An open refused with a check's name, such as `"water"` | That [interrupt](./interrupts) holds. Change it with `NativeLib.SetInterrupt` in the resource's `config.lua`, or for one open. |

## Reporting a bug

When the console doesn't explain it, [open a bug report](https://github.com/Senexis/RedM-Native-Suite/issues/new?template=bug_report.yml).
The form asks for the resources involved, the suite version and which zip you installed, the
server and game builds, and the steps to reproduce. Turn on the resource's `_debug` and `_trace`
convars before reproducing it, and paste what the F8 console and the server console printed, with
the output of the resource's state command (such as `/native_shop state`) when its UI stops
responding.
