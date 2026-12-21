# Installation

## Download

Each [release](https://github.com/Senexis/RedM-Native-Suite/releases) has three zips (one
version for all of the suite):

| Zip | Pick it if |
| --- | --- |
| `native-suite-x.y.z-split.zip` | You want each suite resource as a resource of its own. |
| `native-suite-x.y.z-all-in-one.zip` | You want one resource, `native-suite`, for all of the suite's UI, the shop included ([All in one](/lib/guide/installation#all-in-one)). |
| `native-suite-x.y.z-examples.zip` | You want the demos and example resources, to learn or test. |

::: danger Never put the examples on a live server
The examples are made for learning and testing, not for players. They hand out things for free
that change gameplay for the player and for everyone around them, such as weapons, horses and
items, and some change the world itself. On a server with players, leave the examples zip out,
or remove the `[examples]` folder before you start the server.
:::

See [Installing the Suite](/lib/guide/installation) for every resource in them. From the split
zip, for the shop you need:

| Folder | What it is |
| --- | --- |
| `native-lib/` | The shared library the core (and every suite resource) is built on. |
| `native-shop/` | The core resource. Every resource that uses Native Suite needs it. |
| `[examples]/[shop]/base-demos/` | In the examples zip: a tour of every feature, written only against the public API. |
| `[examples]/[shop]/example-*/` | In the examples zip: small example resources such as a general store, gunsmith, stables, tailor, train station, moonshiner, an admin menu and world states. |

## Server setup

1. Put `native-lib` and `native-shop` in your resources folder (or `native-suite` from the
   all-in-one zip). For the demos and examples, add the `[examples]` folder from the examples
   zip too (brackets included). The shop's demos and examples are in `[examples]/[shop]/`.
2. In `server.cfg`, start the library, then the core, before anything that uses them:

   ```
   ensure native-lib
   ensure native-shop
   ensure base-demos   # only with the examples
   ```

   With the all-in-one zip, `ensure native-suite` takes the place of the first two lines.

3. Restart the server and join.

## Trying the demos

- `/demos` opens the demos, and so does holding the photo mode key until the **Shop Demos**
  prompt fills.
- `/demos <menu id>` opens any demo menu directly, for example `/demos scene_grid` or
  `/demos prompts`. `/demos help` lists its subcommands, such as `/demos card` and
  `/demos item`.
- The demos' **Settings** menu turns on walking, the orbit camera and debug warnings, and is
  saved between sessions.

## Trying the examples

`ensure` the examples you want after the core, for example `ensure example-general-store`. Each
has its own command and shows in `/demos examples`:

| Resource | Command |
| --- | --- |
| `example-general-store` | `/general_store` |
| `example-gunsmith` | `/gunsmith` |
| `example-stables` | `/stables` |
| `example-tailor` | `/tailor` |
| `example-train-station` | `/train_station` |
| `example-moonshiner` | `/moonshiner` |
| `example-admin-menu` | `/admin_menu` with `noclip`, `freecam` and `inspect` subcommands (needs the `adminmenu` ace: `add_ace group.admin adminmenu allow`); any player may send `/report` |
| `example-world-states` | `/world_states` (changing a state needs the `worldstates` ace) |
| `example-catalog` | `/catalog_example`, on [Native Catalog](/catalog/guide/installation#trying-the-example) (needs `native-catalog` started) |

::: details The admin menu
![The admin menu's root page: Players with a count badge, Reports, Yourself, Teleport, Horse & Vehicle, World, Server and Developer](/screenshots/shop/admin-menu.webp)
:::

Each example has its own `config.lua` with its command and the numbers a server would tune, and a
short README in [its folder](https://github.com/Senexis/RedM-Native-Suite/tree/main/resources/%5Bexamples%5D).

## Configuration

How the shop feels on your server (hold times, walking and the orbit camera by default, toast and
card timings, the counter camera) is set in `native-shop/client/config.lua`. See
[Configuration](/shop/reference/configuration) for every setting.

## Upgrading

Every release lists what changed in the [changelog](/changelog). Releases follow
semantic versioning: a major version bump means a change that breaks resources using the API.
