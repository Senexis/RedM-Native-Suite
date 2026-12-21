# Bundle test: the all-in-one resource's first run

The first in-game run of `native-suite`, the all-in-one resource that release zips now ship next
to the split resources ([releases.md](../releases.md#the-all-in-one-resource)). One session
covers it: starting, resources written for the split suite (examples untouched), calls between
the bundled resources, server APIs, saved values, restarting and stopping.

Run the throwaway `provide` probe first if you haven't
(`/mnt/project-files/testing/bundle-probe.zip`, its README has the steps): its answers say which
of the steps below are expected to fail and why.

## Setup

1. Build the bundle from `main`, or take `native-suite-bundle.zip` from the project files
   (`/mnt/project-files/testing/`, rebuilt from `main` on 2026-10-30):

   ```
   lua5.4 tools/bundle.lua resources dist
   ```

   That writes `dist/native-suite`.
2. Move every split suite resource (`native-lib`, `native-shop` and the other `native-*` folders,
   including `native-locker`, which was `native-weapon-locker`) out of your resources folder, so
   only `native-suite` stands in for them. Keep `[examples]`, with the shop's examples in
   `[examples]/[shop]`.
3. In `server.cfg`, replace the `ensure native-*` lines with one line, and keep the examples:

   ```
   ensure native-suite
   ensure base-demos
   ensure example-emotes
   ensure example-catalog
   ensure example-rank
   ensure example-rewards
   ensure example-satchel
   set native_shop_debug 1
   ```

Report each step's ID with yes/no, and for a "no" what you saw. Copy every `[NativeSuite]` line
and any `No such export`, `native-lib isn't installed` or `SCRIPT ERROR` line from F8 and the
server console.

## 1. Starting

| ID | Where | Expected | If not |
| --- | --- | --- | --- |
| BN1 | server console, at start | `native-suite` starts with no `[NativeSuite] Error` line; every example starts (none says a dependency is missing) | copy the lines; say which example didn't start |
| BN2 | F8 after joining | no `[NativeSuite] Error`, no `isn't installed`, no `No such export` | copy the lines |
| BN3 | server console: `ensure example-hud` with `native-suite` already running | it starts (its `dependency "native-hud"` is met by the bundle) | copy the refusal |

## 2. Resources written for the split suite

| ID | Command | Expected | If not |
| --- | --- | --- | --- |
| BN4 | `/demos` | the shop demos open as with the split resources (`@native-shop/client/api.lua` and `exports["native-shop"]`) | copy F8 |
| BN5 | in the demos, open a few menus with prompts, a range row and a Confirm | they behave as before | report which one doesn't |
| BN6 | hold the emote key | the emote wheel opens with the example's emotes; play one | copy F8 |
| BN7 | `/catalog_example` | the catalog book opens; turn a few pages | copy F8 |
| BN8 | in the catalog, use an item that opens a shop menu | the shop menu opens over the book (a call from native-catalog into native-shop, both inside the bundle) | copy F8 |
| BN9 | `/rankdemo` (see `/rankdemo help`), then hold the weapon wheel | the rank bar shows and changes (the server API, `@native-rank/server/api.lua`) | copy F8 and the server console |
| BN10 | `/rewards` | the season pass page opens; claim a reward | copy both consoles |
| BN11 | `/satchel_example` | the satchel opens with the example's items | copy F8 |

## 3. Names, settings and saved values

| ID | Command | Expected | If not |
| --- | --- | --- | --- |
| BN12 | F8: `/native_shop state` | it prints the shop's state (commands and names from inside the bundle) | copy F8 |
| BN13 | open the shop's settings menu (the demos' Settings, or `native-shop:settings`) and pick another language | the shop shows the new language | report what changes |
| BN14 | reconnect, open `/demos` | the language pick is still there (saved values per resource inside the bundle) | report |
| BN15 | in the demos, a menu with a remembered value: change it, close, reconnect, open it again | the value is remembered | report |
| BN16 | F8: `resmon 1`, with nothing open | note `native-suite`'s CPU and memory | give the numbers (and the split resources' total if you remember it) |

## 4. Restarting & stopping

| ID | Command | Expected | If not |
| --- | --- | --- | --- |
| BN17 | server console: `restart native-suite`, then `/demos` and the emote wheel | both work again without restarting the examples | copy F8; say whether `/demos` says the core isn't started or `No such export` |
| BN18 | open `/demos`, then `stop native-suite` | the menu closes; no errors loop in F8 | copy F8 |
| BN19 | `ensure native-suite`, then `/demos` | works again without restarting `base-demos` | copy F8 |
| BN20 | with a demo menu open, `restart base-demos` | the menu closes and `/demos` works after (the bundle hears another resource stop as each split resource did) | copy F8 |

## Reporting

Paste the probe's lines (if not sent yet), each ID with yes/no, and the console lines. Afterwards
move the split resources back if you prefer them; the bundle's saved values don't carry over.
