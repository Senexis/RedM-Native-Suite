# Mocks

The mock of RedM that integration tests run resources against: the CfxLua runtime, natives, the
UI databinding tree, UI apps and their events, and a one-player server side. Unit tests use the
stubs in `tests/support/` and need no mock.

```lua
package.path = "tests/?.lua;tests/?/init.lua;" .. package.path
local Mock = require("mocks")
-- clientFiles: native-shop's client files, in its manifest's order
require("mocks.native_shop").Start(Mock, clientFiles)
Mock.ticks(10)

```

`require("mocks")` (`init.lua`) installs each part below into one `Mock` table, in this order,
and takes the flags `--verbose`, `--debug`, `--convar <name>=<value>`, `--coverage <file>` and
`--ui-paths <file>` out of the test's `arg`. The parts share their internal state through a
context table that only they see.

A test makes a fresh mock for each test, but `tests/support/cfxlua_cache.lua` lives on for the
whole test process: it compiles each resource file once and hashes each string once, so a
fresh mock reloads files from their bytecode.

| Module | What it mocks |
| --- | --- |
| `cfxlua.lua` | CfxLua's `` `name` `` hashes, turned into numbers as files load (the lint and format tools use it too). |
| `hashes.lua` | `joaat` and the unsigned form hashes are compared in. |
| `runtime.lua` | Resources, their environments and files, threads and `Wait`, exports, events, convars (`Mock.convars`), KVP. |
| `server.lua` | The server side as one player sees it: server resources, their exports (`Mock.callServerExport`), events both ways, aces. |
| `blobs.lua` | `string.blob`, and native-lib's DataView with helpers that fill the game's structs. |
| `databinding.lua` | The databinding tree and its natives, hash, string and int arrays, the by-hash list insert and unlist, and the write-from-parent and read-from-parent natives included; `Mock.get` and `Mock.set` read and write it by path. |
| `text.lua` | The game's text by key or hash (`game_text.lua` holds it, written by `tools/gen_game_text.lua`). |
| `shop_app.lua` | The `shop_menu` UI app: launch, close, scenes, its paged collection and event channel. |
| `natives.lua` | `Citizen.InvokeNative` and the other natives: item database, ped, HUD contexts, item interactions, controls, prompts, sounds, textures, render targets, clocks. |
| `scheduler.lua` | `Mock.tick`: frames of 16 ms that resume threads, and per-resource usage. |
| `player.lua` | `Mock.player`: a player driving the shop menu and reading what it shows. |

Added on top, by the tests that need them:

- `native_shop.lua`: the native-shop fixture. `Start` starts native-lib's service, the core's
  server side and its client files; `Install` makes `Mock.start("native-shop", ...)` do that.
- `crafting.lua`: the crafting menu's texts and items, item previews and the CRAFTING app's state
  machine (`require("mocks.crafting").Install(Mock)`).
- `bounties.lua`: the bounty board's prompt texts, the player's and props' places, props made and
  deleted, the entity mask's light, scripted cameras, sounds and help notices
  (`require("mocks.bounties").Install(Mock)` returns the game table they keep).
- `satchel.lua`: the satchel's texts, example-satchel's items in the item database, item
  previews, HUD contexts and the lists the satchel's flow streams in
  (`require("mocks.satchel").Install(Mock)` returns the game table, whose `Stream` and `Unstream`
  make and take away the lists).
- `emotes.lua`: the emote wheel's texts and kit emote labels, emotes played, which kit emotes the
  game equips, the client's json, and the guns in hand with the gun spinning natives
  (`require("mocks.emotes").Install(Mock)` returns the game table they keep).
- `catalog.lua`: the catalog book's item interaction and anim events, its page list's layers,
  the translation overlay, frontend sounds, and the counter book's anim scenes, objects,
  weapons, camera and shopkeeper (`require("mocks.catalog").Install(Mock)` returns the game
  table they keep; `tests/support/catalog.lua` starts the book without `lib.lua`).
- `lib.lua`: mocks of the natives native-lib calls for apps other than the shop's: UI apps (any running or active, their page), flow
  blocks, state machines (exiting for `exitFrames`) and event channels by hash (`require("mocks.lib").Install(Mock)`).
- `feed.lua`: the feed natives NativeLib.Feed calls: every post with its structs, the find,
  update and channel natives and the sticky alerts (`require("mocks.feed").Install(Mock)`).
- `hud.lua`: what native-hud and example-hud need beyond `lib.lua`: state machines that take two
  frames to exit, the network clock, string fields in write order, props and the weapon in hand
  (`require("mocks.hud").Install(Mock)`).

`tests/support/fixture.lua` gives each test of a test file a fresh mock with `lib.lua` installed
(`Fixture.NewMock`), or one with the native-shop fixture and without `lib.lua`, so the shop's own
menu runs (`Fixture.NewShopMock`).
