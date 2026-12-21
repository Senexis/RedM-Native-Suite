# Events

```lua
local off = NativeQuickSelect.AddEventHandler("select", function(event)
    print(event.wheel, event.item, event.slot)
end)
```

The wheels' own events (`open`, `close`, `wheel`, `slot`, `putAway`) reach every resource that
listens. `highlight` and `select` for one of your [items](/quickselect/wheels/items) reach your
resource with the item as you named it; with `{ allResources = true }` your handlers also hear
other resources' items, as `{ resource = ..., id = ... }`. Any other item is the game's hash. The
function returned stops listening.

| Event | When | Fields |
| --- | --- | --- |
| `open` | The wheel opened. | none; the first `wheel` event follows |
| `close` | It closed. | `wheel` (the last one in), `item` (the last highlighted), `reason`: `"released"` (the player let the key go), `"script"`, `"putAway"`, `"blocked"`, `"interrupt"`, `"disabled"` or `"stopped"` |
| `wheel` | Another wheel came in. | `wheel`, `previous` |
| `slot` | A weapon slot came in. | `wheel`, `slot`, `index` |
| `highlight` | The item under the pointer changed. | `wheel`, `item` (nil for none), `previous` |
| `select` | The player picked something. | `wheel`, `item`, `slot` (in a weapon wheel), `index`, `released` (`true` when the player let the key go on it) |
| `putAway` | The fishing wheel's Put Away. | `wheel` |

Wheels are `"weapons"`, `"items"`, `"horse"` and `"fishing"`. Weapon slots are `"sidearms"`,
`"sidearmLeft"`, `"sidearmRight"`, `"dualWield"`, `"offhand"`, `"longarms"`, `"melee"`,
`"thrown"` and `"unarmed"`; a slot the game adds later comes as its hash.

In a weapon wheel, `select`'s `item` is the weapon under the pointer; in the item wheels it is
the item under the pointer. Letting the key go on a weapon or an item picks it, without an event
of the game's own, so that `select` comes with `released = true`, just before `close`. Nothing is used by itself: what an item does when it is picked is up to the resource that put it in
the wheel.

The game opens the wheel itself, so `open` is told after it opened. The wheel it names first isn't
always the one the player sees first.

`putAway` also has a `"before"` phase, which can keep the rod in hand: see
[The Fishing Wheel](/quickselect/wheels/fishing#put-away).

## Reading the state

`NativeQuickSelect.IsOpen()`, `GetWheel()` and `GetHighlighted()` (named as events name items)
read the open wheel at any time.
