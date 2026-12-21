# History

Where v2 came from: what v1 was, what v2 set out to do, how it was built, and what is still open.
Per-run test results are in [in-game-results.md](in-game-results.md).

## v1

v1 (`Senexis/RedM-Native-Suite`, read at commit `fd0f6fc`) is a client-side RedM resource that
drives the game's own shop UI (`shop_menu`, entry `generic_shop`) from Lua tables instead of NUI.
It had static and generated menu trees, a data source for very long lists (a 10,000 row demo),
tabs, cross-tree links, seven prompts with built-in actions (`CLOSE`, `HIDE`, `BACK`, `ROOT`),
hold-to-exit, hide and restore, toasts that open a menu, `native_shop:*` events, exports, and an
item database fill (`Auto`).

How it was built, and what v2 avoids:

- Global modules loaded in manifest order, with `ShopUI` alone at 3,579 lines, and state spread
  over several modules that call each other freely.
- Functions crossed the export boundary as ids `cb_<n>` that were registered twice and never
  released; request ids were random and could collide; every getter and action was a blocking
  round trip; local events used `RegisterNetEvent`.
- Every runtime change went through a full menu refresh with faked focus events, and overrides
  lived in side tables with an export pair each. Changed text only showed with `*Dynamic` flags.
- Two public APIs (exports and events) that behaved differently, internal modules handed out as
  exports, validation off by default, and demos inside the core that used its globals.

Worth keeping, and kept in v2's own form: drain the UI event queue and act once per frame inside
`pcall`, closing on an error; lazy rows through the virtual collection; focus remembered on
return; hide and resume; short-hand for common prompts; cleanup when a consumer stops.

## v2's goals

Set by Senexis on 2026-10-16:

1. Built from scratch in the v2 repository; v1 is reference only and never pushed to. Only the
   game's natives and data names carry over. No v1 function, option, name, concept or demo is
   kept because v1 had it.
2. Consumers import one file, `@native-shop/client/api.lua`, from the core `native-shop`.
3. One stable, documented API with no internal modules leaking out.
4. Small modules with clear ownership of state.
5. Live updates: any option of a menu, item or panel can change at any time, written straight to
   the existing databinding entry.
6. No backwards compatibility with v1.
7. Basic demos only, testable in-game, in a separate resource that uses the public API.

Types are fixed only for data the game's UI files read; everything script-side is ours to shape.

## Build

1. **MVP verification resource** (2026-10-16 to 10-17): a throwaway resource that tried every
   UI file, row template, panel, prompt and UI event in-game, with live toggles per field, over
   13 runs. Removed 2026-10-19; the last version is
   [in the git history](https://github.com/Senexis/RedM-Native-Suite/tree/8f2aefb/docs/mvp).
2. **API spec** ([`docs/spec/api.md`](../spec/api.md)), approved 2026-10-17.
3. **Core, demos, store examples and README**, merged in PR #1 on 2026-10-18.
4. Later work, each as its own PR with a test set: the catalog book (#26), item database and
   gunsmith (#31), lean code (#32, #33), v1 style (#34 to #36), world states (#37), menu stalls
   and interrupts (#38), CI and releases (#39 to #41), and the demos moved to
   `[examples]/base-demos` (#42).

## UI-only resources

On 2026-10-25 Senexis set the rule that suite resources only facilitate the UI
([ui-only.md](ui-only.md)): "we don't care how actual UI progress is saved, we just want to
facilitate the UI, as little else as possible." native-abilities, native-roles and native-rewards
had been built with server stores, charge and refund hooks and server-decided buying, and native-lib
had grown `NativeLib.Hooks` and `NativeLib.Players` for them; those move into the examples. The
rule also asks for a handle with one setter per UI property and events that carry handles, as the
shop's items already work, with no property worked out from another (progress has a minimum and a
maximum rather than an XP ladder). Every resource was audited against it
and redesigned where it broke it ([ui-only.md](ui-only.md)).

## Library settings

On 2026-10-25 the library had no config of its own, and every resource's config listed the full
set of library settings, about 50 lines each. On 2026-10-26 Senexis found that too much, while keeping
per-resource changes possible. The defaults moved into `native-lib/shared/defaults.lua`, and each
config's `Config.library` lists only what that resource changes, with interrupt presets
(`"none"`, `"menu"`) and a warning for a setting that doesn't exist instead of one for each left
out.

The same day Senexis found checking the defaults over and over error prone, and the table went:
each setting got its own method on `NativeLib` (`SetInterrupts`, `SetInterrupt`,
`SetInterruptApps`, `SetSlowWarningMs`, `SetWatchIntervalMs`, `SetLaunchWaitMs`, `SetUnit`, each
with a `Get`), documented with its default and checking its value. Each resource's `config.lua`
calls the ones it changes. A separate `library.lua` for those calls was tried and dropped the
same day: Senexis found two files for one resource's settings one too many.

## One global per resource

On 2026-10-26 Senexis asked for every resource-specific global to go under the resource's own
namespace table, for clarity even where nothing clashed. Until then the core alone defined about
60 globals (`State`, `Render`, `Util`, `Config`, ...) and each suite resource and example its own
handful. Now each resource's `namespace.lua` makes one global (`NativeShop`, `ExampleTailor`) with
the resource's fixed `NAME`; config, modules and enums hang off it, and files alias what they use.
The resource's events and saved-data prefixes are built from `NAME` instead of a typed name, and
the library takes its log, convar and text key prefixes from it, so renaming a folder no longer
renames them. The admin menu's `adminmenu:` and the world states' `worldstates:` events became
`example-admin-menu:` and `example-world-states:` on the way. The rules are in
[code-style.md](code-style.md#globals--names).

## v1 abilities v2 does not have

v2 covers every other v1 ability under its own names (`NativeShop.Open`, item `enabled`,
`visible`, menu details, live updates, builders, `NativeShop.AddEventHandler`, `holdToClose`,
`onTick`, `NativeShop.ShowToast`, the `itemDatabase` key).

| v1 ability | v2 today | What it would take |
| --- | --- | --- |
| Adding items, with their own handlers, to another resource's menu (`OverrideMenuItems`) | Another resource's menu can be changed, but handlers only on your own menus | Let items added by a resource keep that resource's handlers (the dispatcher already routes by owner) |
| Clothing and outfit preview on the player | Out of scope; consumers can do it from `onFocus` and `onChange` | Nothing in the core, unless a helper is wanted |

## Lean code leftovers

The lean code work (PRs #32 and #33) moved repeated code into `Util`, `Bind` and six new API
features (`owned`, `quantity`, `menu:UpdateItems`, `menu:SortItems`, `Open` with `replace`,
`NativeShop.Notify`). Tried and left as is, because the result was longer or changed behavior:

- One shared patch converter in `api.lua` (about 90 lines longer). `api.lua` runs in consumer
  resources and has no `Util`, so its own small helpers stay.
- One texture dictionary path for the book and `Bind`: they use different natives and release
  at different times.
- The book's flow entry and prompt registration keep their own order.
- The weapon camera picker as rule tables: matched the if-chain on all 9.6 million inputs but grew
  the file.
- Example code that stays on purpose: `RegisterCommand` per example, the admin menu's server-side
  troll whitelist, wallet and stock rules, teleporting with a fade.
