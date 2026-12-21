# native-objectives

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-objectives` shows the game's objective line for any resource: the short instruction at
the bottom center of the screen ("Plant the ~o~Dynamite~s~"), and the row of step dots
(breadcrumbs) above it that the game's missions use to show how far along a job the player is.
It is new to the suite (there is no old resource), built on [native-lib](lib.md) in v2's style,
from the game's UI files and the multiplayer mission scripts that drive the line.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Concepts](#concepts)
4. [Client API](#client-api)
5. [Events](#events)
6. [Config and debug](#config-and-debug)
7. [Resource layout](#resource-layout)
8. [Why its own resource](#why-its-own-resource)
9. [Testing](#testing)
10. [Not in this resource](#not-in-this-resource)
11. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-objectives"
client_script "@native-objectives/client/api.lua"
```

```lua
local objective = NativeObjectives.Show({
    steps = {
        "Plant the ~o~Dynamite~s~",
        "Lay the wire out of the ~o~blast radius~s~",
        "Use the ~o~Detonator~s~",
    },
})

objective:Next()  -- the second dot lights up and the line says the second step's text
objective:Back()  -- back to the first step: its dot flashes as failed
objective:Hide()
```

## The game UI

Everything below is read from `Widgets/hud/feeds/objective_feed`, `objective_breadcrumb` and
`objective_template`, and from `fm_mission_controller` and `net_main_offline` in the MP scripts.

**The line** is the feed's objective channel (`kFeedChannel_Objective`, channel 3). A script posts
it with `_UI_FEED_POST_OBJECTIVE(data, display, true)`:

