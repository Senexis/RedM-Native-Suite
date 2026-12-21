# native-rank

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Still to
test: the bar's default display in [testing/wheel-displays.md](../testing/wheel-displays.md).

`native-rank` shows the player's rank and XP in the game's own rank bar: the rank shield, the
"1,250 / 2,000 XP" header and the XP meter that Red Dead Online shows at the top left of the
weapon wheel. Any resource can fill it, from the client or the server, with the suite's rules: no
NUI, only the game's own UI files and natives. A server's leveling system decides what a rank is;
the resource only shows it.

Everything below was read from the game's UI files (`hud_quick_select_launcher_flow`, the
`hud/wheel_menu_host` scene and the `core/mp_rank_bar` widget) and the decompiled MP script that
fills the bar in Red Dead Online (`net_main_offline`). The data tree is also in femga's
rdr3_discoveries (`databindings/other/rankbar`).

## Contents

1. [At a glance](#at-a-glance)
2. [Concepts](#concepts)
3. [The keys](#the-keys)
4. [Client API](#client-api)
5. [Server API](#server-api)
6. [Who owns the bar](#who-owns-the-bar)
7. [Config and debug](#config-and-debug)
8. [Core design](#core-design)
9. [The game's data](#the-games-data)
10. [Not in this resource](#not-in-this-resource)
11. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-rank"
client_script "@native-rank/client/api.lua" -- or server_script "@native-rank/server/api.lua"
```

```lua
-- Client: rank 12, the meter 1,250 into 2,000
NativeRank.Set({ rank = 12, value = 1250, max = 2000 })
NativeRank.SetValue(1400)
NativeRank.Clear()

-- Server: the same for one player, kept for them until cleared or they leave
NativeRank.SetFor(source, { rank = 12, value = 13250, min = 12000, max = 14000 })
```

## Concepts

- **The bar** is part of the game's weapon wheel: it shows while the player holds the wheel open,
  where the game's HUD settings show the player's rank, and nowhere else. There is one bar, so
  there is one rank on it at a time.
- **One key per field** (UI only, U5, U11): `rank`, `value`, `min`, `max`, `text` and `dimmed`,
  each written to the field the wheel reads. The bar knows no XP, no rank curve and no top rank:
  nothing is worked out from another key; the resource sets each.
- **Every setter form** (U12): `NativeRank.Set(key, value)`, `NativeRank.Set(table)`,
  `NativeRank.Set<Key>(value)` and `NativeRank.Update(table)` do the same; `NativeRank.Get(key)`
  and `NativeRank.Get<Key>()` read a key back. Only fields whose value changed are written.
- **Nothing runs per frame.** The bar's fields stay in the game's datastore; the wheel reads them
  when it opens.

## The keys

| Key | Kind | Default | Field |
| --- | --- | --- | --- |
| `rank` | integer or text | `1` | `rank_text`: the text in the rank shield. |
| `value` | number | `0` | `xp_bar_value`, clamped into `min`..`max`. |
| `min` | number | `0` | `xp_bar_minimum`. |
| `max` | number | `1` | `xp_bar_maximum`; below `min` is refused. |
| `text` | text or `false` | `nil` | `rank_header_text`. `nil` shows the player's name (`GetPlayerName(PlayerId())`, Senexis 2026-10-30); `false` shows the game's `PLAYER_RANK_HEADER_TEXT` ("~1~ / ~2~ XP") filled with `value - min` and `max - min`, in the player's number format, as the game fills it. |
| `dimmed` | boolean | `false` | `rank_header_text_alpha`: 40 when true, else 100 (the game fades it at rank 999). |

A key this resource set before stays; `Set(key, nil)` or `NativeRank.unset` gives a key its
default back. The game's top rank (a full meter, a faded header with the total XP) is the
resource's to set: `{ value = 1, min = 0, max = 1, text = ..., dimmed = true }`, as
example-rank does.

Keys are checked on every call: an unknown key, a value of the wrong kind, or `max` below `min`
refuses the call with a problem text (`false, problem`), and debug mode prints it.

## Client API

`client_script "@native-rank/client/api.lua"` defines `NativeRank` in the resource's client side:

| Call | Does |
| --- | --- |
| `NativeRank.Set(key, value)`, `NativeRank.Set(table)`, `NativeRank.Set<Key>(value)` | Sets keys and puts this resource's rank on the bar (any resource's goes). Returns `ok, problem`. |
| `NativeRank.Update(table)` | The same as `Set(table)`. |
| `NativeRank.Clear()` | Puts the bar back on its defaults when this resource owns it. Returns `cleared`. |
| `NativeRank.Get(key)`, `NativeRank.Get<Key>()` | One key as the bar shows it (its default when unset); `Get()` gives a copy of every key set, with `owner`, or `nil`. |
| `NativeRank.GetGameText(key)` | A game text value for `rank` or `text`. |
| `NativeRank.unset` | Clears a key in a table. |

## Server API

`server_script "@native-rank/server/api.lua"` defines `NativeRank` in the resource's server side.
The server keeps each player's rank until it is cleared, the player leaves or the resource that
set it stops, and sends it again when `native-rank` starts on that client (a join, a restart):

| Call | Does |
| --- | --- |
| `NativeRank.SetFor(player, key, value)`, `NativeRank.SetFor(player, table)` | Sets keys on one player's bar. Returns `ok, problem`. |
| `NativeRank.UpdateFor(player, table)` | The same as `SetFor(player, table)`. |
| `NativeRank.ClearFor(player)` | Clears what this resource set for the player. |
| `NativeRank.GetFor(player, key)` | One key, or with no key a copy of every key with `owner`, or `nil`. |

A server set and a client set are one bar: whichever came last shows. The owner is the resource's
name on both sides, so a resource's client can change or `Clear` what its server set.

## Who owns the bar

The last resource to set a key owns the bar, as there is one bar: its own keys from before stay,
another resource's go (so a key it didn't set shows its default). `Clear` only acts on the
caller's own rank. A rank goes
when the resource that set it stops.

The bar shows its defaults from the moment `native-rank` starts (which is game load, as it starts
on join), and again after a `Clear` or when the owner stops: rank 1, the player's name as the
header and an empty meter (Senexis 2026-10-30; before, the bar stayed empty until a rank was set).
The name comes from the server (sent in answer to `native-rank:ready`): right after joining, the
client's own `GetPlayerName(PlayerId())` gives the placeholder "Player 1" until the join has
synced (WD1), so that is only the fallback until the server's name arrives.
Only when `native-rank` itself stops does it remove its datastore container, after writing empty
fields: the wheel keeps the last values it was given when the container goes (RK13).

## Config and debug

`native-rank/config.lua` sets no library settings (each keeps its default, so all checks are off:
the bar is information only). The bar has no settings of its own: the header's alphas are the game's
(`100`, and `40` faded).

Convars: `native_rank_debug 1` (warnings about refused values and calls that do nothing),
`native_rank_trace 1` (every write of the bar). `/native_rank state` prints the owner and the
values on the bar.

## Core design

- `shared/values.lua`: `Values.Check(patch)`, `Values.Merge(current, patch)` and `Values.Read(values, key)`, used by both sides, so
  the server refuses what the client would.
- `client/bar.lua`: writes `mp_rank_bar` through `NativeLib.Bind` (only changed fields), removes
  it on `Clear`, and writes it again when the player's language changes (the header's text and
  number format follow the language).
- `client/bridge.lua`: the exports `client/api.lua` calls, the server's `native-rank:set` and
  `native-rank:clear` events, and resources stopping.
- `server/main.lua`: each player's rank by owner, the exports `server/api.lua` calls, and
  `native-rank:ready` (a client asking for its rank again when `native-rank` starts on it).

No library change: nothing here is repeated by another resource.

## The game's data

`net_main_offline` adds the container at the datastore root and fills it each time the player's
XP changes (`func_1234` in `script_mp_rel/_aggregate.c`):

| Field | Kind | Game's default | The game writes |
| --- | --- | --- | --- |
| `mp_rank_bar.rank_text` | string | `"0"` | the rank, as digits |
| `mp_rank_bar.rank_header_text` | string | `"0/0"` | `PLAYER_RANK_HEADER_TEXT` filled with XP into the rank and the rank's span; at rank 999 the rank's start XP twice |
| `mp_rank_bar.rank_header_text_alpha` | int | `100` | `100`; `40` at rank 999 |
| `mp_rank_bar.xp_bar_minimum` | int | `0` | the XP the rank starts at |
| `mp_rank_bar.xp_bar_maximum` | int | `1` | the XP the next rank starts at |
| `mp_rank_bar.xp_bar_value` | int | `0` | the player's total XP |

The wheel scene (`hud/wheel_menu_host`) instances the `mp_rank_bar` template in `PAN_MpRankBarHudVis`
at its top left, binding `RankText`, `HeaderText` (text and alpha) and `Meter` (minimum, maximum,
value) to those absolute paths, inside a `uiBehaviorHudVisibility` for
`HUD_VISIBILITY_SLOT_MP_HUD_PLAYER_RANK`. The template (`core/mp_rank_bar`) is the shield
(`toasts_mp_generic` / `MP_RANK_TOAST`) with the rank, the header and a segmented meter on
`generic_textures` / `MENU_BAR`. The flow streams it with the wheel, so the bar exists only while
the wheel does.

## Not in this resource

- The rank-up toast (`_UI_FEED_POST_RANKUP_TOAST`) and the XP gain feed: separate game UIs, a
  follow-up if wanted.
- The pause menu's player rank (`player_menu_data`): part of the game's player menu.
- A leveling system: XP curves and saving belong to the server's own resource (native-rewards has
  its own for season passes).

## In-game answers

From the in-game set of 2026-10-28:

- RedM shows the bar in the wheel. Before any rank is set it shows an empty shield, no header and
  an empty meter (RK1).
- Removing the container leaves the last values on the wheel, so `Clear` writes empty fields
  first (RK13-RK16). Writing the game's own defaults shows "0" and "0/0" instead (RK14).
- The meter jumps between values, as the game's does (RK7).
- The header's alpha is 0-100: 255 looks the same as 100 (RK10).
- Long texts fit; the shield's text shrinks a little (RK12).
- German number separators work; the game has no other text for "XP" (RK21).

From the wheel displays run (WD7, WD10, WD11, WD14, 2026-11-29, examples running, not a fresh
join): the bar shows on the wheel with every key on its default, rank 1 with the player's name and
an empty meter, `/rankdemo show` gives shield 12 with "3,000 / 12,000 XP" and a meter about a
quarter full, and going back to defaults (`/rankdemo off`, a prestige with `restart example-rank`,
`stop example-rank` then `restart native-rank`) shows rank 1 with the name at once. Right after a
fresh join (WD1) is not yet seen.

Still to see: the bar empty after `Clear`, a restart or a reconnect (RK13, RK15, RK16, RK20).
