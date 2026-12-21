# Who Owns the HUD

There is one HUD at a time, because the game has one central info block. Whichever resource
showed the HUD on screen owns it.

- The last `NativeHud.Show` wins, whichever resource calls it. The resource whose HUD was replaced
  hears [`native-hud:replaced`](/hud/reference/events), and its HUD object does nothing from then
  on: its methods return `false`. Showing a HUD again from the same resource replaces your own the
  same way, without the event.
- `NativeHud.Hide()` and `hud:Hide()` only hide your own HUD, never another resource's.
- `hud:IsShown()` says whether this HUD is the one on screen; `NativeHud.IsShown()` whether any
  is.
- When your resource stops, its HUD hides.
- The game hides the HUD by itself where it hides other HUD parts.

A resource that shares the screen with others, such as a race and a lobby, should
listen for `native-hud:replaced` and `native-hud:hidden` instead of assuming its HUD is still up.

```lua
AddEventHandler("native-hud:replaced", function(resource, byResource)
    if resource == GetCurrentResourceName() then
        myHud = nil
    end
end)
```
