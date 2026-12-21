# Shared library

How the suite shares code: what `native-lib` holds, what stays in each resource, and the repo
layout. The library's contract is [spec/lib.md](../spec/lib.md); integrators read the docs site's
[library section](../site/lib/).

## The suite

One repository holds the library, `native-shop` and every other suite resource (Senexis,
2026-10-24). The older repos (`Senexis/RedM-Native-MP-Hud`, `RedM-Native-Emotes`,
`RedM-Native-Abilities`, `RedM-Native-Rewards`, `RedM-Native-Satchel`, `RedM-Native-Catalog`)
are reference only, as v1 is: never pushed to, and only the game's natives and names carry over.
Every project rule applies to every resource: code style, translations, game text keys first,
the docs site, `/test_...` commands, merging and testing.

`native-shop`'s way of doing things is the model, with one exception: every buffer uses
gottfriedleibniz's `dataview.lua` (`native-lib/shared/dataview.lua`), the shop included.

## How resources use the library

`native-lib` is both include files and a running resource:

- **Include files** (`client_script "@native-lib/client/init.lua"`, `server_script
  "@native-lib/server/init.lua"`) load helpers, enums, game text, formats, the UI and game event
  readers, flows, apps, `Bind`, interrupts, `AppSession`, feeds, prompts, `Records` (what a
  resource keeps for its screens) and `Screens` (a worker thread's HUD context and work, and the
  keys resources set) into the consumer's own Lua state. Per-frame work runs on these copies, never
  through exports.
- **The service** (`service/client.lua`) holds what must be one per player: the language and
  units picks, every resource's player settings, which resources turned the suite's UIs off and
  which hide the game's wallet. Each library copy asks it once through an export and then hears
  its `native-lib:*` events.

Rules:

- **One global per resource.** Everything the library loads hangs off `NativeLib`; each resource
  adds only its own namespace table (see [code-style.md](code-style.md)).
- **Names stay per resource.** The library takes each consumer's name for its log prefix,
  convars (`native_<name>_debug`, `native_<name>_trace`), KVP keys and server events. Only
  settings that really are one per player (language, units) use the library's own names.
- **Settings are methods.** Each resource's `config.lua` calls the `NativeLib.Set*` methods it
  changes; there is no library config file (see [history.md](history.md#library-settings)).
- **Code moves into the library only when two or more resources repeat it**, and a better
  approach found in one resource goes to all of them through the library.
- **Only UI plumbing.** Server stores, saving, charging and buying stay out of the library and
  out of the suite resources; the examples hold them ([ui-only.md](ui-only.md)).
- **The library doesn't arbitrate the screen.** Resources ask the game, through the app helper
  (`CAN_LAUNCH_UIAPP_BY_HASH_WITH_ENTRY`, `IS_UIAPP_RUNNING_BY_HASH`); there is no registry of
  who owns the screen.
- **Logs are per resource and short.** `Util.Warn` prints a warning identical to one already
  printed (message and details) only once per resource session, so a server callback that fails
  the same way twice warns once (rows 1, RD18). Server callback audits print under the calling
  resource's log name: `[BaseDemos] Audit: <name> (<id>) used ring []: ok (Rung once)`, the
  arguments as a list, then ok, refused and so on with the answer's text (rows 1, RD12).
- **API files share their helpers through the library.** An `api.lua` runs in the resource that
  loads it, so it loads `NativeLib` there first (unless the resource has it) and takes its helpers
  from `NativeLib.ApiHelpers`: the exports, the warning and error lines, registering with the core,
  the listener registry and the `Set<Key>`/`Get<Key>` indexes. It uses none of the core's own
  modules.

## Repo layout

```
resources/native-lib/    the shared library
resources/native-*/      the suite resources, one folder each
resources/[examples]/    demos and examples, each depending on the resources it shows
tools/                   format, lint, style, generators, bundle, release (one set for the suite)
docs/                    notes, spec, testing, the docs site (one section per resource)
```

`@native-x/...` include paths and resource names are resource-relative, so they don't name
`resources/`. Every manifest carries the same suite version, which `tools/release.lua` bumps
together; the library checks a consumer's minimum version at start. Releases ship three zips: the
split resources, the same resources as one all-in-one `native-suite`
([releases.md](../releases.md#the-all-in-one-resource)), and the examples.
