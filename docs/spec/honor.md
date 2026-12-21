# native-honor

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Still to
test: the bar's default display in [testing/wheel-displays.md](../testing/wheel-displays.md).

`native-honor` shows the game's honor bar: the thin bar in the bottom middle of the screen with a round
icon that moves along it from the red, bad end to the white, good end, which the game shows for a few
seconds when the player's honor changes. Any resource can set where the icon sits and show the
bar, with the same rules as the rest of the suite: no NUI, only the game's own UI files and
natives. It is built on [native-lib](lib.md).

The bar is a view. It never decides a player's honor: the resource that keeps honor (a server
script, a role system) tells it which of the game's 16 levels to show.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Levels](#levels)
4. [Showing the bar](#showing-the-bar)
5. [Who owns the bar](#who-owns-the-bar)
6. [Client API](#client-api)
7. [Server API](#server-api)
8. [Events](#events)
9. [Config and debug](#config-and-debug)
10. [Resource layout](#resource-layout)
11. [Testing](#testing)
12. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-honor"
client_script "@native-honor/client/api.lua"
```

```lua
-- The icon moves to level 12 and the bar shows for 4 seconds, as the game does
NativeHonor.SetLevel(12)

-- Keep the bar up while a menu about honor is open, then let it go
NativeHonor.Show()
NativeHonor.Hide()

-- From the server
NativeHonor.SetLevelFor(source, NativeHonor.GetLevelFor(honor, -100, 100))
```

## The game UI

Read from `Widgets/hud/honor_display` (in `Screens/hud/hud`, the always-loaded HUD scene) and
from `net_main_offline` and the story mode scripts that drive it.

- **Widget** `PAN_HonorDisplay`: a gradient bar (`honor_display` dictionary, `HONOR_BAR_GRAD_HALF`
  twice, red on the left) and an icon panel. The widget has the HUD visibility slot
  `HUD_VISIBILITY_SLOT_HONOR`, hidden by default.
- **Datastore** `RPGStatusIcons.HonorIcon.State`, an int, the only field. The icon's position
  (`uiHonorDisplayAnimationBehavior`, animation `honor_display_linear`), its texture and its color
  are all bound to it:

  | State | Position | Texture | Color |
  | --- | --- | --- | --- |
  | 1-8 | 0, 1/16 ... 7/16 | `HONOR_BAD` | `COLOR_HONOR_0` ... `COLOR_HONOR_7` |
  | 9-16 | 8/16 ... 15/16 | `HONOR_GOOD` | `COLOR_HONOR_8` ... `COLOR_HONOR_15` |
  | anything else | 1/2 | `HONOR_GOOD` | `COLOR_HONOR_8` |

  So the game's starting value 0 looks exactly like level 9.
- **HUD context** `HUD_CTX_HONOR_SHOW` shows the slot. `HUD_CTX_INPUT_REVEAL_HUD` (the game's
  "reveal the HUD" input) shows it too, so a player who holds that input sees the bar with the
  level last written.
- **How the game uses it**: `net_main_offline` adds the container with
  `_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH("", "RPGStatusIcons")`, then `HonorIcon` and `State`
  (0). On an honor change it enables `HUD_CTX_HONOR_SHOW`, writes the new state and keeps the
  context for 4000 ms (a hide time of `GET_GAME_TIMER() + 4000`, checked every frame), then
  disables it. The story mode scripts and `shop_honor_mp` enable and disable the same context.
  It also sends the value to the companion app (`HONORMETERVALUE`), which `native-honor` leaves
  out.

## Levels

A level is one of the game's 16 states: 1 is the worst honor, 16 the best, 1-8 show the bad icon
and 9-16 the good one. The bar holds the middle level, 9, while no resource set one (Senexis 2026-10-30):
`native-honor` writes it when it starts (game load), without showing the bar, and
`NativeHonor.SetLevel(nil)` goes back to it. When `native-honor` stops it writes the game's own 0
back (which looks like level 9).

Honor systems keep a number of their own, so `NativeHonor.GetLevelFor(value, min, max)` turns a
value in a range into a level: the range is cut into 16 equal parts, values outside it are
clamped, and the middle of the range lands on 9 (the first good level). It is a plain function in
both APIs, so it works on the client and on the server.

## Showing the bar

- `SetLevel(level)` shows the bar for 4000 ms (the game's time), as the game does on
  every change; `{ show = false }` changes the level without showing it, and `{ showMs = n }`
  shows it for another time. Setting the level to what it already is does not show the bar.
- `Show(ms)` shows the bar for `ms`, or until `Hide()` when `ms` is left out.
- A timed show that starts while another runs moves the hide time to whichever is later.
- The context is enabled before the state is written in the same frame, as the game does, so the
  icon moves from the old position to the new one on screen.
- Nothing runs while the bar is hidden: one thread waits for the hide time while a timed show
  is on.

## Who owns the bar

There is one bar, so the level is the last one set, by any resource. Each resource's own shows
are kept apart:

- A resource's `Show()` without a time holds the bar up until that resource calls `Hide()` or
  stops. While any resource holds it, the bar stays up.
- `Hide()` drops the calling resource's hold and its timed show; other resources' shows stay.
- When the resource that set the level stops, the level is cleared, so a stopped resource leaves
  no honor behind.
- The server API acts as the server-side resource that called it.

## Client API

`@native-honor/client/api.lua` defines `NativeHonor`:

| Call | What it does |
| --- | --- |
| `NativeHonor.SetLevel(level, options?)` | Sets the level (1-16, or nil to clear) and shows the bar; `options.show = false` to not show it, `options.showMs` for another time. Returns false for a level outside 1-16. |
| `NativeHonor.GetLevel()` | The level a resource set, or nil while none did (the bar shows 9). |
| `NativeHonor.Set("level", level, options?)`, `NativeHonor.Set(table, options?)`, `NativeHonor.Update(table, options?)`, `NativeHonor.Get("level")` | The suite's other setter forms (U12), the same as `SetLevel` and `GetLevel`. |
| `NativeHonor.GetLevelFor(value, min, max)` | The level for a value in a range. |
| `NativeHonor.Show(ms?)` | Shows the bar for `ms`, or until `Hide`. |
| `NativeHonor.Hide()` | Drops this resource's shows. |
| `NativeHonor.IsShown()` | Whether the bar is up, for any resource. |

## Server API

`@native-honor/server/api.lua` defines `NativeHonor` on the server, with `GetLevelFor` and:

| Call | What it does |
| --- | --- |
| `NativeHonor.SetLevelFor(player, level, options?)` | `SetLevel` on that player's client. |
| `NativeHonor.SetFor(player, "level", level, options?)`, `NativeHonor.SetFor(player, table, options?)`, `NativeHonor.UpdateFor(player, table, options?)` | The same as `SetLevelFor`. |
| `NativeHonor.ShowFor(player, ms?)` | `Show` on that player's client. |
| `NativeHonor.HideFor(player)` | `Hide` on that player's client. |

Player `-1` is every player, as for `TriggerClientEvent`.

## Events

`native-honor:levelChanged` (client, local): `level, previous, resource` whenever the level
changes, with nil for a cleared level. Listen with `AddEventHandler`.

## Config and debug

`native-honor/config.lua`: `hudContext` (`HUD_CTX_HONOR_SHOW`). It sets no library settings, so
every interrupt stays off (the library's default): the bar is information and never
closes for the player's state, and the game hides it where it hides the rest of the HUD.

`/native_honor state` prints the level, who set it, whether the bar is up and each resource's
shows. `setr native_honor_debug 1` turns on the debug warnings (a level outside 1-16).

## Resource layout

```
native-honor/
  fxmanifest.lua
  config.lua            the bar's settings and the library's
  client/api.lua        NativeHonor for consumers
  client/honor.lua      the level, the shows, the context and the field
  client/bridge.lua     exports, the server's events, stopped resources
  client/commands.lua   /native_honor
  server/api.lua        NativeHonor on the server
[examples]/example-honor/   /honor: levels, a held show, a walk from 1 to 16, a value range
tests/native-honor/          the offline tests (tests/example-honor/ for the example)
docs/site/honor/             the docs site section
```

Nothing moved into native-lib: no other resource repeats this code.

## Testing

- **Offline** (`tests/native-honor/`, `tests/example-honor/`): levels and the field, clearing, the
  context with timed and held shows, hide times that extend, the owner rules, a stopped resource, the server events,
  `GetLevelFor` and the example's commands.
- **In game**: answered 2026-10-28 (HO1-HO27, all pass), logged in
  [in-game-results.md](../notes/in-game-results.md).

## In-game answers

From the in-game set of 2026-10-28:

1. **Existing container.** RedM has no `RPGStatusIcons` container of its own (the handle is 0),
   so the core adds it as the game's script does, and the bar shows that way.
2. **Movement.** The icon moves to the new level as the game's own bar does. A level written
   while the bar is hidden shows at the new level once the bar appears.
3. **Flash and reveal.** The bar behaves as the game's; the reveal HUD input shows it too, at
   the level last set.
