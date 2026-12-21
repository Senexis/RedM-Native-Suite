# native-lib

Status: **built** and tested in game through every suite resource
([in-game-results.md](../notes/in-game-results.md)). Still to test: hiding the wallet, in
[testing/wallet.md](../testing/wallet.md).

The shared library of every suite resource. How the suite shares code:
[shared-library.md](../notes/shared-library.md). This page
is the contract the suite's resources build against; names here are fixed unless this page
changes first.

## Loading it

A resource loads the library into its own Lua state with one line per side:

```lua
dependency "native-lib"

client_script "@native-lib/client/init.lua"
server_script "@native-lib/server/init.lua" -- only when the resource has a server side
```

`init.lua` reads the library's module files with `LoadResourceFile` and runs them in the order
`shared/files.lua` lists, so a consumer never lists module files and the library decides their
order. A resource that loads it twice keeps its first copy. Everything lands in one
global, `NativeLib`; no other global is defined. A resource keeps short names with locals:

```lua
local Util <const> = NativeLib.Util
local DataView <const> = NativeLib.DataView
```

The library is also a running resource: its own client and server scripts are the service for
what must be one per player (see [Service](#service)).

## Naming per resource

The library takes its names from the resource's fixed name, which the resource's `namespace.lua`
gives with `NativeLib.Configure({ name = NativeEmotes.NAME })` (else the folder name the server
runs it under), so nothing it prints, reads or stores says "native-lib" unless it really is the
library's, and renaming the folder changes none of it. `NativeLib.NAME` is that name;
`NativeLib.RESOURCE` stays the folder name, for exports, resource events, files and the server
call events:

| | Derived from the name `native-emotes` | Override |
| --- | --- | --- |
| Log prefix | `[NativeEmotes]` | `NativeLib.Configure({ logName = "..." })` |
| Convars | `native_emotes_debug`, `native_emotes_trace`, `native_emotes_combat_check`, `native_emotes_damage_check` | `NativeLib.Configure({ convarPrefix = "..." })` |
| Text keys `Bind` makes | `NATIVE_EMOTES_00001` | `NativeLib.Configure({ labelPrefix = "..." })` |
| Server call events | `native-emotes:lib:request`, `native-emotes:lib:answer` (from the folder name) | none |

`native-shop` keeps every name it has today (`[NativeShop]`, `native_shop_*`, `native-shop:*`),
which the derivation gives anyway, and configures `labelPrefix = "NSHOP"` in its `namespace.lua`.

## Config

The library's settings have their defaults in `native-lib/shared/defaults.lua`
(`NativeLib.Defaults.SETTINGS`) and one method each to change them for the resource that loaded
the library. A resource's `config.lua` calls the ones it changes, and a server owner edits
or adds those calls:

| Methods | Side | Read by | Default |
| --- | --- | --- | --- |
| `SetSlowWarningMs`, `GetSlowWarningMs` | both | `Util.WarnIfSlow` (debug mode) | `5` |
| `SetWatchIntervalMs`, `GetWatchIntervalMs` | client | `NativeLib.Watches` | `50` |
| `SetLaunchWaitMs`, `GetLaunchWaitMs` | client | `NativeLib.App.Launch` | `3000` |
| `SetUnit(kind, metric)`, `GetUnit(kind)` | client | `NativeLib.Format` (`measurements`, `weight`, `temperature`, `clock`; `nil` follows the game) | all `nil` |
| `SetInterrupts(preset, checks)`, `SetInterrupt(check, mode)`, `SetInterruptApps(apps)`, `GetInterrupts()` | client | `NativeLib.Interrupts`: every check below, plus `apps` | `"none"` |

Each method checks its value and warns once, changing nothing, about a setting, check, preset or
value that doesn't exist.

`SetInterrupts` takes a preset's name (`"none"`, every check off, or `"menu"`, the checks the
game's own menus make; `NativeLib.Defaults.PRESETS`), `false` for `"none"`, and a table of checks
over it; `SetInterrupt` changes one check over what is set. The server reads texts in its `<resource>_language` convar's
language, else English.

## Modules

Shared modules load on both sides; client modules only on the client.

| Module | Side | What it is | From the shop |
| --- | --- | --- | --- |
| `NativeLib.Util` | shared | hashes (`GetHash`, `ToHash`, `ToUnsigned`, `ToSigned`, `ToHex`), values (`IsTrue`, `Copy`, `Assign`, `IsEqual`, `Clamp`, `Ease`, `Wrap`, `Contains`, `FindIndex`, `GetProgress`, `Capitalize`), logging (`Log`, `Warn`, `Error`, `Trace`, `DebugWarn`, `WarnIfSlow`), failing calls that print instead of raise (`CallSafely`, `CallOwned`), debug (`SetDebug`, `IsDebug`, `IsConvarOn`), threads (`CreateLoop`, `WaitFor`), time (`GetClockMs`) | `client/util.lua` minus its text and shop functions |
| `NativeLib.Defaults` | shared | The library settings' defaults (`SETTINGS`) and the interrupt presets (`PRESETS`); the settings' methods are on `NativeLib` | new |
| `NativeLib.Enum` | shared | `Enum.New`, both-way names, attributes, flag names | `client/enum.lua` |
| `NativeLib.DataView` | shared | gottfriedleibniz's DataView: `ArrayBuffer`, `Wrap`, `Buffer`, `Get<Type>`/`Set<Type>` by 0-based byte offset; the only way to build a buffer for a native | new |
| `NativeLib.Translations` | shared | each resource's `locales/<code>.lua`, dotted keys, plural forms, English fallback | `shared/translations.lua` |
| `NativeLib.Text` | shared | game text by key or, for texts the game names by hash only, by hash (`GetGameText`, `GetGameTextKey`, `CreateVarString`), `~1~` fills, a resource's own texts (`Translate`, `GetText`), the game's text blocks on the client (`RequestBlocks`, `AreBlocksLoaded`, `LoadBlocks`) | the text half of `client/util.lua` |
| `NativeLib.Records` | shared | plain records a resource keeps for what it shows (a role, a pass, a card): `Create(defaults, definition)` makes one from its defaults and a definition's keys, `Check(values, rules, skip)` and `Set(target, rules, key, value)` test keys against their `{ check, want, clearable }` rules, `Put(list, record, replaced?)` and `Remove(list, record)` keep a list of them, `IsTextList(value)` | new, from the setter code of abilities, roles and rewards |
| `NativeLib.Keys` | shared | definition key checks: `IsKind(kind, value, kinds?)`, `IsAnyKind`, `Check(definition, keys, { owner, what, details, kinds, copy })` (unknown keys left out with a debug warning, wrong kinds with a warning, false kept). Kinds: Lua types, `number` (no NaN), `text`, `image`, plus a resource's own | native-satchel's and native-map's `checkKeys`, native-hud's part checks |
| `NativeLib.Enums` | shared | the game's enums every UI needs: `Languages` (with `Code`, `StampSuffix`, `NativeName`), `UiEventTypes` (`ITEM_FOCUSED`, `ITEM_SELECTED`, `NEW_PAGE`, ...), `AppLaunchResults`, `TextureTypes`, `LabelTypes`, `Colors` (each `COLOR_*` the UI files name, as its hash) | `client/enums/` (shared ones) |
| `NativeLib.Natives` | client | the game's UI natives, one function per native, and the only code that calls them: `UiApps`, `UiEvents`, `UiStateMachine`, `UiFeed`, `UiStickyFeed`, `UiLog` and `Databinding` (`client/natives/`). Names or hashes for hash parameters, real booleans back, floats passed as floats, DataView structs; a by-name native is wrapped instead of its `_BY_HASH` twin. Each docblock names the native and what the game's scripts show about it ([notes/ui-natives](../notes/ui-natives/README.md)) | new |
| `NativeLib.Flow` | client | flow blocks: `Request(name)`, `IsLoaded(block)`, `Enter(block, entry, machine)` (returns entered, created; creates the machine unless it exists), `Release(holder, machine)`, `ReleaseBlock(block)`. State machines: `CreateStateMachine(machine, block)`, `DestroyStateMachine`, `StateMachineExists`, `CanRequestTransition`, `RequestTransition(machine, transition)` and `RequestExit(machine)` (both refuse while it can't take one), `IsExiting(machine)` (false when the machine doesn't exist or its exit is done; true while it still exits, (unverified) for a machine never asked to exit) and `WaitForExit(machine, timeoutMs)` (true once the exit finished in time). Names or hashes everywhere | `Util.RequestFlow` and friends |
| `NativeLib.App` | client | UI apps: `CanLaunch(app, entry?)`, `Launch(app, entry?, keepWaiting?)` (returns launched, result; waits for `CanLaunch` up to `NativeLib.GetLaunchWaitMs()`, retries a blocked launch), `IsRunning`, `IsActive`, `IsAnyRunning` and `IsAnyActive` (which apps count is (unverified)), `GetCurrentActivity(app)` (the unsigned hash of the app's page; (unverified) beyond the abilities app), `RequestTransition`, `Close(app, immediate?)`, `AddChannel(app, channel)` and `ClearEvents(app)` (Launch clears the channels named for the app first). No screen arbitration: the game's answer is the answer | `Nav.Launch` |
| `NativeLib.AppSession` | client | one app's open-to-close loop: `Create({ name, app, channel, onEvent, onFrame, onWorldFrame, onClosing, onFinish, backReason, adopt, onIdleEvent })` gives a session with `Begin(enabled)`, `Close(reason?)` (the first reason stays), `CloseNow(reason?)`, `Refuse(why)` (closes a game launch it won't take over), `IsOpen()`, `GetCloseReason()`. Every frame while open: drains the channel, closes on a close reason, finishes with `backReason` when the app stopped, runs `onFrame`, closes on `Interrupts.IsDisabled()` ("disabled") or `Interrupts.Check` ("interrupt"). A session mirrors the game: it stays open while the app runs or is active, including under another app that took the screen (`onWorldFrame` keeps running there, `onFrame` and events wait), and resumes when the game runs it again; a real close drops IsRunning and IsActive on the same frame, so it ends then. With `adopt`, a watch takes over the game's own launches | the open loop of native-abilities, -crafting, -fasttravel, -leaderboard, -rewards, -roles, -satchel, -stats and -locker |
| `NativeLib.UiEvents` | client | a UI event channel: `Peek` (one event: `event`, `intParam`, `hash`, `rawHash`, `datastore`, all unsigned but `rawHash`), `Pop`, `Drain(channel, handler)` (every pending event this frame, in order), `Clear(channel)` (drops every pending event), `IsPending` | `menu/events.lua` reader |
| `NativeLib.GameEvents` | client | the game's event queue: `ForEach(group, eventHash, fieldCount, handler(view, index))` with each event's data as a DataView of 8-byte fields, `GetData` | the damage reader in `interrupts.lua` |
| `NativeLib.Bind` | client | the databinding tree by dotted path: containers, lists, fields written only when changed, texture dictionaries, images (`ReadImage`, `RequestImages`); a top-level path marked with `MarkList` is a root list | `client/bind.lua` |
| `NativeLib.Format` | client | numbers, money, distance, speed, weight, temperature, time, percent, duration, ago and `Timer(seconds, decimals?)` ("4:05", "1:04:05", "4:05.25"), in the player's language and units; `Create(kind, value, decimals?, minutes?)` makes a format value read when it shows | `client/format.lua` |
| `NativeLib.Interrupts` | client | one set of checks on the player for every suite UI (see [Interrupts](#interrupts)): `GetEnabled(override, base)`, `GetReason(ped, enabled, closing?)` for opening, `Watch(enabled)` then `Check(watch)` every frame while open, `GetReasonText(reason)`. What an open and a close do with them: `CheckOpen(override, base?)` (returns the reason, then the checks), `Admit(override, durationMs?)` (refuses with `"disabled"` or a reason and tells the player, else returns the checks, for an open that can still fail before it calls `Watch`), `Start(override, durationMs?)` (`Admit`, then returns the watch), `Poll(holder, durationMs?)` every frame (keeps an interrupt as the holder's `closeReason`), and the notices `ShowReason(reason, durationMs?)` and `Notify(text, durationMs?)`. Turning every suite UI off: `Disable(text, owner?)`, `Enable(owner?)`, `IsDisabled()` (returns disabled, text), and the `OnDisable(text)` hook each resource sets to close what it has open | `client/interrupts.lua` and the emote wheel's checks, as one set |
| `NativeLib.Prompts` | client | `Create(control, text, options)` (a prompt with the game's look, hold modes, groups), `SetText`, `Delete`, `HasHoldCompleted`, `PlaySound(name, soundSet?)` | `Util.CreatePrompt`, `Util.PlaySound` |
| `NativeLib.Feed` | client | the game's feed: `PostToast(options)` (`_UI_FEED_POST_SAMPLE_TOAST`: title, text, icon, sound, and the UI app, entry, channel, hash and int its prompt launches and sends), `PostHelp(text, durationMs?)` (a short notice at the top left), `PostTicker(text, durationMs?)` (`_UI_FEED_POST_FEED_TICKER`, a line at the bottom left; 7-slot data and 3-slot display structs, as the game posts them), `Remove(id)`; toasts show at the top left (the HUD's top left corner holds the toast feed); `GetCurrentMessage` and `ClearChannel` take a channel by its `NativeLib.Enums.FeedChannels` name (`TOAST` is 6, as the game reads its toasts; a name also matches with or without a trailing S, and one no channel has warns and gives 0) or number; an alert's held buttons answer after the game's hold time (between 1.5 s and 1.7 s) | the shop's `menu/toast.lua` struct, fixed (the channel was a slot early), the rewards toasts, and the playstyle and weapon locker tickers |
| `NativeLib.Screens` | client | helpers of a resource that puts a piece of the game's UI on screen from a worker thread: `SetHudContext(holder, name, enabled)` (turns a HUD context on or off once), `StartWork(holder, work, message, describe?)` (starts the worker unless it runs, printing a failure and letting it start again), `TraceKeySet(message, key, value, resource)`, `SetKey(keys, message, key, value, resource, write)` (sets an owned key, writes it while the piece shows and traces it) and `ForgetKeys(keys, resource, write)` (gives a resource's keys back, writing each while the piece shows) | new, from the sibling resources' copies |
| `NativeLib.Watches` | client | one shared loop for checks made while nothing is open | `client/watches.lua` |
| `NativeLib.Settings` | client | the player's own settings for this resource, kept by native-lib: `Get(name, default)`, `Set(name, value)`, `OnChange(name, value)` hook | new |
| `NativeLib.Keyboard` | client | the game's onscreen keyboard | `client/keyboard.lua`, later |
| `NativeLib.Server` | client + server | named server callbacks with rate limits, ace checks, queues and statuses (see [Server calls](#server-calls)) | `server/api.lua` callbacks |
| `NativeLib.Consumers` | client | a suite resource's side of its API: `GetCaller()`, `CheckOwner(record, call, message, details?)` (a call for something the caller no longer owns warns once in its debug mode), one dispatcher per consumer (`Register`, `Has`, `Forget`, `Call`, which marks calls `timed` in debug mode), and events heard "after" or asked "before" for a consumer's own things or all resources' (`SetListening`, `GetListening`, `ForgetListening`, `Emit(owner, name, event, toOwner?)`, `Check(owner, name, event, details?)`, which times each "before" handler) | the shop's and the emote wheel's `bridge.lua`, and the HUD's caller check |
| `NativeLib.ApiHelpers` | shared | the helpers every suite resource's `api.lua` shares, which runs in the resource that loads it: `Create({ core, logName, namespace })` gives `GetCore`, `IsRunning`, `PrintWarning`, `PrintError`, `RunInThread(handler, event, what?)`, `Register(handler?, restore?)` (registers with the suite resource unless it is stopped or has the resource registered, then runs `restore`), `SetThroughCore(call, details, ...)`, `SetIfRunning(call, details, ...)` (the same, but a stopped suite resource takes the value), `SetEach(handle, patch)` and `CreateListeners(options)` (the registry of the API's "before" and "after" event handlers, with `Dispatch(message, makeEvent)` answering the suite resource's "event" and "before" messages); `CreateDynamicIndex(methods)` and `CreateNamespaceIndex(namespace)` make the `Set<Key>` and `Get<Key>` methods of a handle and of the API's table, `LowerFirstLetter(text)` | the `api.lua` files' copies |
| `NativeLib.Inventory` | client | the player's game inventory, by GUID as the game's scripts reach it: `GetId()`, `NewGuid()`, `IsValid(guid)`, `GetGuid(parent, item, slot)`, `GetCharacter()`, `Add(parent, item, slot, options?)` (`_INVENTORY_ADD_ITEM_WITH_GUID`), `Equip(guid, equipped)` | the emote wheel's inventory helpers (`NativeEmotes.AddToInventory`) |
| `NativeLib.ItemDatabase` | client | the game's item database read once per item and kept: `Lookup(item)` (a name or hash; gives back the item's labels, alternative name and description, category, tags, picture, effects, price and warmth, or false), `HasTag(info, tag)`, `dicts` (the picture dictionaries the reads use) | the shop's `itemDatabase` key and the satchel's item fill |
| `NativeLib.LargeImage` | client | the large picture behind a progression page, faded as the game fades it: `New(container, fields?)`, then `image:Show(picture)`, `image:Update()` every frame, `image:Reset()` | native-rewards' and native-roles' large pictures |

`NativeLib.Ranks`, `NativeLib.Prices`, `NativeLib.Hooks` and `NativeLib.Players` (an XP ladder,
prices, server hooks and a KVP player store) were removed with the UI-only redesign: they only
served the old abilities, roles and rewards stores, which are now the examples'
(docs/notes/ui-only.md). `NativeLib.Peds` (the people around the player, for the emote wheel's NPC
reactions) moved into example-emotes with the emotes redesign, as the reactions did.

`NativeLib.Server` on the client also has `GetRefusalText(reason, values)`: a refused call's text
from the resource's `reasons.*` texts, a status, or the hook's own text.

Modules marked "later" follow once the first ones are in.

Hashes the library gives back (UI event kinds and hashes, enum values) are unsigned, while
CfxLua's `` `name` `` hashes are signed: compare with `NativeLib.Enums.UiEventTypes.ITEM_FOCUSED`
or `Util.ToUnsigned(`name`)`, never with a bare backtick hash.

## Interrupts

Every suite resource uses the same checks; no resource keeps rules of its own. They are the
game's handheld catalog's and its emote wheel's, as one set, in the order they are reported:

| Reason | Holds while | The shop's config |
| --- | --- | --- |
| `damage` | the player is hurt (the game's damage event) | on (it can only close) |
| `pause` | the pause menu is open | off |
| `app` | one of the UI apps in `apps` runs | on, with no apps listed |
| `dead` | dead or incapacitated | on |
| `combat` | someone within 30 m is in combat with the player (`<resource>_combat_check` convar) | on |
| `aiming` | aiming or firing a weapon (`IS_PED_SHOOTING`, `IS_PLAYER_FREE_AIMING`, or locked on while armed); while a UI is open a shot is read every frame (`IS_PED_SHOOTING`, or the ammo of the weapon in hand dropping), the rest every 100 ms | off |
| `melee` | fighting hand to hand, grappling or grappled | off |
| `restrained` | hogtied, hogtying someone, or lassoed | on |
| `turret` | on a mounted gun | on |
| `mounted` | on a mount, or in or getting into a vehicle or train | off |
| `vehicle` | hanging on to or getting into a vehicle | off |
| `inspecting` | inspecting something else | `"open"` |
| `carrying` | carrying something | on |
| `looting` | looting a ransack point, a body or a container, or being looted | `"open"` |
| `scenario` | in a scenario other than sitting or kneeling | `"open"` |
| `crouching` | crouching | off |
| `cover` | in cover | off |
| `water` | swimming, or in water a meter deep or more | on |
| `moving` | falling, climbing, sliding or ragdolled | on |
| `horse` | caring for a horse | on |
| `spectating` | spectating another player | `"open"` |
| `flag` | the game's scripts flag the player busy (ped config flag 464) | off |
| `cinematic` | the cinematic camera shows | off |
| `fade` | the screen fades to black | `"close"` |

Each reason is `true` (keeps a UI from opening and closes it when it starts), `"open"` (only keeps
it from opening), `"close"` (only closes it) or `false`. `Interrupts.GetEnabled(override, base)`
starts from the resource's `NativeLib.GetInterrupts()`, then `base` (such as a menu's own over its shop's),
then the open's override; `apps` lists UI app names for `app`. The emote wheel's config, for
example, turns on `pause`, `melee`, `vehicle`, `crouching`, `cover`, `flag` and `cinematic`, makes
`looting` close too, and lists `shop_menu` and `abilities` in `apps`. A new check is added here, for every
resource, never in one resource.

## Bind

The shop's `Bind`, unchanged in shape: everything is addressed by dotted path from the
databinding root, and each field remembers what was last written so writing the same value again
costs nothing.

| Call | Does |
| --- | --- |
| `Bind.GetContainer(path)` | the container's handle, adding it and its parents when needed |
| `Bind.MarkList(path)` | marks a path as a UI item list, so it is added as one |
| `Bind.ClearList(path)` | clears a list (adding it first) and returns its handle |
| `Bind.Insert(listPath, entryPath, template, index?)` | puts an entry container into a list under a row template (alias); a number goes through the hash alias insert (unverified) |
| `Bind.Unlist(listPath, entryPath)` | unlists an entry container from a list and keeps it (unverified) |
| `Bind.Remove(path)` | removes a container and everything under it |
| `Bind.Set(path, kind, value)` | writes a field when it changed; kind is `"label"`, `"hash"`, `"raw"`, `"bool"`, `"int"` or `"float"` |
| `Bind.ForceSet(path, kind, value)` | writes even when unchanged, for fields the UI also writes |
| `Bind.WriteInt(path, value)`, `Bind.WriteBool(path, value)` | Write-only writes, never Add |
| `Bind.WriteFloat(path, value)`, `Bind.WriteHash(path, value)`, `Bind.WriteRaw(path, value)` | Write-only writes of the other kinds (unverified) |
| `Bind.ReadInt(path)`, `Bind.ReadBool(path)`, `Bind.ReadHash(path)`, `Bind.ReadRaw(path)` | reads a field back |
| `Bind.SetArray(path, kind, values)` | fills a primitive array field, adding it once and filling it only when the values changed; kind is `"label"` (texts, as label hashes), `"hash"`, `"int"` (unverified) or `"raw"` (unverified) |
| `Bind.GetArrayCount(path)` | how many items an array or a list holds (unverified) |
| `Bind.CreateWriter(base, atOnce?, fresh?)` | a writer for many fields of one container |
| `Bind.GetLabel(text)` | the label key for a text (game key, or one AddTextEntry key per text) |
| `Bind.IsDictReady(dict)`, `Bind.WaitForDicts(dicts, timeoutMs)`, `Bind.DoesDictExist(dict)` | texture dictionaries |
| `Bind.ForgetAll()` | forgets every cached handle and value |

## Server calls

```lua
-- server
NativeLib.Server.RegisterCallback("buyCard", function(player, cardId)
    return true, newState -- ok, then any values; false, reason to refuse
end, { rateLimit = { count = 5, perMs = 10000 }, ace = "abilities.buy" })

-- client (in a thread)
local ok, result = NativeLib.Server.Request("buyCard", cardId)
```

Each resource's callbacks travel on its own events (`<resource>:lib:request`,
`<resource>:lib:answer`), with request ids, so resources never see each other's calls; a
`"resource:name"` callback calls another resource's. A refused call answers `false` and a text in
the player's language, which `NativeLib.Server.GetStatusText(status, waitMs?)` gives for a status
(`"denied"`, `"limited"`, `"missing"`, `"error"`, `"timeout"`); `RequestWithWait` also returns how
long a limited call must wait. Options: `ace`, `check(player, ...)`, `reason`,
`rateLimit = { count, perMs }`, `queue = true` (one call of each player at a time, the later ones
waiting their turn) and `audit` (true or a function; audited calls fire `native-lib:audit`). This
is the shop's server API, made generic.

## Service

The `native-lib` resource itself keeps, for each player:

- **Language** and **units**: the player's pick, kept in the library's storage. `NativeLib.Text`
  and `NativeLib.Format` read them through exports, cached, and hear `native-lib:languageChanged`
  and `native-lib:unitsChanged`.
- **Player settings**: each resource's own (`NativeLib.Settings.Get` and `Set`), kept in the
  library's storage and heard as `native-lib:settingChanged`. A resource still builds its own
  menu for them; with `native-shop` running, `NativeShop.AddSettings` lists it in the shop's
  settings menu.
- **UIs off**: `NativeLib.Interrupts.Disable(text)` from any resource turns every suite UI off
  until that resource calls `Enable` or stops, as `NativeShop.Disable` does for shops today. Each
  copy hears `native-lib:interruptsChanged` and calls its resource's `Interrupts.OnDisable`.

Per-frame work never calls an export.

## Versions

Every suite manifest carries the suite version. A resource can name the lowest library version it
needs with `NativeLib.Require("1.2.0")`, which prints one error when the installed library is
older.

## Tests

`tests/mocks/lib.lua` adds generic mocks to the mock of RedM for what the shop doesn't use: UI
apps by hash (`Mock.GetApp`), flow blocks (`Mock.flows`), state machines (`Mock.machines`), and
UI event channels other than the shop's (`Mock.PostUiEvent`). `Fixture.NewMock` in
`tests/support/fixture.lua` installs them, and a resource's tests load the library as the game
does:

```lua
local Mock = Fixture.NewMock()
Fixture.StartLibrary(Mock)
local env = Fixture.StartResource(Mock, "resources/native-emotes")
```

The tests in `tests/native-lib/` test the library itself.
