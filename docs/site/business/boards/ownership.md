# Who Owns the Board

There is one board at a time, because the game's business panels share their spot at the top
right. Whichever resource showed the board on screen owns it.

- The last `NativeBusiness.Show` wins, whichever resource calls it. The resource whose board was
  replaced hears [`native-business:replaced`](/business/reference/events), and its board object
  does nothing from then on: its methods return `false`. A resource that shows a second board
  replaces its own: no `replaced` event, but the first board's object does nothing either.
- `NativeBusiness.Hide()` and `board:Hide()` only hide your own board, never another resource's;
  they return `false` when there is none to hide.
- `board:IsShown()` says whether this board is the one on screen; `NativeBusiness.IsShown()`
  whether any is.
- When your resource stops, its board hides, and so does its trader menu.
- The game hides the board by itself where it hides the rest of the HUD.

```lua
AddEventHandler("native-business:replaced", function(resource, byResource)
    if resource == GetCurrentResourceName() then
        myBoard = nil
    end
end)
```
