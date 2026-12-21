# Quick Start

## Mark an area and open the map

```lua
-- client.lua
RegisterCommand("lookmap", function()
    -- The areas keep what you set, whether the map is open or not
    NativeHuntMap.GetZone(7):SetVisible(true)
    NativeHuntMap.GetZone(12):SetVisible(true)

    local ok, reason = NativeHuntMap.Open({
        onClose = function(event)
            print("The map was put away: " .. event.reason)
        end,
    })
    if not ok then
        print("The map didn't open: " .. reason)
    end
end)
```

`/lookmap` has the player take out the folded map and unfold it, with zones 7 and 12 marked.
The player puts it away with Put Away (F), and `onClose` gets `"player"`.

## Draw another animal

Each zone shows the game's own drawing by default. Give it another zone's drawing with `animal`:

```lua
local zone = NativeHuntMap.GetZone(7)
zone:SetAnimal(NativeHuntMap.GetZone(1):GetAnimal())
```

A change shows at once while the map is open.

## Put it away

```lua
NativeHuntMap.Close()
```

The map is put away, and `onClose` gets `"script"`. Only the resource that opened the map can
close it.

## Legendary animals

Which zones each legendary animal has, and the treasure hunt, are in `example-huntmap`: see
[The Example's Hunts](/huntmap/display/hunts) and copy what your server needs.

## Where to go next

- [The Marked Areas](/huntmap/display/zones) for every zone and key.
- [NativeHuntMap (Client)](/huntmap/reference/api/client) for every call.