- `data` is a struct of 13 slots, as for a toast (the scripts' stack keeps 13 for it, and the
  display struct starts at slot 13), of which they set 4. A smaller struct made the native throw
  in game. The 4: the duration in ms (`-1` until cleared, as the missions post
  it; a short notice such as "You cannot carry any more of this item." uses 7500), two slots the
  scripts leave 0, and a flags slot that one tutorial sets to `1 | 2` (unknown, see
  [Open questions](#open-questions)).
- `display` is 2 slots, the text in the second. The scripts pass a text key or a var string.
- The scripts clear the channel (`UI_FEED_CLEAR_CHANNEL(3, true, false)`) before every post, so
  a new text replaces the old one with the fade-in again. The channel plays `HUD_OBJECTIVE` on
  each line, at most once every 5 seconds (the UI file's `SoundCooldown`).
- The channel keeps counting while the HUD is hidden (`ConsumeMessagesWhileHidden`), and the
  whole block follows `HUD_VISIBILITY_SLOT_FEED_OBJECTIVE`.

**The breadcrumbs** are a UI item list read from `ScriptDatastoreRoot.ObjectiveSequence`:

```
ObjectiveSequence : container
├── Enabled : bool            -- the dots' alpha: 0 or 100
├── Objectives : UI item list -- one item per step, template "objective_breadcrumb"
└── Objective0..n : container -- the items, added under ObjectiveSequence itself
    ├── IsCurrent : bool      -- the dot's alpha: 30 or 100
    └── Failed : bool         -- plays the dot's objective_failed animation when it turns true
```

- A dot is `hud_textures/breadcrumb`. The current one is full, every other one 30% (done and not
  yet done look the same).
- The dots show **only while the line shows**: their panel's `Visible` binds to the channel's
  `IsMessageShowing`. Steps without a text show nothing.
- The game's mission controller makes at most 6 dots, adds them as `Objective0`, `Objective1`, ...
  in order, and removes each container (`_DATABINDING_REMOVE_DATA_ENTRY`) before it clears the
  list and turns `Enabled` off.
- Moving to a step writes the old step's `IsCurrent` and `Failed` false, then the new step's
  `IsCurrent` true and `Failed` set to whether the new step is **before** the old one. So the
  dot that flashes is the step the player was sent back to, as in the dynamite job: when the
  wire is walked back into the blast radius, "Set up the Detonator" goes back to "Lay the wire",
  and that dot flashes.

## Concepts

- **One objective at a time.** There is one objective line, so there is one objective.
  `NativeObjectives.Show` replaces the one on screen, also another resource's (that resource gets
  the `replaced` event). A resource's objective goes when it stops.
- **Steps.** `steps` is a count, or a list with each step's text. With texts, moving to a step
  posts its text; an objective's own `text` stays over the steps' texts until it is set back to
  `nil`. Steps past `Config.maxSteps` (6, as the game's missions) are left out with a debug
  warning.
- **A step back flashes.** `SetStep` to an earlier step plays the failed flash on that step's
  dot, as the game does; `failed = true` or `false` overrides it either way.
- **Only changes are written.** The same text again posts nothing (no fade, no sound); a step
  change writes only the dots' fields that changed (`NativeLib.Bind`).
- **Timed lines.** With `durationMs` the line shows for that long from its latest post (each new
  text posts a full duration). The core watches the line while a timed objective shows: when the
  feed is done with it (`UI_FEED_GET_MESSAGE_STATE` 3 or more) or its time plus
  `Config.expireGraceMs` has passed, the objective ends, `onExpire` runs and `expired` and
  `hidden` are raised. An untimed objective shows until it is hidden.
- **The pause menu's objective** (unverified). With `pauseMenu = true` each post also calls
  `UiLog.SetCachedObjective(text)` and `UiLog.SetHasDisplayedCachedObjective()`, as the game's
  mission scripts do beside their objective post. Hiding, replacing or stopping the objective,
  clearing its text and setting the key false call `UiLog.ClearCachedObjective()`, only when we
  set the cache. Unlike `sound` and `fastFade` it applies at once. No UILOG native has been
  checked in game, and that the pause menu's `Log.CurrentObjective` shows the cache is inferred
  ([uilog.md](../notes/ui-natives/uilog.md)).
- **Texts** are a string (game color codes such as `~o~` work), a number, or a text value:
  `NativeObjectives.GetGameText(key)` for the game's texts, or `NativeLib.Text.GetText(key)` for
  the resource's own translated texts.

## Client API

`@native-objectives/client/api.lua` defines `NativeObjectives` in the consumer.

| Call | Does |
| --- | --- |
| `NativeObjectives.Show(definition)` | Shows an objective, replacing the one on screen. Gives an objective, or nil. |
| `NativeObjectives.Hide()` | Hides this resource's objective; another resource's stays. |
| `NativeObjectives.IsShown()` | Whether any objective is on screen. |
| `NativeObjectives.GetGameText(key)` | A game text value, for any text. |
| `objective:SetText(text)` | Changes the line's text; nil goes back to the step's text. |
| `objective:SetStep(step, failed?)` | Moves to a step, from 1. |
| `objective:Next()` / `objective:Back()` | One step on or back; false at the ends. |
| `objective:SetSteps(steps, step?)` | Replaces the steps: a count, a list of texts, or false. |
| `objective:GetStep()` | The current step and the number of steps. |
| `objective:Set(key, value)`, `objective:Set(table)`, `objective:Set<Key>(value)`, `objective:Update(table)` | The suite's setter forms (U12) for `text`, `steps`, `step`, `durationMs`, `sound`, `fastFade`, `pauseMenu` and `onExpire`; steps go before step. |
| `objective:Get(key)`, `objective:Get<Key>()` | One key as it was set (`steps`: the list of texts, or the count). |
| `objective:Hide()` / `objective:IsShown()` | Hides it, or whether it is the one on screen. |

The definition: `text`, `steps`, `step` (from 1, the first by default), `durationMs`, `sound`
(true by default), `fastFade` (false by default), `pauseMenu` (false by default, unverified, see Concepts) and `onExpire`. Any other key warns in debug mode. Once an objective is hidden or replaced its
methods do nothing and give `false`, with a debug warning.

## Events

Local client events, for any resource:

| Event | Arguments | When |
| --- | --- | --- |
| `native-objectives:shown` | `resource`, `objectiveId` | An objective showed. |
| `native-objectives:hidden` | `resource`, `objectiveId` | An objective was hidden or ran out. |
| `native-objectives:replaced` | `resource`, `byResource` | Another resource's objective replaced it. |
| `native-objectives:expired` | `resource`, `objectiveId` | A timed line ran out. |

## Config and debug

`native-objectives/client/config.lua`: `maxSteps` (6), `checkIntervalMs` (250, how often a timed
line is checked), `expireGraceMs` (1000). It sets no library settings, so every interrupt
stays off (the library's default): the line is information and never closes for the
player's state. Debug mode is `setr native_objectives_debug 1`, trace lines
`setr native_objectives_trace 1`. `/native_objectives state` prints the objective on screen and the pause menu's cached
objective (unverified).

## Resource layout

```
native-objectives/
  fxmanifest.lua
  client/
    api.lua         -- NativeObjectives for other resources
    namespace.lua   -- NativeObjectives and its NAME, given to NativeLib.Configure
    config.lua      -- the settings
    render.lua      -- the feed line and the ObjectiveSequence datastore
    state.lua       -- the one objective, its steps and its duration
    bridge.lua      -- the exports api.lua calls, cleanup when a resource stops
    commands.lua    -- /native_objectives state
[examples]/example-objectives/   -- /objectivesdemo, and /test_objectives for the test set
```

No locales: the resource has no texts of its own.

## Why its own resource

The objective line is a feed of its own at the bottom of the screen, with its own datastore.
`native-hud` is the multiplayer match HUD (the central info flow block and its state machine at
the top center) and shares nothing with it: no flow, no state machine, no HUD context, and a
mission shows both at once, from different owners. Folding it into `native-hud` would give one
resource two unrelated "one at a time" owners. Nothing moved into `native-lib`: no other resource
posts on the objective channel yet (the suite's DRY rule), so the post stays here; if another
resource needs it, it moves next to `NativeLib.Feed`'s toasts.

## Testing

`tests/native-objectives/objective_test.lua` runs `native-objectives` with two consumers, and
`tests/example-objectives/objectives_command_test.lua` runs `example-objectives`, on the mock with
the real library (CI step "Unit tests"). They check the line's posts, the dots' fields, steps and
the failed flash, timed lines, sound and fade, ownership and every demo. In-game results:
[in-game-results.md](../notes/in-game-results.md).

## In-game answers

Round 1 (OB1-OB27, 2026-10-28):

- The line, its colors, wrapping, the step dots, the failed flash (a brief red before the next
  dot lights), reposting the same text, hiding under the map and pause menu, and restarts all
  work as built (OB1-OB15, OB25-OB27).
- Timed lines went almost at once (OB16, OB17): the line counted as done once its feed message
  reached state 3, but the game's scripts take every state up to 4 as still showing (`<= 4`;
  `> 5` is gone). A line now ends when its state is past 4. `NativeLib.Feed.Remove` had the same
  limit and now removes a toast in states up to 4.
- The flags slot (the fourth): 1 plays the sound and fades in faster, 2 leaves the sound out, 3
  both. Any value in the second or third slot made the native throw (`exception at address`).
  The build keeps all three at 0: the sound with the normal fade (OB19-OB24).
- No debug warning showed for ten steps (OB9). The set's setup used `set`, which doesn't reach
  the client; round 2 uses `setr`.

Round 2 (OB28-OB32, 2026-10-29):

- Timed lines stay for their duration and end when the feed is done with them, also behind the
  pause menu (OB28-OB30). The steps warning and the post trace show with `setr` (OB31-OB32).
- Senexis asked for the flags slot as options: an objective takes `sound` (false mutes it) and
  `fastFade` (true fades in faster), applied from the line's next text on.

Round 3 (OB33-OB36, 2026-10-29): all pass. `sound = false` fades in without the sound,
`fastFade` fades in faster, and a line that turns its sound off replaces the last one silently.

## Not in this resource

- **A server API** (`ShowFor(player, ...)` as the shop's `OpenFor`). Missions are often run on
  the server, but a server can already send its own event to its client script; see the open
  questions.
- The other bottom feeds (`mission_name_feed`, `location_feed`, `subtitle_feed`, the shards) and
  the help text at the top left (`NativeLib.Feed.PostHelp`).

## Open questions

For Senexis; the build uses the first answer until told otherwise.

1. **The flags slot.** Answered (OB19-OB24): 1 fades in faster, 2 mutes the sound. Senexis
   asked for both as options (round 2): the `sound` and `fastFade` keys.
2. **More than 6 dots.** Only the scripts cap the dots at 6; the UI file has no limit. Keep 6 or
   raise `Config.maxSteps` if more show fine?
3. **A server API.** `NativeObjectives.ShowFor(player, definition)` and friends, or leave it to
   each resource's own events?
