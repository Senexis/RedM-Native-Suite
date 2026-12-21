---
beta: true
---

# Prompts

A prompt is the key hint the game draws at the bottom right: a key, a text and, for a hold, a ring
that fills. `NativeLib.Prompts` makes one per mode (press, holds, mashes), puts it in a group with
tabs or on an entity or a volume, and tells you when it completes. The game keeps a prompt after the
resource that made it stops, so the library deletes a resource's prompts when it stops. An in-game
run on b1491 (2026-12-03) checked every constructor but `PressedTimed`; what is still
(unverified) was not reached.

::: tip Try it
`example-prompts` has one command per mode and per live setting, `/prompt1` to `/prompt20`; each
prints in the F8 console what to look for. `/prompts clear` removes everything it made.
:::

## Making a prompt

```lua
local Prompts <const> = NativeLib.Prompts

local press = Prompts.Press("INPUT_CONTEXT_A", "Open")
press:OnDone(function()
    print("opened")
end)

local hold = Prompts.Hold("INPUT_CONTEXT_B", "Hold to loot", { holdType = "SHORT_TIMED_EVENT" })
hold:OnDone(function()
    print("looted")
end)
```

The prompt shows at once and works until you `Delete` it, its entity goes away or your resource
stops. Without handlers, ask it: `IsDone()` is true for one read each time it completes.

| Constructor | Mode |
| --- | --- |
| `Press(control, text, options)` | Completes when pressed; `release = true` completes on the release |
| `Hold(control, text, options)` | A hold: `holdType` (a standardized type, filling in 260 ms `SHORT_TIMED_EVENT_MP`, 300 `SHORT_TIMED_EVENT`, 597 `MEDIUM_TIMED_EVENT`, 1498 `LONG_TIMED_EVENT`, 2008 `PLAYER_FOCUS_TIMING`, 3010 `PLAYER_REACTION_TIMING`, 5002 `RUSTLING_CALM_TIMING`) or `holdMs` (1003 ms for 1000); `autoFillMs` fills by itself in that time (4040 ms for 4000) and `decay` drains what the presses added. `holdType` is `SHORT_TIMED_EVENT` by default; with `autoFillMs`, `holdMs` is 570 by default. One completion per hold, however long the key is held |
| `HoldIndefinitely(control, text, options)` | A hold that never completes, however long it is held; read `IsHeld()` |
| `PressedTimed(control, text, options)` | A press with a time limit, `timeMs` (1000 by default); it can fail |
| `Mash(control, text, options)` | Mash the key: `mode` is `plain`, `autoFill`, `resistance`, `manual` or `indefinite`, with `mashes` (10 by default), `canFail` (`resistance` and `manual` fail at zero), `startProgress`, `autoFillMs` (4000 by default), `decreaseSpeed` (4.0 for `resistance`, 0.15 for `manual`) and the manual tuning (`increasePerPress`, `decaySpeed`, `growthSpeed`). A failed mash restarts |

The control is an input name or hash, or a list of them. Every constructor takes these options too:

| Option | What it sets |
| --- | --- |
| `type`, `priority`, `transportMode` | The prompt's type (0), priority (0 to 3, 3 by default; the highest wins on one control and 4 and 5 do not beat 3) and transport mode (0 anywhere, 1 on foot and in cover, 2 mounted or in a vehicle) |
| `attributes`, `lateAttributes` | The attribute ids set to `true` before and after the mode; `{ 18 }` by default. None of the ids 0 to 35 gates a prompt by on foot, mounted, vehicle or cover state: use `transportMode` for that |
| `visible`, `enabled` | The state it starts in, both true. A hidden prompt is also disabled, see below |
| `urgent`, `tag`, `allowedAction` | The urgent pulse, a tag and an input that still works while it is held |
| `controls` | More controls of the same prompt |
| `group`, `tab` | A group from `Prompts.Group` and the tab in it |
| `point`, `entity`, `volume`, `radius` | Where the prompt shows, see below; the radius is 1.6 by default |

## What a prompt tells you

| Call | What it does |
| --- | --- |
| `OnDone`, `OnFail`, `OnProgress`, `OnGone` | Handlers, chained. `OnProgress` gets the progress each frame it changes; `OnGone` fires once when the game deletes the prompt or its entity is gone |
| `IsDone()`, `Poll()` | Whether it completed since the last read; `Poll` gives `"done"`, `"failed"` or nil |
| `GetProgress()`, `IsHeld()`, `IsPressed()` | The ring's progress and what the key is doing |
| `SetText`, `SetVisible`, `SetEnabled`, `SetUrgent`, `SetTag` | Live settings. A disabled prompt shows grayed and never completes; the urgent pulse is not visible on keyboard and mouse |
| `Restart()` | Sets a completed hold or mash up again, see below |
| `Delete()`, `IsValid()`, `GetHandle()` | Removing it, whether the game still has it, and the raw handle for the natives |

One loop for the whole library polls the prompts that have handlers, so a prompt costs nothing
until you add one. A handler that errors is logged and the loop goes on.

### Starting a hold again

