# Building on the Library

The library is what the suite's own resources are built on, and you can build a resource of your
own on it the same way: one that drives another of the game's UIs, in the suite's style. This
section is for that. A resource that only uses a suite resource, such as one that adds shop menus,
needs none of it.

## Loading it

Load the library into your resource with one line per side:

```lua
-- fxmanifest.lua
dependency "native-lib"

client_script "@native-lib/client/init.lua"
server_script "@native-lib/server/init.lua" -- only when your resource has a server side
```

`init.lua` reads the library's files from `native-lib` and runs them in their own order, so you
never list them. Everything lands in one global, `NativeLib`; nothing else becomes a global. Keep
short names with locals:

```lua
local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
```

Each resource gets its own copy, run in its own scripts: nothing is shared between two resources
but what the running `native-lib` keeps for each player (languages, units, settings and whether
the suite's UIs are off).

## Configuring it

Give your resource one global, a namespace table, in a `namespace.lua` that loads first (right
after the library), and give the library its fixed name there. Its config and modules then hang
off that table, so nothing else becomes a global:

```lua
-- fxmanifest.lua
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/wheel.lua",
}
```

```lua
-- namespace.lua
MyWheel = {
    NAME = "my-wheel",
}

NativeLib.Configure({ name = MyWheel.NAME })
```

Call the method of each [library setting](/lib/guide/settings) your resource changes in your
`config.lua`. A server owner then changes a setting for your resource by editing or adding those
calls:

```lua
-- config.lua
local Config = {}
MyWheel.Config = Config

NativeLib.SetInterrupts("menu", { mounted = true, apps = { "shop_menu" } })
```

## Names

The library takes its names from the name `NativeLib.Configure({ name = ... })` gives (else the
resource's folder name), so renaming the folder changes none of them, and nothing it prints or
reads says "native-lib" unless it really is the library's. For a resource named `my-wheel`:

| | From the name | Change it with |
| --- | --- | --- |
| Log prefix | `[MyWheel]` | `NativeLib.Configure({ logName = "..." })` |
| Convars | `my_wheel_debug`, `my_wheel_trace`, `my_wheel_combat_check`, `my_wheel_damage_check`, `my_wheel_language` | `NativeLib.Configure({ convarPrefix = "..." })` |
| Text keys `NativeLib.Bind` makes | `MY_WHEEL_00001` | `NativeLib.Configure({ labelPrefix = "..." })` |

`NativeLib.NAME` is the name the library uses, and `NativeLib.RESOURCE` the folder name the
server runs the resource under, which exports, resource events, server call events
(`my-wheel:lib:request`, `my-wheel:lib:answer`) and files go by.
`NativeLib.GetConvarName("debug")` gives a convar's full name.

## Versions

`NativeLib.Require("1.2.0")` checks that the installed library is at least that version, and
prints one error when it is older. `NativeLib.VERSION` is the installed version.

## The modules

| Module | Side | What it is |
| --- | --- | --- |
| [`NativeLib.Util`](/lib/reference/api/native-lib#nativelib-util) | both | Hashes, values, calling natives, logging, calls that print their errors, debug mode, loops and waits. |
| [`NativeLib.Enum`](/lib/reference/api/native-lib#nativelib-enum) | both | Enums with names both ways, attributes and flag names. |
| [`NativeLib.DataView`](/lib/reference/api/native-lib#nativelib-dataview) | both | Buffers for natives that take pointers. |
| [`NativeLib.Records`](/lib/reference/api/native-lib#nativelib-records) | both | Plain records for what your resource shows: made from defaults and a definition, one key set after its rule accepts the value. |
| [`NativeLib.Text`](/lib/reference/api/texts#nativelib-text) | both | Game texts by key, `~1~` fills, your own texts. |
| [`NativeLib.Translations`](/lib/reference/api/texts#nativelib-translations) | both | Your `locales/` files, plural forms and the language in use. |
| [`NativeLib.Format`](/lib/reference/api/texts#nativelib-format) | client | Numbers, money, distances, weights, times and more in the player's language and units. |
| [`NativeLib.App`](/lib/reference/api/ui#nativelib-app) | client | Launching and closing the game's UI apps, with the game deciding who may launch. |
| [`NativeLib.Flow`](/lib/reference/api/ui#nativelib-flow) | client | Flow blocks and UI state machines. |
| [`NativeLib.Holds`](/lib/reference/api/ui#nativelib-holds) | client | Sharing a piece of the game's UI that several resources show (the `InfoBox` info card): take it before showing yours, and the others step back until you give it. |
| [`NativeLib.Bind`](/lib/reference/api/ui#nativelib-bind) | client | The databinding tree the UI files read, by dotted path, written only when a value changed. |
| [`NativeLib.UiEvents`](/lib/reference/api/ui#nativelib-uievents) | client | Reading a UI event channel. |
| [`NativeLib.Prompts`](/lib/reference/api/ui#nativelib-prompts) | client | World prompts with the game's look: press, holds, mashes, groups with tabs, entity and volume contexts, handlers and cleanup ([guide](/lib/building/prompts)). |
| [`NativeLib.Feed`](/lib/reference/api/ui#nativelib-feed) | client | The game's feed messages: toasts, notices, tickers, transactions, shards and sticky alerts ([guide](/lib/building/feed)). |
| [`NativeLib.GamerTag`](/lib/reference/api/ui#nativelib-gamertag) | client | The name, icons and health bar the game draws over a ped or entity, kept alive when the game drops them ([guide](/lib/building/gamer-tags)). |
| [`NativeLib.Screens`](/lib/reference/api/ui#nativelib-screens) | client | A piece of the game's UI shown from a worker thread: its HUD context, the worker and the trace of the keys set on it. |
| [`NativeLib.ItemDatabase`](/lib/reference/api/game#nativelib-itemdatabase) | client | The game's item database: names, pictures, effects, tags and prices. |
| [`NativeLib.Inventory`](/lib/reference/api/game#nativelib-inventory) | client | The player's game inventory, as the game's scripts reach it. |
| [`NativeLib.GameEvents`](/lib/reference/api/game#nativelib-gameevents) | client | The game's event queue. |
| [`NativeLib.Interrupts`](/lib/reference/api/resources#nativelib-interrupts) | client | The [interrupts](/lib/guide/interrupts), and turning every suite UI off. |
| [`NativeLib.Settings`](/lib/reference/api/resources#nativelib-settings) | client | The player's own settings for your resource. |
| [`NativeLib.Watches`](/lib/reference/api/resources#nativelib-watches) | client | One shared loop for checks made while nothing is open. |
| [`NativeLib.Server`](/lib/reference/api/resources#nativelib-server-client) | both | [Server calls](./server-calls). |
| [`NativeLib.Consumers`](/lib/reference/api/resources#nativelib-consumers) | client | [Your own API](./consumers) for other resources. |
| [`NativeLib.ApiHelpers`](/lib/reference/api/resources#nativelib-apihelpers) | both | What an API file shares: the exports, warning lines, event listeners and `Set<Key>`/`Get<Key>` indexes ([Your own API](./consumers)). |

## UI apps and sessions

`NativeLib.App.Launch` waits up to `NativeLib.GetLaunchWaitMs()` while an app that is still
closing blocks the launch, and tries again while a launch answers blocked. Right after a launch
an app can't take a transition yet: `App.CanTransition` is true once it runs, has the input and
isn't moving between states, as the game's scripts check before they ask.
`App.IsAnyRunning()` and `App.IsAnyActive()` ask about every app at once (which apps the game
counts is unverified), and `App.GetCurrentActivity(app)` gives the unsigned hash of the page an
app is on, such as the abilities app's (unverified for other apps).

A state machine that was asked to leave with `Flow.RequestExit` takes a moment to finish:
`Flow.IsExiting(machine)` is true until it has, and `Flow.WaitForExit(machine, timeoutMs)` waits
for that in a thread, returning whether it finished in time. A machine that doesn't exist counts
as done.

UI events stay queued on a channel until something pops them, so an app could act on an event
left from an earlier app (one closed from outside, or taken over). `App.Launch` clears every
channel named for the app first: an `AppSession` names its `channel`, and
`App.AddChannel(app, channel)` names any other channel the app posts to. A resource that
launches an app without `App.Launch` calls `App.ClearEvents(app)` before it; `UiEvents.Clear`
drops one channel's events.

A resource makes one session for each of its apps when it loads, with
`NativeLib.AppSession.Create(definition)`. The definition takes:

| Key | What it is |
| --- | --- |
| `name` | The name of the session's loop and debug warnings. |
| `app`, `channel` | The UI app, and the UI event channel it posts to. |
| `onEvent` | Called with each UI event on the channel, every frame while open. |
| `onFrame` | Called every frame after the close checks and before the interrupts; returns a close reason to close. |
| `onWorldFrame` | Called every frame while open, `held` = `true` while another app holds the app; returns a close reason to close. For world-side work that must not stop under another app, such as a camera or a timer. |
| `onClosing` | Called before the session closes the running app. |
| `onFinish` | Called after it closed, with the reason and, for `"interrupt"`, which interrupt it was. |
| `backReason` | The reason when the player closed it; `"back"` by default. |
| `adopt` | Called while no session is open and the game runs the app (from the pause menu or a toast); begin the session there, or refuse. |
| `onIdleEvent` | Called with each UI event while no session is open, when `adopt` is given; without it the channel isn't read then. |

The session mirrors the game's state of the app: it stays open while the app is running or
active. Another app taking the screen stops the app without closing it, so the session waits
without running `onFrame` or acting on events (`onWorldFrame` still runs), and drives the app again
when the game runs it. It ends with `backReason` on the frame the game really closes the app, when
it stops being active along with running. A `Close` asked during the wait closes the app when it returns. A UI that shouldn't
open over another app checks that in its own open guard. A UI that drives its app without a session does the same with
`App.IsHeld(app)` (stopped but still active) and `App.CloseHeld(app)`, which closes the app again
when the game runs it after the app over it closes.

While the app isn't running, the session drops its channel's events instead of acting on them,
and it keeps dropping them while it follows an app it closed.

`NativeLib.Holds.Watch(name, handler)` calls the handler whenever another resource takes or gives
a piece, with the resource that holds it now, or `nil` when none does.

## Databinding

`NativeLib.Bind` writes a field only when its value changed. `Bind.ForceSet` writes one anyway,
for fields the UI also writes itself, such as the focused row's index, which the cache can't
follow. A writer made with `atOnce` is used at once with no `Wait` between its writes, so it looks
its container up once; one made with `fresh` (a container that was just made) writes straight to
the game without remembering the values, so the next write to a field writes it again.

`Bind.CreateRowWriter` is for a row the UI made and keeps, such as a row of a list the app's flow
streams in: each field is added once and written in place from then on, as the game's scripts do.
Keep one entries table per container and drop them all when the containers go, since a handle can
be given to another container then.

`Bind.HasDictLoaded` asks the game to stream a texture dictionary in when it isn't loaded, also
again when the game let it go since. A dictionary that doesn't exist is never ready and never
asked for: `Bind.WaitForDicts` leaves it out instead of waiting, and an image from it stays blank.
The UI never draws an image written before its dictionary has loaded.

`Bind.SetArray(path, kind, values)` fills an array field such as a stepper's options. It adds the
array under its parent once and fills it only when the values changed. `kind` is `"label"` (texts,
turned into label hashes: the stepper shows these), `"hash"` (names or hashes), `"int"` (numbers,
rounded) or `"raw"` (strings); the last two are unverified, and the lobby's stepper showed nothing
from a string array. `Bind.GetArrayCount(path)`, `Bind.Unlist(listPath, entryPath)`, a number as
`Bind.Insert`'s template (the hash alias insert), `Bind.WriteFloat`, `Bind.WriteHash`,
`Bind.WriteRaw` and `Bind.ReadBool`, `Bind.ReadHash`, `Bind.ReadRaw` complete the set. Everything
here except the reads and `label` arrays is unverified in game.

## Prompts

The [Prompts guide](/lib/building/prompts) covers the constructors, groups and handlers. `NativeLib.Prompts.Create(control, text, options)` still works and applies its settings in the order the game's
shops do, as the game reads some of them only in that order: type, priority, transport mode,
mode, attributes, group, enabled. Its options:

| Option | What it is |
| --- | --- |
| `type`, `priority`, `transportMode` | The prompt's type, priority and transport mode. |
| `holdMode` | A hold mode, in milliseconds. |
| `standardizedHold` | A standardized hold mode, as a hash. |
| `press` | `true` for a press mode. Give one mode at most. |
| `attributes` | The attribute ids set to `true`, applied in order. |
| `group`, `groupPage` | A prompt group id, and its page. |
| `enabled`, `visible` | Whether the prompt is enabled and visible. |

## The item database

`NativeLib.ItemDatabase.Lookup(item)` reads the game's data for an item once and keeps it, and
starts loading its image's dictionary. It gives `false` for an item the game doesn't have. The
table is shared: copy it before changing it. Its fields:

| Field | What it is |
| --- | --- |
| `label`, `description` | The item's name and description, with the game shop's fallbacks. |
| `descriptionKeys` | The text keys the description tries, in order. |
| `altName`, `altDescription` | The alternative name and description. |
| `brand`, `category`, `header` | The brand, the category and the header. |
| `labels` | The other labels, as `{ key, type }` pairs. |
| `textures` | Every texture entry. |
| `image` | The inventory icon, `{ dict, texture }`. |
| `catalogDict`, `catalogDescription` | The catalog's picture dictionary and description. |
| `readLines`, `readLineKeys` | The Read overlay's lines, and their text keys. |
| `effects` | The effects, such as `health = level` or `{ level, duration }`. |
| `weaponStats` | The weapon stats, 0 to 100. |
| `tags` | The tags, as `{ tag, type }` pairs, unsigned. |
| `warmth` | The level of the first warmth tag. |
| `price` | `{ cash }` or `{ gold }`, as the game's shop works it out. |

`ItemDatabase.HasTag(info, tag)` says whether the looked-up item has a tag (a name or a hash) of
any type.

## Checking definitions

`NativeLib.Keys.Check(definition, keys, options)` copies the keys a definition may have and
leaves the rest out. A key it doesn't know is warned about in the owner's debug mode, a value of
the wrong kind always. Its options are `owner` (the resource whose debug mode shows the
warnings), `what` (what the definition is, such as `"An item"`), `details` (rows added to each
warning), `kinds` (the resource's own kinds) and `copy` (copies each value with `Util.Copy`;
`true` by default). A value of `false` is always kept, as the way to clear a key.

## Hashes

Hashes the library gives back (UI event kinds, enum values) are unsigned, while CfxLua's
`` `name` `` hashes are signed. Compare with the library's enums or `NativeLib.Util.GetHash`,
never with a bare backtick hash.
