# Installing the Suite

## Download

Each [release](https://github.com/Senexis/RedM-Native-Suite/releases) has three zips (one
version for all of the suite):

| Zip | Pick it if |
| --- | --- |
| `native-suite-x.y.z-split.zip` | You want each suite resource as a resource of its own, and to start only the ones you use. |
| `native-suite-x.y.z-all-in-one.zip` | You want one resource, `native-suite`, for all of the suite's UI. Recommended for production servers (see [Restarting resources](#restarting-resources)). See [All in one](#all-in-one). |
| `native-suite-x.y.z-examples.zip` | You want the demos and example resources, to learn or test. They work with either of the other two. |

::: danger Never put the examples on a live server
The examples are made for learning and testing, not for players. They hand out things for free
that change gameplay for the player and for everyone around them, such as weapons, horses and
items, and some change the world itself. On a server with players, leave the examples zip out,
or remove the `[examples]` folder before you start the server.
:::

The split zip holds these folders:

| Folder | What it is |
| --- | --- |
| `native-lib/` | The shared library. Every suite resource needs it. |
| **Shops & Storage** | |
| `native-catalog/` | [Native Catalog](/catalog/): the game's catalog book. |
| `native-crafting/` | [Native Crafting](/crafting/): the game's crafting menu. |
| `native-locker/` | [Native Locker](/locker/): the game's weapon locker. |
| `native-satchel/` | [Native Satchel](/satchel/): the game's satchel. |
| `native-shelf/` | [Native Shelf](/shelf/): the game's store shelves, with their prompts and the examine card. |
| `native-shop/` | [Native Suite](/shop/): the game's shop UI. |
| **Wheels** | |
| `native-emotes/` | [Native Emotes](/emotes/): the game's emote wheel. |
| `native-quickselect/` | [Native Quick Select](/quickselect/): the game's weapon and item wheels. |
| **Camp & Business** | |
| `native-business/` | [Native Business](/business/): the game's trader and moonshine business HUDs. |
| `native-ledger/` | [Native Ledger](/ledger/): the camp ledger book, with contributions and upgrades. |
| `native-tithing/` | [Native Tithing](/tithing/): the game's tithing panel. |
| **Progression** | |
| `native-abilities/` | [Native Abilities](/abilities/): the game's ability cards. |
| `native-honor/` | [Native Honor](/honor/): the game's honor bar. |
| `native-hub/` | [Native Hub](/hub/): the game's online hub page, with its rewards tile, and its coupons page. |
| `native-rank/` | [Native Rank](/rank/): the game's rank bar in the weapon wheel. |
| `native-rewards/` | [Native Rewards](/rewards/): the game's season pass page. |
| `native-roles/` | [Native Roles](/roles/): the game's role cards and role progression pages. |
| `native-stats/` | [Native Stats](/stats/): the game's player stats screen. |
| **On-Screen HUD** | |
| `native-camera/` | [Native Camera](/camera/): the game's camera display, the camera roll and photo mode lines. |
| `native-location/` | [Native Location](/location/): the game's location bar, the place name at the bottom of the screen. |
| `native-objectives/` | [Native Objectives](/objectives/): the game's objective line and its step dots. |
| `native-playstyle/` | [Native Playstyle](/playstyle/): the game's passive icon, with a setter for each binding. |
| `native-wanted/` | [Native Wanted](/wanted/): the game's wanted display, the law's messages and the bounty hunter warning. |
| **Map & Travel** | |
| `native-bounties/` | [Native Bounties](/bounties/): the game's bounty board, its wanted and legendary bounty posters and its prompts. |
| `native-fasttravel/` | [Native Fast Travel](/fasttravel/): the game's fast travel menu. |
| `native-huntmap/` | [Native Hunt Map](/huntmap/): the game's hand-drawn hunt map, with its marked areas. |
| `native-map/` | [Native Map](/map/): blip cards, zone tags and the footer on the game's pause map. |
| **Matches & Lobbies** | |
| `native-hud/` | [Native HUD](/hud/): the game's multiplayer match HUD. |
| `native-leaderboard/` | [Native Leaderboard](/leaderboard/): the game's match leaderboard and results screen. |
| `native-lobby/` | [Native Lobby](/lobby/): the game's pre-match lobbies menu. |
| `native-minigames/` | [Native Minigames](/minigames/): the game's table game HUD for poker, dominoes and five finger fillet. |
| `native-missioninfo/` | [Native Mission Info](/missioninfo/): the game's mission info screen. |
| `native-playermenu/` | [Native Player Menu](/playermenu/): the game's Red Dead Online player menu. |
| **Cards & Screens** | |
| `native-death/` | [Native Death](/death/): the game's death screen and its respawn prompts. |
| `native-documents/` | [Native Documents](/documents/): the player journal's pictures and gang takes, and newspaper editions, on their props. |
| `native-fishing/` | [Native Fishing](/fishing/): the game's fish info card. |
| `native-inspect/` | [Native Inspect](/inspect/): the game's weapon inspect card. |
| `native-translate/` | [Native Translate](/translate/): the game's translation overlay. |

