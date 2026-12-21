# Who Owns the Line

There is one objective at a time, because the game has one objective line. Whichever resource
showed the objective on screen owns it.

- The last `NativeObjectives.Show` wins, whichever resource calls it. When another resource
  replaces your objective, you hear [`native-objectives:replaced`](/objectives/reference/events)
  (a resource replacing its own objective raises none), and your objective does nothing from
  then on: its methods return `false`.
- `NativeObjectives.Hide()` and `objective:Hide()` only hide your own objective, never another
  resource's.
- `objective:IsShown()` says whether this objective is the one on screen;
  `NativeObjectives.IsShown()` whether any is.
- When your resource stops, its objective hides.
- The game hides the line by itself where it hides the rest of the HUD.

```lua
AddEventHandler("native-objectives:replaced", function(resource, byResource)
    if resource == GetCurrentResourceName() then
        myObjective = nil
    end
end)
```
