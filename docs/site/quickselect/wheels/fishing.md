# The Fishing Wheel

The fishing wheel replaces the weapon wheel while the player holds a fishing rod.

## Put Away

Its Put Away prompt puts the rod away (the player goes unarmed) and closes the wheel.
`NativeQuickSelect.SetPutAway(false)` hides the prompt, and `nil` shows it again.

Your resource can keep the rod in hand, such as while a fish is on the line:

```lua
NativeQuickSelect.AddEventHandler("putAway", function(event)
    if fishOnTheLine then
        return false -- or event:Cancel()
    end
end, { phase = "before" })
```

A `"before"` handler must answer at once, without waiting. After the rod is put away, `putAway`
is told to every listener.

## Tackle

The wheel has two slots, bait and lures. The game fills them from the player's game inventory, as
it fills the item wheel: with no fishing tackle there, both read "Empty". Your resource puts tackle
there with `SetItem`, by its item database name:

```lua
NativeQuickSelect.SetItem("UPGRADE_FSH_BAIT_WORM", 10) -- the bait slot
NativeQuickSelect.SetItem("UPGRADE_FSH_BAIT_LURE_RIVER", 1) -- the lure slot
```

Tackle goes in the game inventory (in `SLOTID_UPGRADE`), and works as any other [item](/quickselect/wheels/items): the count is the
player's whole count, `select` reaches your resource, and nothing is used by itself.

| Slot | Items |
| --- | --- |
| Bait | `UPGRADE_FSH_BAIT_WORM`, `_BREAD`, `_CORN`, `_CHEESE`, `_CRICKET`, `_CRAYFISH` |
| Lures | `UPGRADE_FSH_BAIT_LURE_RIVER`, `_LAKE`, `_SWAMP`, the legendary `UPGRADE_FSH_BAIT_LEG_LURE_RIVER`, `_LAKE`, `_SWAMP` and `UPGRADE_FSH_BAIT_SPINNER_FRESHWATER_LEG` |

`SetTackle` marks which slot is on the line, a bobber for bait or a lure. It marks a slot; it puts nothing in it:

```lua
NativeQuickSelect.AddEventHandler("select", function(event)
    if event.item == "UPGRADE_FSH_BAIT_LURE_RIVER" then
        NativeQuickSelect.SetTackle("lure") -- or "bait"; nil marks neither
    end
end)
NativeQuickSelect.Set("tackle", "lure") -- the same as SetTackle; also Set({ tackle = "lure" })
print(NativeQuickSelect.GetTackle())
```

The last resource to call it wins.
