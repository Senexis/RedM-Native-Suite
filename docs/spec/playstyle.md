# native-playstyle

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-playstyle` shows the game's passive icon, the small shield at the bottom left of the
screen next to the minimap. The icon is a handle with a setter for each of its two bindings, and
a helper posts the feed tickers Red Dead Online posts for each playstyle step. It switches
nothing: Red Dead Online's **Defensive** and **Offensive** playstyles (the delays, the passive
flag, revoking on an attack, remembering, the server's state bag) run in `example-playstyle`.

> Playstyle should be timed and attack cancelled in the example. Again, UI only. (Senexis,
> 2026-10-25)

The icon's data was first written up by Senexis in
[rdr3_discoveries](https://github.com/femga/rdr3_discoveries/tree/master/databindings/other/passiveicon).
Everything below was read from the game's UI files (`hud/passive_icon`,
`hud/mp_hud_generic_root`) and the decompiled MP script that drives it (`net_main_offline`).

## Contents

1. [At a glance](#at-a-glance)
2. [Why its own resource](#why-its-own-resource)
3. [The icon](#the-icon)
4. [The icon's handle](#the-icons-handle)
5. [Tickers](#tickers)
6. [Events](#events)
7. [The example's playstyle](#the-examples-playstyle)
8. [Config and debug](#config-and-debug)
9. [The game's data](#the-games-data)
10. [Not in this resource](#not-in-this-resource)
11. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-playstyle"
client_script "@native-playstyle/client/api.lua"
```

```lua
local icon = NativePlaystyle.GetIcon()
icon:SetState("pending") -- pulses
icon:SetVisible(true)
NativePlaystyle.PostTicker("enabling", 30) -- "Defensive will enable in 30 seconds..."
```

## Why its own resource

The icon belongs to the player, not to a match HUD (`native-hud`, the central info block, one
HUD owned by one resource at a time): any resource may show it, and it lasts the whole session.
So it is a resource of its own, and small.

## The icon

`hud/passive_icon` is a 32x32 panel with one image, `generic_textures_tu` / `shield_passive`,
instanced by `mp_hud_generic_root` under `PAN_MpHud_PassiveIcon_Container` and bound to the
top-level datastore container `PassiveIcon`:

| Field | Type | Meaning |
| --- | --- | --- |
| `isVisible` | bool | shows the shield |
| `setState` | int | the shield's style: 1 `HUD_PASSIVE_PENDING`, 2 `HUD_PASSIVE_SET`, 3 `HUD_PASSIVE_REVOKE` (any other value reads as `HUD_PASSIVE_SET`) |

At `setState = 1` the image also loops `passive_alpha_pulse`, so "pending" pulses. The panel
sits in the HUD visibility slot `HUD_VISIBILITY_SLOT_MP_PLAYSTYLE_ICON` (its container in
`HUD_VISIBILITY_SLOT_RPG_ICONS`), so the game hides it with the rest of the HUD.

In the API the styles are named `"pending"`, `"defensive"` and `"revoked"`.

## The icon's handle

`NativePlaystyle.GetIcon()` returns the icon's handle, with one key per binding:

| Key | Binding | Value | Default |
| --- | --- | --- | --- |
| `visible` | `isVisible` | boolean | `false` |
| `state` | `setState` | `"pending"`, `"defensive"` or `"revoked"` | `"defensive"` |

It takes every form of [U12](../notes/ui-only.md): `icon:Set(key, value)`, `icon:Set<Key>(value)`,
`icon:Set({ ... })`, `icon:Update({ ... })`, `icon:Get(key)` and `icon:Get<Key>()`. `nil` (or
`NativePlaystyle.unset` in a table) gives a key back to its default. A refused key or value
returns `false` with a warning.

The last resource to set a key wins; `Get` returns the key as it shows. When a resource stops,
the keys it set go back to their defaults. The API keeps the keys its resource set and gives them
to native-playstyle again when it restarts (then raises `start`). The state is written before
`isVisible`, so the shield never shows in its last style for a frame. The icon is hidden when
native-playstyle starts and stops, as the game's datastore outlives a restart.

## Tickers

`NativePlaystyle.PostTicker(step, seconds)` posts the ticker the game posts for a step, with
`_UI_FEED_POST_FEED_TICKER` as the game's `func_818` does. Nothing posts one by default.

| Step | Game text |
| --- | --- |
| `enabling` | `DEFENSIVE_INITIAL` "Defensive will enable in 30 seconds..." |
| `defensive` | `DEFENSIVE_CONFIRMED` "Defensive enabled" |
| `disabling` | `OFFENSIVE_INITIAL` "Defensive will disable in 30 seconds..." |
| `offensive` | `OFFENSIVE_CONFIRMED` "Offensive enabled" |
| `revoked` | `NET_DEFENSIVE_DISABLED` "Defensive disabled" (red) |

The two "in 30 seconds" texts are the game's only when `seconds` is 30 (the default); otherwise
our own text says the real number. In-game (2026-10-25) only `NET_DEFENSIVE_DISABLED` is in the
texts RedM always has; the game's multiplayer main script loads the text block `MSMN` first, so
the resource asks for it when it starts. A game text that is still missing falls back to our own
English one (`locales/en.lua`). The game text keys stay in the core, so the example uses none.

