# Contributing to Native Suite

Thank you for considering contributing to Native Suite! This document outlines what you need to know
to work on the repository itself. To use Native Suite in your own resource, read the
[documentation](https://senexis.github.io/RedM-Native-Suite/) instead.

## Getting started

1. [Fork the repository](https://github.com/Senexis/RedM-Native-Suite/fork) and clone your fork.
2. Create a branch for your changes: `git checkout -b your-branch-name`.
3. Make your changes, run the checks below, and commit them.
4. Push the branch to your fork and open a pull request against `main`.

## Repository layout

| Folder | What it is |
| --- | --- |
| `resources/` | Every resource, laid out as in a server's resources folder. |
| `resources/native-lib/`, `resources/native-shop/`, `resources/native-*/` | The shared library and the suite's resources. |
| `resources/[examples]/[shop]/base-demos/` | A tour of every shop feature, written only against the public API, and the menu that opens the examples. |
| `resources/[examples]/[shop]/example-*/` | The shop's small example resources. |
| `resources/[examples]/example-*/` | One example for each other resource. A resource with more than one example gets a folder of its own, as `[shop]`. |
| `tools/` | The generators, the formatter, the linter and style checks, the syntax check, the coverage report and the release tool. |
| `docs/site/` | The documentation website (VitePress). |
| `docs/notes/` | Research notes on the game's UI and data that the code is built on. |
| `docs/spec/` | Each resource's design spec, indexed in its `README.md`. |
| `docs/reference/fields.md` | Which game field each key writes, generated from the code. |
| `docs/testing/` | In-game test sets that haven't been run yet. |
| `docs/releases.md` | How releases, the changelog and the all-in-one resource are made. |

## How a menu reaches the screen

A consumer's `client/api.lua` runs inside the consumer's own resource and keeps its functions
there; everything else in `resources/native-shop/client/` runs in native-shop, and the two talk
through exports. When a resource creates and opens a menu:

1. `NativeShop.CreateMenu` (`client/api.lua`) copies the definition, swaps its functions for
   handler slots and sends it to the core through the `Define` export. The core's exports are in
   `client/bridge.lua`.
2. `client/menu/state.lua` checks the definition and stores the menu and its items.
3. `NativeShop.Open` (the `Open` export) reaches `client/menu/nav.lua`, which builds the menu's
   items, loads its textures, launches the shop's UI app and asks it for the menu's scene.
4. `client/menu/events.lua` is the only reader of the UI's event channel. It turns each event into
   a flag with its latest value.
5. `client/menu/render.lua` runs once a frame, acts on those flags (page, tab, select, focus, ...)
   and writes what changed to the UI's databinding.
6. When a player action needs one of the menu's functions (`onSelect`, ...), the core names its
   handler slot and `client/api.lua` runs it, back in the consumer's resource.

The UI's pages and events are described in [notes/game-ui.md](notes/game-ui.md). The words used
here (menu, scene, item, handle) are in the Concepts table of the
[introduction](site/shop/guide/introduction.md#concepts).

## Trying a change in game

Start the server with `native-lib`, `native-shop` and `base-demos` (`ensure base-demos`), join, and
type `/demos` for the demo menu, or `/demos <menu id>` for one menu (such as `scene_grid`). After a
change, `restart native-shop` and restart the resources that use it.

- `setr native_shop_debug 1` adds warnings for things that work but are probably not meant.
- `setr native_shop_trace 1` prints the core's own steps to the F8 console.
- `/native_shop state` prints what the shop is doing right now; use it when a menu stops responding.

The [debugging page](site/shop/guide/debugging.md) describes all three.

## Offline tests

The resources cannot run outside the game, so the mock of RedM in `tests/mocks/` stands in for
it: the databinding tree, UI apps and their events, flow blocks, exports between resources, and a
one-player server side (`startServer`) that the resources' own server scripts start on. The
offline tests run the resources against it: they are luaunit test files under `tests/` (see
[Tests](#tests)), each resource's in `tests/<resource>/` (`tests/native-shop/`,
`tests/example-camera/`, ...). With Lua 5.4:

```
lua5.4 tests/run.lua          # every resource's tests
lua5.4 tools/syntax.lua       # every Lua file compiles, also the ones no test loads
```

CI runs both.

`lua5.4 tools/ui_coverage.lua <file>` reads the coverage file of `tests/run.lua --coverage` and
lists the client lines that write a UI field and that no test runs; CI doesn't run it, so record it
locally:

```
lua5.4 tests/run.lua --coverage coverage.txt > /dev/null
lua5.4 tools/ui_coverage.lua coverage.txt
```

These catch logic errors only; what the game draws is checked in-game.

## Generated files

Two generators keep docs in step with the code; CI fails when their output is out of date:

```
lua5.4 tools/gen_fields.lua   # docs/reference/fields.md, from the core's field maps
lua5.4 tools/gen_api_docs.lua # docs/site/<resource>/reference/api/, from the docblocks in each API file
```

The API pages of each resource are listed in `tools/api_pages/<resource>.lua`: which tables of
which file go on each page (a page reads one `source`, or each table names its own, as
native-lib's pages gather modules from several files). A resource with a public API adds its own
file there, and its pages to its sidebar in `docs/site/.vitepress/resources/<resource>.mts`.

## UI-only resources

Suite resources facilitate a game UI and as little else as possible: no buying, charging, saving
of player progress or rule checks. Everything the UI shows is a handle with one setter per
property, every player action is an event that carries its handles
(`function(event) event.item:SetOwned(true) end`), and the examples do the buying, saving and
rules. The full rules and the checklist are in [notes/ui-only.md](notes/ui-only.md).

## Code style

Every Lua file is formatted with [StyLua](https://github.com/JohnnyMorganz/StyLua) and linted with
[luacheck](https://github.com/lunarmodules/luacheck); `stylua.toml` and `.luacheckrc` hold the
settings. There is no line width limit for strings and calls, but a table that would make its
line longer than 100 columns gets one field per line. Use the two wrappers rather than the tools
directly: `tools/format.lua` adds the table rule and keeps an `if` whose body is a single short
`return` on one line, neither of which StyLua can express, and `tools/lint.lua` turns CfxLua's
`` `name` `` hashes into numbers first, since luacheck only reads plain Lua.

```
lua5.4 tools/format.lua           # format every file (or pass file paths)
lua5.4 tools/format.lua --check   # list files that are not formatted
lua5.4 tools/lint.lua             # lint every file (or pass file paths)
lua5.4 tools/style.lua            # check the house rules the two tools can't (or pass file paths)
```

`tools/style.lua` checks the rules of [notes/code-style.md](notes/code-style.md) that StyLua and
luacheck can't see, such as native hashes in constants or a missing docblock.

Hashes are written `` `name` `` when the name is a constant, and `joaat(name)` otherwise; the code
does not call GetHashKey. Natives with a database name are called by their Lua global; only
hash-only natives and calls with buffers, pointers or result types use `Citizen.InvokeNative`,
with the hash inline. The game's UI natives (UI apps, UI events, state machines, feeds, the log and
databinding) are called only in `native-lib/client/natives/`, through `NativeLib.Natives`; a
by-name native is preferred over its `_BY_HASH` twin. Names say what they hold: no single letters or abbreviations.

Functions on module tables, the API included, are PascalCase and start with a verb
(`NativeShop.CreateMenu`, `menu:SetItems`, `Util.GetWhere`); yes-or-no ones start with Is, Has or
Can. Local functions and variables are camelCase, and keys (definition keys, event fields, option
tables, module fields, `Config`) stay camelCase. Constants are `local NAME <const> = ...`.

Each resource has one global, its namespace table (`NativeShop`, `ExampleTailor`), made in a
`namespace.lua` that loads first and sets the resource's fixed `NAME`. Its config and modules hang
off it (`NativeShop.Config`, `NativeShop.State`), each file aliases the ones it uses at the top
(`local State <const> = NativeShop.State`), and events are built from the name
(`NativeShop.NAME .. ":openFor"`).

Functions carry [LuaLS](https://luals.github.io/wiki/annotations/) docblocks (`---@param`,
`---@return`) whose summary starts with a verb ("Gets ...", "Checks whether ..."). The docblocks in each
resource's `api.lua` are the website's API reference, so write them for resource developers.

Comments describe how the code and the game work, not how the code got there.
Comments are sentence case without a closing period, at most 80 characters of text a line, and
longer functions have a short comment before each step. The full rules are in
[notes/code-style.md](notes/code-style.md).

## Menu text

The demos and examples follow these rules for their text, and the integration tests
`tests/integration/demos_*_test.lua` and `tests/integration/examples_*_test.lua` check them. Text
uses American English spelling.

- Every menu has an UPPERCASE title and a subtitle. On scenes with tabs, the subtitle line shows
  the tab's name.
- Every row has a tooltip.
- Longer descriptions are proper sentences that end with a period: "Heals them to full, and
  revives them when they are dead." rather than "Heals them to full, reviving them if needed".
- A tooltip that only informs doesn't need a period ("Kept between restarts", "Updates every 1
  second"), but a tooltip that is a sentence ends with one ("Hold to confirm.", "They are told
  who brought them.").
- Labels, prompts, subtitles and tab names are Title Case and use "&" for "and". Descriptions,
  tooltips and other longer text keep "and".
- Prompts are short: one word where possible ("Buy", "Info", "Travel").
- A tooltip that says why something can't be done is red: `~COLOR_RED~Out of stock`. When only
  part of a text is red, `~s~` ends the red: `~COLOR_RED~Locked~s~ until rank 5`.

The website's [Writing Menu Text](https://senexis.github.io/RedM-Native-Suite/shop/guide/menu-text)
page covers only what the code does with text.

## Translations

The core (`native-lib` and `native-shop`) bases its text on the game's own translations first:
where the game has a fitting text, use its key, and only otherwise a text of our own. The core's
own texts are in each one's `locales/` in every base game language, so a new core text needs all
13 files. Every other resource (the other suite resources, the demos and the examples) keeps its
own English texts and ships only `locales/en.lua`.

## Documentation website

The website's source is `docs/site/`, built with [VitePress](https://vitepress.dev/). With
Node.js 20 or newer:

```
npm ci
npm run docs:dev    # a local server that reloads on changes
npm run docs:build  # the static site, in docs/site/.vitepress/dist
```

The website is for resource developers: research notes, specs and test sets stay out of it. It is
one site for the whole suite: each resource has its own folder (`docs/site/shop/` for
`native-shop`), and its top bar menu and sidebar in `docs/site/.vitepress/resources/`, listed in
that folder's `index.mts`. The home page, the changelog and the contributors page are shared. It is
published to GitHub Pages by `.github/workflows/docs.yml` whenever `main` changes it.

**Keep the website current.** Every change a resource developer can notice (a new or changed
key, function, event, scene, option, config setting or behavior) updates the matching page in
`docs/site/` in the same pull request, and changes to any resource's `api.lua` rerun
`tools/gen_api_docs.lua`.

**Group resources by what the player sees.** `docs/site/.vitepress/resources/index.mts` puts every
resource in one group (Shops & Storage, Wheels, Camp & Business, Progression, On-Screen HUD, Map &
Travel, Matches & Lobbies, Cards & Screens, then the Shared Library). Groups are what a player meets
in game, never how the code works. The Resources menu and the home page's cards
(`theme/ResourceCards.vue`, filled from each resource's `description`) follow those groups, with
the resources sorted by title in each. The home page's filters read each resource's `shownAs`
(Menu, Wheel, Full-Screen App, Overlay, In the World: how the player sees it, one or more; empty
for the library), whether it ships `server/api.lua` (Server API) and its `beta` mark (Beta; the site never
says what has or hasn't been tested), and keep the
picks in the query string (`/?shown=overlay&server`). A new resource goes into the group that fits
it, sets its `shownAs`, and into
the same group in the folder table and `ensure` list of `docs/site/lib/guide/installation.md`.
Other lists of every resource on the site, such as the configuration and debugging tables, are
sorted by name.

**Mark what hasn't been tested in-game as beta.** A resource that is built but has had no completed
in-game test run sets `beta: true` in its `docs/site/.vitepress/resources/<resource>.mts`, and every
page under its path (its home page and generated API pages too) shows the beta banner. An untested
part of a tested resource is marked where it is documented: a whole page sets `beta: true` in its
frontmatter, and a section puts `<Beta what="The minigame page" />` right under its heading. Remove
the mark in the change that logs the part's first completed test run in
[in-game-results.md](notes/in-game-results.md). The banners are `docs/site/.vitepress/theme/BetaBanner.vue`
and `Beta.vue`.

## CI & releases

Pull requests to main, and main after every merge, run the formatter check, the linter, the style
check, the offline tests and the generator checks. Releases are cut by hand from Actions > Release > Run
workflow, which collects every pull request merged since the last release into the changelog. Give
a pull request a `## Changelog` section to list what it changes, or the `release:skip` label to
leave it out. See [releases.md](releases.md).

## Pull requests

Opening a pull request fills in the repository's template: a summary, the `## Changelog` lines
the release collects, how it was tested, and a short checklist of the checks above. Keep the
`## Changelog` heading even when the pull request has no lines for it.

## Reporting bugs or requesting features

Please [open an issue](https://github.com/Senexis/RedM-Native-Suite/issues/new/choose) and pick
the form that fits: a bug report, a feature request, or a documentation problem. The bug report
asks for the resources involved, the suite version and zip you installed, the server and game
builds, the steps to reproduce, and the console output with the resource's `_debug` and `_trace`
convars on (see [Debugging](https://senexis.github.io/RedM-Native-Suite/lib/guide/debugging)),
plus the output of its state command, such as `/native_shop state`, when its UI stops responding.

## Code of conduct

This project has a [Code of Conduct](../CODE_OF_CONDUCT.md) that describes how we expect everyone
taking part to behave. Please read it before contributing.

## Tests

The test suite runs on plain Lua 5.4 with [luaunit](https://github.com/bluebird75/luaunit), pinned
in `native-shop-dev-1.rockspec`. Install it once, then run the test runner from the repo root:

```sh
luarocks install --only-deps native-shop-dev-1.rockspec
lua5.4 tests/run.lua
```

The runner runs each test file in its own Lua process, prints luaunit's output and a total, and
exits with 1 when a test fails or a test file can't run. Its flags:

| Flag | What it does |
| --- | --- |
| `--file <path>` | Runs only this test file; repeat it for more. |
| `--filter <pattern>` | Runs only the test cases whose name matches the Lua pattern (luaunit's `--pattern`). |
| `--unit` | Runs every test file but the integration tests under `tests/integration/`. |
| `--integration` | Runs only the integration tests under `tests/integration/`: the demos, the store examples, the all-in-one bundle and the frame budgets, each a longer scenario across resources. CI runs them as a step of their own. |
| `--list` | Lists the test files and stops. |
| `--output text\|tap\|junit` | Picks luaunit's output format. |
| `--junit <dir>` | Writes one JUnit XML report per test file into the folder; CI uploads them. |
| `--verbose` | Lists each test case as it runs. |
| `--durations <count>` | Prints the total time and the `count` slowest test files, from luaunit's own timing. |
| `--coverage <file>` | Appends every `resources/` line the tests run to the file, as `file:line`; each test process appends, and `tools/ui_coverage.lua` reads it (see [Offline tests](#offline-tests)). Local only. |
| `--ui-paths <file>` | Appends every datastore field path the tests write to the file, as `path<TAB>kind`; `tools/ui_fields.py` reads it to mark the UI field trees in `docs/notes/ui-fields/` (see [its plan](notes/ui-fields/plan.md#5-keeping-it-measured)). Local only; the frame budgets of `perf_test.lua` fail while it records. |

Layout:

- `tests/run.lua`: the test runner. It finds every `*_test.lua` file under `tests/`.
- `tests/support/`: shared helpers, such as loading native-lib's shared files into a fresh
  environment with stubs for the CfxLua globals they read, and a fake `joaat`.
  `tests/support/dividers.lua` models menu screens top to bottom as their UI files stack them
  (each part a divider or content, shown by the datastore fields that bind it) and finds
  dividers that show with nothing between them. A menu test that changes what a panel shows
  checks its model with `Dividers.FindStacked`; a pair a screen draws unbound is asserted as
  found, with a note in the resource's spec.
- `tests/mocks/`: the mock of RedM that integration tests run resources against, one module a
  part (see `tests/mocks/README.md`). Test files get a fresh one for each test from
  `tests/support/fixture.lua`, which also starts resources from their manifests and fails a test
  on thread errors and error lines. Only compiled files and string hashes carry over between
  tests (`tests/support/cfxlua_cache.lua`), so tests never depend on their order.

- `tests/<resource>/<topic>_test.lua`: a resource's tests, named after its folder: unit tests of
  its code, such as `tests/native-lib/util_test.lua`, and integration tests that run it against
  the mock through its public API (exports, events, commands), such as
  `tests/native-camera/display_test.lua`.
- `tests/tools/<tool>_test.lua`: unit tests of the repo's tools, such as `tools/style.lua`.
- `tests/mocks/<part>_test.lua`: unit tests of the mock's parts, such as
  `tests/mocks/databinding_test.lua`.
- `tests/integration/<area>_test.lua`: integration tests across several resources: every demo
  menu, each store example played through, the all-in-one bundle (on Linux only, as
  `tools/bundle.lua` runs POSIX shell commands) and the frame budgets.

A test file holds luaunit test classes named `Test<Unit>`, whose test cases are methods named
`test_<behaviour>_when_<condition>` (or just `test_<behaviour>`), with `setUp` and `tearDown` for
fixtures. luaunit keeps each test class alive, so a `tearDown` starts with
`local Mock = Fixture.ReleaseMock(self)`, which takes the mock and everything else the test stored
off the class, and asserts on `Mock`. Each test case checks one behaviour in Arrange / Act / Assert order, with a blank line
between the three, and the file ends with `os.exit(lu.LuaUnit.run())`. The style checker lets a
test file's test cases and fixtures keep luaunit's names and go without docblocks.

## License

By contributing to Native Suite, you agree that your contributions will be licensed under the
[GNU GPL v3](../LICENSE.md).
