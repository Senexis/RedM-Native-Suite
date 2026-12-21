# Quick Start

## A first locker

```lua
-- fxmanifest.lua
dependency "native-locker"
client_script "@native-locker/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua
local weapons = {
    { id = "cattleman", weapon = "WEAPON_REVOLVER_CATTLEMAN", place = "equipped", slot = "sidearm" },
    { id = "carbine", weapon = "WEAPON_REPEATER_CARBINE", place = "equipped", slot = "shoulder" },
    { id = "springfield", weapon = "WEAPON_RIFLE_SPRINGFIELD", place = "horse" },
    { id = "pump", weapon = "WEAPON_SHOTGUN_PUMP", place = "locker" },
}

RegisterCommand("locker", function()
    CreateThread(function()
        local ok, reason = NativeLocker.Open({ weapons = weapons })
        if not ok then
            print("The locker didn't open: " .. tostring(reason))
        end
    end)
end, false)
```

That opens the locker with the four weapons in the locker's order, with their game names and stats.
Call `Open` from a thread: it waits for the game's app.

## Answering the moves

The locker moves nothing on its own. Your `move` handler gets the locker's plan and moves the
weapons:

```lua
NativeLocker.AddEventHandler("move", function(event)
    if event.action == "stow" and not IsMyHorseNearby() then
        event.Refuse("Your horse isn't here.") -- the footer says why
        return
    end

    NativeLocker.ApplyMoves(event.moves)
    for _, move in ipairs(event.moves) do
        -- move.id, move.place ("locker", "horse" or "equipped"), move.slot, move.from
        MyInventory.SetWeaponPlace(move.id, move.place, move.slot)
    end
end)
```

A move can move two weapons: equipping one to a taken slot moves the one that was there.
`event.weapon` is the weapon's handle. The handler runs in a thread of its own, so it may wait,
as for the server.

## Where to go next

- [Weapons](/locker/usage/weapons) for every key.
- [Moves](/locker/usage/moves) for the rules.
- [NativeLocker (Client)](/locker/reference/api/client) for every call.