The examples zip holds `[examples]/`: an example resource for each resource. A resource with more
than one has a folder of its own, such as `[examples]/[shop]/` with the shop's demos and store
examples.

## Server setup

Put `native-lib` and the resources you want in your resources folder, and start the library
first, then the suite's resources, then anything that uses them:

```
ensure native-lib

# The catalog needs these two, so they start before it
ensure native-shop
ensure native-translate

# Shops & Storage
ensure native-catalog
ensure native-crafting
ensure native-locker
ensure native-satchel
ensure native-shelf

# Wheels
ensure native-emotes
ensure native-quickselect

# Camp & Business
ensure native-business
ensure native-ledger
ensure native-tithing

# Progression
ensure native-abilities
ensure native-honor
ensure native-hub
ensure native-rank
ensure native-rewards
ensure native-roles
ensure native-stats

# On-Screen HUD
ensure native-camera
ensure native-location
ensure native-objectives
ensure native-playstyle
ensure native-wanted

# Map & Travel
ensure native-bounties
ensure native-fasttravel
ensure native-huntmap
ensure native-map

# Matches & Lobbies
ensure native-hud
ensure native-leaderboard
ensure native-lobby
ensure native-minigames
ensure native-missioninfo
ensure native-playermenu

# Cards & Screens
ensure native-death
ensure native-documents
ensure native-fishing
ensure native-inspect

ensure my-resource
```

Only start what you use: each suite resource needs `native-lib`, and none needs another, except
that the catalog needs `native-translate` for Read and `native-shop` for items that open or
customize with shop menus (start both before `native-catalog`), and the emote wheel's example
uses `native-shop` for its Manage menu. A suite resource started without the library prints that
`native-lib` isn't installed or isn't started before it.

### Restarting resources

A client downloads a resource's changed files when the resource restarts. If a resource that
includes another resource's files (every suite resource includes `native-lib`, and the examples
include the suite resource they show) starts on the client while that resource's changed files are
still downloading, the client starts it without its files and keeps it that way until it is
restarted again. The race hits any resource that others include, not only `native-lib`.

