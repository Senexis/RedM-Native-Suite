# Events

`native-hud` raises local client events, which any resource can hear with `AddEventHandler`.

| Event | Arguments | When |
| --- | --- | --- |
| `native-hud:shown` | `resource`, `layout` | A HUD showed, or switched layout (`layout` is nil after `hud:SetLayout(false)`). |
| `native-hud:hidden` | `resource` | A HUD was hidden with `Hide`, or its resource stopped. Not raised when another HUD replaces it. |
| `native-hud:replaced` | `resource`, `byResource` | A resource's HUD was replaced by another resource's. A resource replacing its own HUD raises only `native-hud:shown`. |
| `native-hud:timerEnded` | `resource`, `hudId` | A countdown reached zero, once per timer. |
| `native-hud:stackShown` | `resource` | A [score stack](/hud/parts/stack) showed. |
| `native-hud:stackHidden` | `resource` | A score stack was hidden with `Hide`, or its resource stopped. Not raised when another stack replaces it. |
| `native-hud:stackReplaced` | `resource`, `byResource` | A resource's score stack was replaced by another resource's. Replacing your own raises only `native-hud:stackShown`. |

`resource` is the resource whose HUD or score stack it is. `layout` is the layout's name, or nil for a HUD
without one. `hudId` is the HUD object's `id`.

```lua
AddEventHandler("native-hud:replaced", function(resource, byResource)
    if resource ~= GetCurrentResourceName() then return end
    print(("%s took over the HUD"):format(byResource))
end)
```

A HUD's own `onTimerEnd` is the simpler way to hear its own countdown end.
