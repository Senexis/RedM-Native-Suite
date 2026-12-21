# CI & releases

Two GitHub workflows run the repository's own tools; neither needs a secret.

## CI: every pull request to main, and main itself

[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) installs Lua 5.4, luacheck and StyLua
(pinned in the workflow) and runs, each as its own step:

| Step | Command |
| --- | --- |
| Format | `lua5.4 tools/format.lua --check` |
| Lint | `lua5.4 tools/lint.lua` |
| Unit and integration tests | `lua5.4 tests/run.lua --unit`, then `lua5.4 tests/run.lua --integration` |
| Fields reference | `lua5.4 tools/gen_fields.lua`, then fails if `docs/reference/fields.md` changed |
| API reference | `lua5.4 tools/gen_api_docs.lua`, then fails if any page in `docs/site/` changed, appeared or went away |
| Versions | `lua5.4 tools/release.lua version`: every fxmanifest.lua of the suite has the same version |

Every step runs even when an earlier one fails, so one run lists everything to fix. It runs on
every pull request to main and again on main after each merge or direct push, so main's own state
is checked too. It can also be started by hand from the Actions tab. The release workflow's commits
don't start it, as they only change versions and the changelog.

## Releases: by hand

[`.github/workflows/release.yml`](../.github/workflows/release.yml) runs only when started from
Actions > Release > Run workflow, so merging a pull request never cuts a release on its own. Pick
the bump level (minor, the default, then patch or major) and, if you like, an extra changelog
line, and it:

1. Collects every pull request merged into main since the last release (the newest `v*` tag).
2. Raises the `version` in every fxmanifest.lua (the whole suite, examples included, shares one
   version).
3. Adds an entry to [CHANGELOG.md](CHANGELOG.md) with those pull requests, oldest first, each
   starting with the resources it changes.
4. Commits that to main as "Release x.y.z" and tags it `vx.y.z`.
5. Publishes a GitHub release, "Native Suite x.y.z", with three zips attached:
   `native-suite-x.y.z-split.zip`, `native-suite-x.y.z-all-in-one.zip` and
   `native-suite-x.y.z-examples.zip`.

The changelog leaves out pull requests that changed no file inside a resource (a folder with an
`fxmanifest.lua`: a suite resource such as `native-shop`, `base-demos` or an example), such as docs,
CI or tools changes, and any pull request labeled `release:skip`. If nothing is left and no extra line was given, the
run stops with "Nothing to release" and changes nothing. Commits pushed straight to main never
show up on their own; describe them with the extra changelog line.

### Versions

Versions are [semantic](https://semver.org/) `major.minor.patch`, picked when starting the run:

| Level | Bump | For |
| --- | --- | --- |
| `minor` (default) | 1.4.1 to 1.5.0 | New features |
| `patch` | 1.4.1 to 1.4.2 | Only fixes or small changes |
| `major` | 1.4.1 to 2.0.0 | A change that breaks resources using the API |

The level covers the whole release, so pick the biggest change in it. The workflow creates the
`release:skip` label if it is missing. The workflow ignores the `release:major`, `release:minor`
and `release:patch` labels.

### Changelog

Each release's entry lists every pull request in it: the title, linked, and the bullets of a
`## Changelog` section in its description if it has one:

```
## Changelog

- Catalog book: pages turn with the bumpers
- Gunsmith example: engraving prices
```

The same text is the GitHub release's description.

### The zips

Every release has three zips:

| Zip | Holds |
| --- | --- |
| `native-suite-x.y.z-split.zip` | every suite resource, each in its own folder |
| `native-suite-x.y.z-all-in-one.zip` | one resource, `native-suite`, with every suite resource inside |
| `native-suite-x.y.z-examples.zip` | the whole `resources/[examples]/` folder |

The suite's resources are the folders with an `fxmanifest.lua` directly in `resources/`
(`native-lib`, `native-shop` and the others); `lua5.4 tools/release.lua resources` lists them.
The zips hold only resources, without the `resources/` folder around them, as committed (ignored
files such as `resources/native-shop/client/names/` stay out), each
with the GPL-3.0 `LICENSE.md` inside, and the main `README.md` inside every suite resource that
has no README of its own:

```
native-lib/                            (split)
native-shop/
native-suite/                          (all-in-one)
[examples]/[shop]/base-demos/          (examples)
[examples]/[shop]/example-general-store/
...
```

### The all-in-one resource

[`tools/bundle.lua`](../tools/bundle.lua) builds `native-suite` from the split resources (the
package step runs it; `lua5.4 tools/bundle.lua <source> <output>` by hand). Nothing about it is
kept in the repo; it is built from the resources every release:

- native-lib's files go at its root, so `@native-lib/client/init.lua` and the library's own
  `LoadResourceFile("native-lib", ...)` paths stay the same; every other resource goes in a
  folder of its own name (`native-suite/native-shop/`).
- Its manifest has `provide "native-shop"` (and so on) for every resource, so other resources'
  `dependency` lines and `@native-shop/client/api.lua` includes find it. Every file a client
  reads is in its `files`; server scripts aren't.
- [`tools/bundle/loader.lua`](../tools/bundle/loader.lua) (shipped as `bundle/loader.lua`, the
  only script on each side) runs every resource's scripts in manifest order, each resource in its
  own environment, dependencies first. There, `GetCurrentResourceName`, `exports`,
  `LoadResourceFile`, `GetResourceMetadata`, `GetResourceState` and the KVP natives answer for
  that resource (KVP keys get `<resource>:` in front), calls between bundled resources copy their
  values and name the caller as the invoking resource, and each resource's start and stop events
  fire under its own name. Each export is registered under the resource's name
  (`__cfx_export_native-shop_<name>`), as `exports["native-shop"]` looks it up.
- `client/api.lua` and `server/api.lua` at its root, built from
  [`tools/bundle/api.lua`](../tools/bundle/api.lua), are what every `@native-*/client/api.lua`
  include runs: they read the including resource's manifest and run each API it lists, once.
- `bundle/client.lua` and `bundle/server.lua` list each side's scripts and each resource's
  manifest values.

`tests/integration/bundle_test.lua` builds it and runs it against the mock on both sides, with a test resource
bundled in to check the names, exports, files and saved values.

Build the same zips by hand with `lua5.4 tools/release.lua package <version>` (it writes
`dist/`, which git ignores). `tools/release.lua` has the other steps too; its header lists them.

### Requirements

The workflow pushes the release commit and tag to main with the built-in token. If main is ever
protected against direct pushes, allow GitHub Actions to bypass the rule, or the push step fails.

## Docs: the website

[`.github/workflows/docs.yml`](../.github/workflows/docs.yml) builds the documentation website
(`docs/site`, VitePress, one site with a section per resource) on pull requests that change it. It
publishes it to GitHub Pages when those changes reach main, when started by hand from the Actions
tab, and after every release (the release commit updates the changelog page). It needs Settings > Pages > Source set to "GitHub Actions".