The split and examples zips have a guard for this: each resource that includes another's files runs
a `dep_guard.lua` after those includes. A resource started meanwhile prints one line, such as
`native-shop did not load on this client`, and stays idle, so you know to restart the resource it
names, then the resources that depend on it. The [all-in-one zip](#all-in-one) has no resource to
download separately, so the race can't happen and it has no guard. Use it on a production server,
where resources aren't restarted one by one.

The guard makes the resource inert, so almost everything after it runs quietly. A resource that uses
a library's number in load-time code, such as a numeric `for` limit, can still print one error while
the library is missing, because a number can't be replaced by the guard's stand-in.

The guard is not in a git checkout of the repository. To add it to the resources of a checkout
(for example to test it), run the generator on the folder, and run it with `--remove` to take it out
again before you commit:

```sh
lua5.4 tools/gen_guard.lua resources
lua5.4 tools/gen_guard.lua --remove resources
```

While developing, restart in this order:

1. Restart the changed library alone (`native-lib`, `native-shop` or any other resource others
   include).
2. Wait until the client has started it: its log shows `Creating script environments for <name>`.
3. Restart the resources that depend on it.

Tools that restart a resource's dependents right away defeat this order, because the dependents
start while the library's files are still downloading.

## Examples

The examples zip's resources each need the suite resource they show, so start them after the
suite (or after `native-suite`). To start every one of them:

```
ensure base-demos
ensure example-admin-menu
ensure example-general-store
ensure example-gunsmith
ensure example-moonshiner
ensure example-stables
ensure example-tailor
ensure example-train-station
ensure example-world-states
ensure example-abilities
ensure example-bounties
ensure example-business
ensure example-camera
ensure example-catalog
ensure example-crafting
ensure example-death
ensure example-documents
ensure example-emotes
ensure example-fasttravel
ensure example-feed
ensure example-fishing
ensure example-gamertags
ensure example-prompts
ensure example-honor
ensure example-hub
ensure example-hud
ensure example-huntmap
ensure example-inspect
ensure example-leaderboard
ensure example-ledger
ensure example-lobby
ensure example-location
ensure example-locker
ensure example-map
ensure example-minigames
ensure example-missioninfo
ensure example-objectives
ensure example-playermenu
ensure example-playstyle
ensure example-quickselect
ensure example-rank
ensure example-rewards
ensure example-roles
ensure example-satchel
ensure example-shelf
ensure example-stats
ensure example-tithing
ensure example-translate
ensure example-wanted
```

## All in one

The all-in-one zip holds one folder, `native-suite`, with every resource of the suite inside it.
Put it in your resources folder and start it before anything that uses it:

```
ensure native-suite

ensure my-resource
```

Your resources don't change: `native-suite` stands in for every suite resource by name, so
`dependency "native-shop"`, `client_script "@native-shop/client/api.lua"` and
`exports["native-shop"]` all work as with the split resources. Inside it, each resource keeps
its own name, config, events, convars and saved values, as if it were a resource of its own.

- Every suite resource runs, including the ones nothing uses. A resource that isn't used stays
  idle, but if you only use one or two, the split zip lets you leave the rest out.
- Never install the split resources next to `native-suite`: start one or the other.
- Keep the folder named `native-suite`.
- Each resource's config is in its own folder inside `native-suite`, such as
  `native-suite/native-shop/client/config.lua` (the [table below](#configuration) without the
  `native-suite/` in front).
- What players saved, such as their language pick and remembered menu values, is kept per
  resource, so it starts fresh when you switch between the split resources and the bundle.
- `restart native-suite` restarts every suite resource at once; there's no restarting just one.

## Versions

Every resource of a release carries the same version, so update them all together. Each
release lists what changed in the [changelog](/changelog). Releases follow semantic versioning:
a major version bump means a change that breaks resources using an API.

## Configuration

Each resource has its own config file. A [library setting](./settings) changed there, with its
method such as `NativeLib.SetInterrupt("mounted", true)`, changes it for that resource only, so
two resources can be set differently:

| Resource | Config file |
| --- | --- |
| `native-abilities` | `native-abilities/config.lua` |
| `native-bounties` | `native-bounties/config.lua` |
| `native-business` | `native-business/client/config.lua` |
| `native-camera` | `native-camera/config.lua` |
| `native-catalog` | `native-catalog/config.lua` |
| `native-crafting` | `native-crafting/config.lua` |
| `native-death` | `native-death/config.lua` |
| `native-documents` | `native-documents/config.lua` |
| `native-emotes` | `native-emotes/client/config.lua` |
| `native-fasttravel` | `native-fasttravel/config.lua` |
| `native-fishing` | `native-fishing/config.lua` |
| `native-honor` | `native-honor/config.lua` |
| `native-hub` | `native-hub/config.lua` |
| `native-hud` | `native-hud/client/config.lua` |
| `native-huntmap` | `native-huntmap/config.lua` |
| `native-inspect` | `native-inspect/config.lua` |
| `native-leaderboard` | `native-leaderboard/config.lua` |
| `native-ledger` | `native-ledger/config.lua` |
| `native-lobby` | `native-lobby/config.lua` |
| `native-location` | `native-location/config.lua` |
| `native-locker` | `native-locker/config.lua` |
| `native-map` | `native-map/config.lua` |
| `native-minigames` | `native-minigames/config.lua` |
| `native-missioninfo` | `native-missioninfo/config.lua` |
| `native-objectives` | `native-objectives/client/config.lua` |
| `native-playermenu` | `native-playermenu/config.lua` |
| `native-playstyle` | `native-playstyle/config.lua` |
| `native-quickselect` | `native-quickselect/config.lua` |
| `native-rank` | `native-rank/config.lua` |
| `native-rewards` | `native-rewards/config.lua` |
| `native-roles` | `native-roles/config.lua` |
| `native-satchel` | `native-satchel/config.lua` |
| `native-shelf` | `native-shelf/config.lua` |
| `native-shop` | `native-shop/client/config.lua` |
| `native-stats` | `native-stats/config.lua` |
| `native-tithing` | `native-tithing/config.lua` |
| `native-translate` | `native-translate/config.lua` |
| `native-wanted` | `native-wanted/config.lua` |
