# Code style

The rules every v2 resource follows. This page is the single source of truth for code style: when
a note, a spec or a comment says otherwise, this page wins, and the other text is corrected. The
"Code style" section of [CONTRIBUTING.md](../CONTRIBUTING.md) is the short version; this is the full
list.

## Resource design

Every suite resource is UI-only ([ui-only.md](ui-only.md)): no buying, no stores of player
progress, no decisions. Everything the UI shows is a handle with one setter per property
(`card:SetOwned(true)`, `bar:SetMin(0)`), every player action is an event that carries its handles,
and the examples do the rest. Check a new API against that page before writing it.

## Globals & Names

- Each resource has exactly one global: its namespace table, `NativeShop` for native-shop,
  `ExampleTailor` for example-tailor (the folder name in PascalCase; native-* resources use their
  API's name, such as `NativeQuickSelect`). Its `namespace.lua`, at the resource's root, makes it
  and loads first on every side (right after `@native-lib/.../init.lua`, before `config.lua`).
- Everything else of the resource hangs off that table: its config (`NativeShop.Config`), modules
  (`NativeShop.State`), enums (`NativeShop.ItemGroups`). A module file makes its table as a local
  and stores it at once:

  ```lua
  local State = {
      menus = {},
  }
  NativeShop.State = State
  ```

- A file names the modules it uses in a block of locals at the top, the library's first:
  `local Util <const> = NativeLib.Util`, then `local State <const> = NativeShop.State`. That works
  for a module that loads before the file; one that loads after it is reached through the table
  where it is used (`NativeShop.Render.Draw()`), since the local would still be nil. Never
  copy a library module onto the namespace: alias it from `NativeLib` where it is used.
- `namespace.lua` also sets the resource's fixed name, `NativeShop.NAME = "native-shop"`, and
  native-* resources give it to the library (`NativeLib.Configure({ name = NativeShop.NAME })`),
  which takes its log prefix, convars and text keys from it. Names the resource chooses use it:
  its events (`NativeShop.NAME .. ":openFor"`) and saved-data prefixes. Renaming the folder then
  changes none of them.
- `GetCurrentResourceName()` (or `NativeLib.RESOURCE`) is only for what the server keys by the
  folder name: exports, `onResourceStart`/`onResourceStop` checks, `LoadResourceFile`, and in an
  `api.lua` the resource that loaded it.
- `api.lua` runs in other resources: its global is the API's table, it uses none of the core's
  modules, and it keeps its event names literal. It loads NativeLib into the resource that loads it
  (unless that resource has it already), for the helpers every API shares:
  `NativeLib.ApiHelpers.Create`, each helper taken as a `<const>` local. The core that loads its own `api.lua`
  (native-shop) keeps the table `namespace.lua` made (`NativeShop = NativeShop or {}`).
- `.luacheckrc` lists each resource's namespace as its only global (the `NAMESPACES` table), so
  luacheck catches any other global a file sets or reads.

## Tools

- `lua5.4 tools/format.lua` runs StyLua (CfxLua syntax) plus two rules StyLua can't express:
  a table that makes its line longer than 100 columns gets one field per line, and an `if` whose
  body is only a short `return` stays on one line. `--check` lists unformatted files.
- `lua5.4 tools/lint.lua` runs luacheck after turning `` `name` `` hashes into numbers.
  `.luacheckrc` lists every global and every native called by name: add new ones there.
- `lua5.4 tools/style.lua` checks the rules below that StyLua and luacheck can't (see "Checked by
  tools/style.lua" at the end). `--summary` counts the findings by rule, `--rules a,b` checks only
  some rules. CI runs the rules the whole repository already passes.
- The offline tests in `tests/` load files through `tests/mocks/cfxlua.lua` and parse no
  globs, so every file is listed in `fxmanifest.lua` by name.

Run the formatter, the linter, the style check and the offline tests before every push.

The tools in `tools/` and the mocks in `tests/mocks/` follow every rule here except the names of
module functions, which stay camelCase (`Mock.trigger`).

## Layout

- 4-space indents, double quotes, parentheses on every call.
- Every block on its own lines, except an `if` whose body is a short return:
  `if not ok then return end`.
- Blank lines between logical steps and after a block's `end`.
- No width limit for strings and calls; never split them to fit. Tables are the exception (see
  the formatter above).
- One assignment per line, except a call's several results (`local ok, result = pcall(...)`).
- Section banners are v1's, with a short Title Case name and "&" for "and":

  ```lua
  -- ===================================================================
  -- Prompts & Adjustables
  -- ===================================================================
  ```

## Names

- No single letters or abbreviations (`event`, not `e`; `key, value`, not `k, v`; `message` or
  `reason`, not `err`; `arguments`, not `args`; `durationMs`, not `ms`). Only `_` and x, y, z
  coordinates stay short.
- Functions on module tables, the public API and the core's exports included, are PascalCase
  (`State.GetMenu`, `NativeShop.CreateMenu`, `menu:SetItems`). Local functions and variables are
  camelCase.
- Every function name starts with a verb; yes-or-no functions start with `Is`, `Has` or `Can`.
- Keys stay camelCase everywhere: definition keys, event fields, option tables, module table
  fields and `Config`. Event names (`"select"`) and `NativeShop.unset` stay as they are.
- Constants are SCREAMING_CASE wherever they live: `local NAME <const> = ...` for a local, and
  the same name on a table for a value that never changes after load (`NativeLib.VERSION`,
  `NativeLib.Defaults.PRESETS`). A table field that changes stays camelCase.
- Values with a unit carry it in the name: `_MS` / `Ms`, `_M` / `M` for meters, `_DEG` / `Deg`.
  Never a trailing `-- ms` comment.

## Code

- Hashes: `` `name` `` for a constant name, `joaat(value)` otherwise, never `GetHashKey`.
- The game's UI natives (the UIAPPS, UIEVENTS, UISTATEMACHINE, UIFEED, UISTICKYFEED, UILOG and
  DATABINDING namespaces, and the HUD's MP gamer tags) are called only in `native-lib/client/natives/`, one documented function
  per native (`NativeLib.Natives.Databinding.AddDataString`). Every other module and resource calls
  that layer, never the native. A native the layer doesn't wrap yet is added there first, with
  its test. When a native has both a by-name and a `_BY_HASH` variant, the layer wraps only the
  by-name one.
- Every native with a database name is called by its Lua global (`PrepareSoundset(name, true)`).
  `Citizen.InvokeNative` is only for natives known by their hash alone (`_0x...` in the database)
  and for calls with buffers, pointers or result types. It takes the hash inline, with the
  database name in a trailing comment (`_0x...` for a hash-only native):
  `Citizen.InvokeNative(0xDFFC15AA63D04AAB, pointer) -- _SET_LAUNCH_PARAM_STRING`.
  A native's hash never goes in a constant, a table or a variable, and the code never calls the
  `N_0x...` globals: a hash-only native's name isn't known. When several places call the same
  hash-only native, wrap it in a small local function. A native called by name for the first time
  needs a line in `.luacheckrc` and the test mocks, and an in-game check that it isn't a nil call.
- A hash whose name is known is written `` `name` ``, also for UI state machines, flow entries
  and texts. Only a hash whose name nobody knows stays a hex constant, with a comment saying what
  it is.
- Buffers for natives (event data, structs the game fills) use gottfriedleibniz's `DataView`
  (`DataView.ArrayBuffer(size)`, `SetInt32`/`GetInt32` by byte offset, `:Buffer()` for the call),
  never hand-made `string.blob`, `blob_unpack` or `string.pack` buffers. The tests build and read
  their buffers with DataView too.
- Pass floats to float natives (`value + 0.0`): a Lua integer reads as NaN and can crash the game.
- Strings: `("%s ..."):format(value)`.
- Appending: `t[#t + 1] = value`; `table.insert` only for a long dotted name (`session.stack`).
- More than one `or` in an `a and b or c` chain becomes `if`/`elseif`, usually in a small named
  helper.
- Positions are `vector3`, distances `#(a - b)`.
- Waiting for something uses a condition with a timeout (`Util.WaitFor` in the core,
  `NativeShop.WaitFor(check, timeoutMs)` in consumers), never a bare `Wait(ms)`. A plain wait only
  where the time is the point (a display time, an effect's length).
- Enum lists or mappers of more than three entries get their own file in the resource's
  `client/enums/` (`resources/native-shop/client/enums/`) as `local Name = Enum.New(...)` stored on the
  namespace (`NativeShop.ItemGroups = ItemGroups`), listed in `fxmanifest.lua`.
- Time on the client comes from `GetSystemTime()`, not `GetGameTimer()`, and client,
  shared and config files never use `os`: RedM's client has none. Both clocks stand still within
  a frame, so timing code that runs within one frame (the slow warnings) reads
  `GetNetworkTimeAccurate()` (`Util.GetClockMs()`).
- Each module table that holds state opens with a `---@class` block and a `---@field` per
  field.

## Docblocks

Every named function has a LuaLS docblock. The summary starts with a third-person verb ("Gets ...",
"Checks whether ...", "Builds ..."). Every `---@param` and named `---@return` has a short
description.

## Comments

| Id | Rule |
| --- | --- |
| C1 | A function longer than about 15 lines gets a comment before each step: a blank line, one line in the imperative ("Load the menu, then move to it"), then the step. Short functions get none. |
| C2 | Sentence case, no closing period (docblocks are full sentences and keep theirs), to the point. At most 80 characters of text a line (after the indent and `-- `); a comment may run over several lines. |
| C3 | A long chain of event or state branches labels each branch "Happens when ...". The longest functions may number their steps. |
| C4 | Trailing comments only for a native's database name, a positional argument's name in a one-argument-per-line call, and an enum value's meaning. |
| C5 | "we" for what the code does; "you" for the developer reading an example or demo. |
| C6 | Files open with a header paragraph; constants and tables have a comment above them. Example headers are full paragraphs, since they are the documentation. |
| C7 | No commented-out code, TODOs, history, plans, bug-fix stories, spec or note tags ("(G1)"), test runs or v1 comparisons. State how the code and game work now. |

## Logging

| Id | Rule |
| --- | --- |
| L1 | Each resource prints its name in PascalCase first: `[NativeShop]` for the core and its `api.lua`, `[NativeMap]` for native-map, `[ExampleGunsmith]` for an example. |
| L2 | `Warning:` or `Error:` after the prefix; debug mode prints `Debug:`, trace lines `Trace:`. Plain messages have no level word. |
| L3 | A sentence in sentence case with a closing period, saying what is wrong and then what the shop does ("Ignoring it."). Names and ids in single quotes. About 80 characters at most. |
| L4 | Where it happened (resource, menu, item, key, handler) and long values go on detail lines, indented two spaces as `Label: value` with a Title Case label; the line before ends with a colon. One `print` for all lines. |
| L5 | A warning prints once; debug and trace follow the resource's `native_<name>_debug` and `native_<name>_trace` convars (`native_shop_debug` for the core) and `NativeShop.SetDebug`. |
| L6 | Output meant to be copied (positions, the inspector) is bare values with no prefix. |

## Configuration

A value goes in a `config.lua` when a server owner might want it different and changing it can't
break anything: how the shop feels (hold times, camera), defaults (walking, orbit camera), and in
the examples the commands, prices, ranges and durations. It stays in code when it is a game fact
(hashes, text keys, slot limits, sounds), a timing that matches the game, a safety timeout, an API
default the spec documents (`quantity.max`, `tickInterval`), or example data.

- One config per resource in its `config.lua` (or `client/config.lua`), loaded right after
  `namespace.lua`: `local Config = {}` stored as `NativeShop.Config = Config`, a comment above
  each value, and the library settings the resource changes as `NativeLib.Set...` calls. `api.lua`
  never reads it.
- Code reads `Config.key` instead of a constant, so no value lives in two places.
- Debug and trace stay convars, since they can change while the server runs.
- The demos have no config: their timings are part of what each demo shows.

## Text

The rules for player-visible text (Title Case, "&", tooltips, one-word prompts) are on the docs
site's Writing Menu Text page (`docs/site/shop/guide/menu-text.md`). The core
(`native-lib`, `native-shop`) uses game text keys first. Examples and demos may use game text keys
or write their own text; either is fine.

## Checked by tools/style.lua

| Rule | What it checks |
| --- | --- |
| `native-constant` | No native hash in a `<const>` constant. |
| `invoke-hash` | `Citizen.InvokeNative` takes a literal hash. |
| `invoke-name` | Every `Citizen.InvokeNative` names its native in a trailing comment. |
| `hash-key` | No `GetHashKey`. |
| `buffer` | No `string.pack`, `string.unpack`, `string.blob` or `blob_unpack` outside DataView and the mock's `string.blob` stand-in. |
| `short-name` | No single-letter or abbreviated locals, loop variables or parameters. |
| `docblock` | Every named function has a docblock (not a test file's `test_*` test cases or `setUp`/`tearDown`). |
| `doc-verb` | A docblock summary starts with a third-person verb. |
| `docblock-sentences` | A docblock summary is at most 2 sentences. |
| `pascal-case` | Functions on tables are PascalCase, local functions camelCase (not in `tools/`, nor a test file's `test_*` test cases or `setUp`/`tearDown`). |
| `comment-width` | At most 80 characters of comment text a line. |
| `comment-period` | A comment has no closing period. |
| `comment-history` | No TODOs, PR or issue numbers, test runs, spec tags or v1 comparisons. |
| `unit-comment` | No unit in a trailing comment. |
| `table-insert` | `table.insert` only for a dotted name. |
| `one-assignment` | One assignment per line (a swap and a call's several results excepted). |
| `and-or` | No `a and b or c or d` chains. |
| `banner` | Section banners are 67 `=` long. |
| `magic-wait` | No `Wait` with a number other than 0. |
