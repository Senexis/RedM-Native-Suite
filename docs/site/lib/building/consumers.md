# Your Own API

A suite resource gives other resources an API file to load, such as
`@native-satchel/client/api.lua`, and every call in it goes to the running resource through its
exports. Functions don't cross resources as data, so each resource that uses the API (a
consumer) registers one dispatcher function, and the suite resource calls it to run that
consumer's handlers. `NativeLib.Consumers` is the suite resource's side of this.

## The suite resource's side

```lua
local Consumers <const> = NativeLib.Consumers

-- The Register(dispatcher) and IsRegistered() exports api.lua calls
Consumers.AddExports()

-- api.lua calls this as the consumer adds or removes event handlers
exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
end)

-- Forget a consumer when it stops
AddEventHandler("onResourceStop", function(resource)
    Consumers.Forget(resource)
end)
```

`Consumers.GetCaller()` names the resource that called the export, so whatever it adds is its
own. `Consumers.AddExport(name, handler, ...)` adds an export whose errors are printed, naming
the calling resource, instead of raised in the caller; the extra arguments are what the export
returns after an error.

## Keys Several Resources Set

When the thing your resource shows has one handle that any resource may set (a card, a bar, a
display), keep its keys in `NativeLib.OwnedKeys`. Each key has a check and a default, the last
resource to set a key wins, and a resource that stops gives its keys back:

```lua
local OwnedKeys <const> = NativeLib.OwnedKeys

local keys = OwnedKeys.New({
    visible = { check = OwnedKeys.CheckBoolean, default = false },
    title = { check = OwnedKeys.CheckText, default = "" },
}, "the card")

exports("Set", function(key, value)
    local ok, problem = keys:Set(key, value, Consumers.GetCaller())
    if ok then
        writeKey(key) -- write keys:Get(key) to the game
    end

    return ok, problem
end)

AddEventHandler("onResourceStop", function(resource)
    for _, key in ipairs(keys:Forget(resource)) do
        writeKey(key)
    end
end)
```

A key's `check` takes a value and returns whether it fits and what the key takes; other fields
of a key's definition are the resource's own. `keys:Set` refuses a key the set doesn't have or a
value its check refuses, with a sentence saying why. Setting a key to `nil` gives it back to its
default. A default may be a function, read each time the key is. `OwnedKeys.CheckBoolean` and
`OwnedKeys.CheckText` are the ready-made checks. `keys:IsKey(key)`, `keys:GetOwner(key)` (nil
while the key has its default) and `keys:Clear()` (every key back to its default) complete the set.

`Consumers.CheckOwner` checks that a call from another resource is about something that resource
owns, such as a board it showed or a menu it opened. A call for something it no longer owns
(hidden, replaced or closed) is warned about once per call in the caller's debug mode.

## Events

A consumer listens to an event in one of two phases, for its own things or for every
resource's:

| Phase | The suite resource calls | What the consumer can do |
| --- | --- | --- |
| `"after"` | `Consumers.Emit(owner, name, event)` once it happened | Hear it. |
| `"before"` | `Consumers.Check(owner, name, event)` before it happens | Cancel it: `Check` returns `false`. Each handler must answer at once; a slow one is warned about in debug mode. |

The owner (the resource whose item, emote or menu it is) hears it first, then each resource
listening to every resource's. A consumer's errors are printed, not raised, and a consumer that is
stopping or stopped is skipped quietly. In debug mode each call is timed, so a slow handler is
warned about. This is how `NativeEmotes.AddEventHandler("use", ...)` and
`{ phase = "before", allResources = true }` work in every suite resource.

## The consumer's side

The API file is a plain script loaded into the consumer. It defines one global (such as
`NativeSatchel`), registers its dispatcher with the suite resource, and registers again when the
suite resource restarts, giving it back everything the consumer had set. The suite resource's
start event can also reach a consumer that already registered (as when the player joins), so
before sending everything again the API asks `IsRegistered()` and stops if it is:

```lua
local function register()
    if GetResourceState(CORE) ~= "started" then return end
    if getCore():IsRegistered() then return end -- a late start event (as when the player joins)

    getCore():Register(dispatch)
    -- ...then send everything this resource set
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE then
        register()
    end
end)

register()
```

The API file loads the library into the consumer (unless the consumer loads it itself) for the
helpers every suite API needs: its resource's exports, whether it runs, the warning and error
lines, registering with the core, `Set<Key>`/`Get<Key>` methods, patches set key by key and the
registry of event listeners.

```lua
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        error(("[NativeSatchel] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({ core = CORE, logName = "NativeSatchel", namespace = NativeSatchel })
local getCore <const> = helpers.GetCore
```

`ApiHelpers.Create` gives `GetCore`, `IsRunning`, `PrintWarning`, `PrintError`, `RunInThread`
(its optional third argument names what runs, for the error), `Register` (registers with the core
unless it is stopped or has this resource registered, then runs what gives it the values we kept),
`SetThroughCore` (a setter export that warns when the core refuses the value), `SetIfRunning` (the
same, but a stopped core takes the value, for the API to keep and give again), `SetEach` and
`CreateListeners` (the registry of the API's "before" and "after" event handlers, whose `Dispatch`
answers the core's "event" and "before" messages); `ApiHelpers.CreateDynamicIndex(methods)` makes the
`__index` of a handle that adds `Set<Key>` and `Get<Key>`, and `ApiHelpers.CreateNamespaceIndex(namespace)`
the same for the API's own table. The suite's own API files are the model: see
`resources/native-satchel/client/api.lua` or `resources/native-emotes/client/api.lua` in the
[repository](https://github.com/Senexis/RedM-Native-Suite).

See [Interrupts, Settings & Consumers](/lib/reference/api/resources#nativelib-consumers) for every
call.
