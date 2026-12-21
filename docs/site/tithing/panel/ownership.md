# Who Owns the Panel

There is one panel at a time, because the game has one tithing widget. Whichever resource showed
the panel on screen owns it.

- The last `NativeTithing.Show` wins, whichever resource calls it. The resource whose panel was
  replaced hears [`native-tithing:replaced`](/tithing/reference/events), and its panel object does
  nothing from then on: its methods return `false`.
- `NativeTithing.Hide()` and `panel:Hide()` only hide your own panel, never another resource's.
- `panel:IsShown()` says whether this panel is the one on screen; `NativeTithing.IsShown()`
  whether any is.
- When your resource stops, its panel hides.

```lua
AddEventHandler("native-tithing:replaced", function(resource, byResource)
    if resource == GetCurrentResourceName() then
        myPanel = nil
    end
end)
```
