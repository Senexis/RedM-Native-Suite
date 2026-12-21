# Events

`NativeEmotes.AddEventHandler(name, handler, options?)` listens to the wheel's events. It returns
a function that stops listening. Every player action is an event, and the wheel changes nothing
for it: your handler plays the emote, sets the favorite or opens your menu.

```lua
local off = NativeEmotes.AddEventHandler("use", function(event)
    print(("Used %s from %s"):format(event.emote.id, event.category))
end)
```

| Event | When | Fields |
| --- | --- | --- |
| `open` | The wheel opened. | `held` |
| `close` | The wheel closed. | `reason`, `interrupt` |
| `focus` | A slot gained focus, or none did (`category` is nil). | `category`, `emote` |
| `cycle` | The player showed another emote in a slot. | `category`, `emote`, `kit`, `index`, `count` |
| `use` | The player used an emote. | `category`, `emote`, `kit` (its kit emote's hash), `by` (`"release"` or `"button"`), `open` (whether the wheel was open), `equipped` (the game plays it from the button itself) |
| `favorite` | The player pressed Favor. | `category`, `emote`, `favorite` (`true` to favor, `false` to unfavor) |
| `manage` | The player pressed Manage; the wheel closed. | none |
| `start` | `native-emotes` started again; this API gave it your emotes and keys again first. | none |

| Option | Default | What it does |
| --- | --- | --- |
| `phase` | `"after"` | `"before"` runs the handler ahead of the event, where it can cancel it. See [Before events](#before-events). |
| `allResources` | `false` | `true` hears every resource's emotes, not only your own. |

`emote` is the emote's handle for your own, and `{ resource = ..., id = ... }` for another
resource's. Handlers hear your own emotes; `{ allResources = true }` hears every resource's.
`open`, `close`, `manage` and a `focus` on an empty slot reach every handler.

## Before events

`open` and `use` also have a before phase, `{ phase = "before" }`: the handler runs first and
cancels by returning `false` or calling `event:Cancel()`. A canceled `open` keeps the wheel closed
(`NativeEmotes.Open()` returns `false, "canceled"`), and a canceled `use` runs no `onUse` and
sends no `use` (a slot button's equipped kit emote is played by the game itself, before the
event). The handler runs while the wheel waits for its answer, so it must not wait.

```lua
-- No taunts in town
NativeEmotes.AddEventHandler("use", function(event)
    if event.category == "taunts" and IsInTown() then return false end
end, { phase = "before", allResources = true })
```

## Close reasons

The `close` event's `reason` is one of the [close reasons](/emotes/wheel/using#opening-and-closing).
For `"interrupted"`, its `interrupt` names the [interrupt](/lib/guide/interrupts) that holds.