A mash or auto fill hold stays completed until it is set up again. `Prompts.SetRestartMode` picks
how: `Prompts.RESTART.NATIVE` (the default) calls the game's restart: same handle, no flicker
(checked in game); `Prompts.RESTART.RECREATE` deletes the prompt and makes it again, so
`GetHandle()` changes. The game's restart does not reset an auto fill hold, which reads completed
again on every later frame, so an auto fill hold is always made again, whatever the mode. Only
prompts that stay completed are restarted when they complete: mashes, auto fill holds and timed
presses. A plain hold clears when the key is released, and restarting it while the key is down
makes it fire again about every second, so call `Restart()` on it yourself only when you want
that. `Prompts.GetRestartMode()` gives the mode; an unknown mode to `SetRestartMode` is ignored
with a debug warning.

### Hiding a prompt

`SetVisible(false)` hides the ring, but the game still completes a hidden prompt when its key is
held. The library therefore also disables a hidden prompt, and enables it again when it is shown,
unless you called `SetEnabled(false)`. With the raw `UiPrompt.SetVisible`, disable it yourself.

## Where a prompt shows

By default a prompt shows wherever the player is. Give it a place:

```lua
Prompts.Press("INPUT_CONTEXT_A", "Sit", { entity = chair })              -- on an entity
Prompts.Press("INPUT_CONTEXT_A", "Enter", { point = coords, radius = 2.0 }) -- at a point
Prompts.Press("INPUT_CONTEXT_A", "Use", { volume = volume })              -- in a volume
```

It shows within reach and hides outside. The game leaves a prompt on an entity alive when the entity
is deleted, so the library watches the entity, deletes the prompt and fires `OnGone`.

Make the volume with `CreateVolumeSphere` or `CreateVolumeBox`. `CreateVolumeCylinder` returns -1 in
RedM (observed), and a prompt given -1 shows everywhere, so a prompt with `volume = -1` raises an error.
With both a `point` and an `entity`, the point wins, with a debug warning.

## Groups and tabs

A group draws a title over the prompts that join it. The game wants the group set again every
frame, which the library does while the group is shown.

```lua
local group = Prompts.Group("MY_GROUP", { title = "Camp", tabs = 3 })
Prompts.Press("INPUT_CONTEXT_A", "Cook", { group = group, tab = 0 })
Prompts.Press("INPUT_CONTEXT_A", "Craft", { group = group, tab = 1 })
group:Show(true)
```

| Call | What it does |
| --- | --- |
| `Prompts.Group(name, { title, tabs, defaultTab, lockTabs })` | A fixed group |
| `Prompts.EntityGroup(entity, title, options)` | The group the game draws over an entity. A ped that is locked on shows the game's own menu (such as "Stranger") with these prompts inside it, under the game's title; a frozen ped is never targeted |
| `Prompts.Ambient(entity, radius, name, title, options)` | A group drawn while the player is near an entity |
| `group:Add`, `Remove`, `SetTitle`, `Show`, `GetTab`, `Delete` | Members, title, drawing and the tab the player picked |

A `lockTabs` above 3 (the group function's fifth argument) locks the tabs, so `Q` stops changing them (checked in
game). The game forgets an ambient group after a frame, and `DoesAmbientGroupExist` returned false
while one was on screen, so do not read it. `group:GetTab()` is 0 for a group the game doesn't draw and -1 on the first frame it is drawn.
A group with no title draws an empty divider, so prompts join a group only while it has a title;
give it one with `SetTitle` and they join.

## Over a shop

A shop menu hides most prompts. In game only a type 0 prompt on a frontend or menu control
(`INPUT_FRONTEND_RS`, `INPUT_FRONTEND_Y`, `INPUT_GAME_MENU_OPTION`) draws over it; the attributes make
no difference there, and the world controls (`INPUT_CONTEXT_*`, `INPUT_SHOP_*`) stay hidden.
`Prompts.AllowOverShop(true)` makes the prompts you create next carry the attributes the shop
footers use (14, 17 and 18); turn it off again after. It does not make a world control show over a
shop: only the control and type 0 matter. What each attribute does is (unverified).

A type 0 prompt on `INPUT_GAME_MENU_ACCEPT` (Enter) fires together with the shop's own Buy, as both
read the key; `INPUT_FRONTEND_ACCEPT` is hidden in a shop.

## Cleaning up

The game keeps every prompt after a resource restart (all of them stayed valid and drawn), so
prompts, groups and handles from `Prompts.Create` and `Prompts.Track` are deleted when your resource stops.
`Prompts.List()` lists what is alive (rows of `handle`, `kind`, `control`, `visible`, `enabled`,
`group`), and `Prompts.DeleteAll()` removes it all. `Prompts.Track(handle)` makes the library
delete a handle you registered with the natives. `Prompts.SetText(handle, text)`,
`Prompts.Delete(handle or prompt)`, `Prompts.HasHoldCompleted(handle)` and
`Prompts.PlaySound(name, soundSet?)` (`HUD_SHOP_SOUNDSET` by default) work on handles.

## Natives

`NativeLib.Natives.UiPrompt` has one function per prompt native (88, and the two lockon natives);
see the [reference](/lib/reference/api/natives#nativelib-natives-uiprompt) and
[UI Natives](/lib/building/natives). Use it for the modes the helper does not cover: rotate and
target prompts, and the reads the game has per mode.