## Events

| Event | Fields | When |
| --- | --- | --- |
| `start` | none | native-playstyle started again, after the API gave it the icon's keys |

The icon has no player actions, so there are no other events.

## The example's playstyle

`example-playstyle` runs the game's rules with the handle and the helper, for a server to copy
(`client/playstyle.lua`, `ExamplePlaystyle`). The game keeps one of five modes per player
(`net_main_offline`, the global the scripts read with `func_1247`); the example keeps the same
five:

| Mode | Icon | Passive flag | What it is |
| --- | --- | --- | --- |
| `offensive` | hidden | off | the default |
| `enabling` | pending (pulses) | off | going Defensive; done after `enableDelayMs` |
| `defensive` | defensive | on | Defensive |
| `disabling` | pending (pulses) | on | leaving Defensive; done after `disableDelayMs` |
| `revoked` | revoked | off | Defensive was taken away; back to `offensive` after `revokedShowMs` |

- **Steps.** Each step posts its ticker (`PostTicker`) and the example plays the game's sound
  (`Defense_Enabled` to `defensive`, `Defense_Disabled` to `offensive`, `RDRO_Notoriety_Sounds`).
  A cancel and the return from `revoked` are quiet.
- **Switching.** `ExamplePlaystyle.SetDefensive(on, { instant, silent, force })`: from a mode on
  its way to the other it cancels; asking again returns `false, "already"`; `/playstyle block`
  makes every switch return `false, "blocked"` unless `force`.
- **The passive flag.** `NETWORK_SET_PLAYER_IS_PASSIVE`, set where the game sets it, and cleared
  when the example stops.
- **Revoking.** `ExamplePlaystyle.Revoke()`, and with `revokeOnAttack` the example reads the
  game's `EVENT_ENTITY_DAMAGED` events (through `NativeLib.GameEvents`) while the mode is
  `enabling`, `defensive` or `disabling`, and revokes when the player's ped hurt another player's.
  The game does the same for hostile acts.
- **Remembering.** With `remember`, the KVP `example_playstyle:mode` keeps the playstyle
  (`enabling` as `offensive`, `disabling` as `defensive`) and it is put back without a delay or
  ticker when the example starts.
- **The server.** The client reports each mode; the example's server keeps it in the player's
  state bag (`Player(source).state.playstyle`, replicated) and switches a player with the net
  events `example-playstyle:setDefensive` and `example-playstyle:revoke`.

## Config and debug

`native-playstyle/config.lua` has only the library's settings: `slowWarningMs`,
`watchIntervalMs`, `launchWaitMs`, `units` and `interrupts` (all off: the icon never closes).
The playstyle's settings are the example's (`example-playstyle/config.lua`): `enableDelayMs`
(30000), `disableDelayMs` (30000), `revokedShowMs` (3000), `setPassive`, `revokeOnAttack`,
`remember`, `tickers` (all true) and `sounds`.

`set native_playstyle_trace 1` logs every icon write; `set example_playstyle_trace 1` every mode
change. `/native_playstyle` prints the icon's keys and who set each.

## The game's data

- `net_main_offline` adds the container and fields with `_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH("", "PassiveIcon")`,
  `isVisible` (false) and `setState` (0), and writes them with `_DATABINDING_WRITE_DATA_*`.
- Mode changes: 0 to 1 writes visible + 1 and posts `DEFENSIVE_INITIAL`; 1 to 2 after the
  enable tunable writes visible + 2, plays `Defense_Enabled` and sets the passive flag; 2 to 3
  writes visible + 1 and posts `OFFENSIVE_INITIAL`; 3 to 0 after the disable tunable hides the
  icon, plays `Defense_Disabled` and clears the flag; a revoke writes visible + 3, clears the
  flag, and the icon hides 3 seconds later (mode 4 to 0).
- The game also tells the player's posse when its leader switches (`func_1260`/`func_3029`) and
  marks the player in the player list (`func_1251`); both need Red Dead Online's posse and
  player list, which RedM doesn't run.

## Not in this resource

- The playstyle itself: the example's (see above).
- The gamer tag shield over Defensive players' heads (`GAMERTAG_DEFENSIVE_PLAYER`). A resource
  can read the example's state bag and draw it.
- The game's notoriety, posse and player list rules, and a menu to switch playstyles.

## Open questions

None left. Not built: the shield on Defensive players' gamer tags (`GAMERTAG_DEFENSIVE_PLAYER`).
What the passive flag changes between two players was not tested: Senexis ruled it out of scope
for the example.

Answered by Senexis's runs. The first (2026-10-25) showed every mode change working, the passive
flag set and the icon showing; `DEFENSIVE_INITIAL`, `DEFENSIVE_CONFIRMED`, `OFFENSIVE_INITIAL`
and `OFFENSIVE_CONFIRMED` were empty without `MSMN`. The second (2026-10-29, after the UI-only
change) passed every step: the icon's styles, the tickers and sounds of each step, blocking,
the server's switches, the icon by hand, remembering, restarts of either resource, hiding with
the rest of the HUD, and sitting next to `native-hud`'s timer without clashing.
