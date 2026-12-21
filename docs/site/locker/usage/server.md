# From the Server

A locker the server opens sends every move to the server. Your server's handler answers and
moves what it allows with `ApplyMovesFor`, so a modified client can't move weapons you don't
allow, and it may wait, as for a database.

```lua
-- fxmanifest.lua
dependency "native-locker"
server_script "@native-locker/server/api.lua"
server_script "server.lua"
```

```lua
-- server.lua
NativeLocker.SetMoveHandler(function(player, move)
    if move.action == "store" and not IsNearLocker(player) then
        return false, "You're too far from the locker."
    end

    for _, planned in ipairs(move.moves) do
        SaveWeaponPlace(player, planned.id, planned.place, planned.slot)
    end

    NativeLocker.ApplyMovesFor(player, move.moves) -- the locker moves nothing itself
    return true
end)

RegisterCommand("locker", function(player)
    NativeLocker.OpenFor(player, {
        weapons = LoadWeapons(player),
    })
end, false)
```

- `OpenFor(player, definition)` takes the same [definition](/locker/usage/weapons) as the
  client's `Open`, without functions.
- While the server decides, the row's prompts are off. A refusal's reason shows in the
  footer for `Config.reasonMs`.
- The move's shape is checked before your handler runs, and calls are rate limited; still check
  every weapon id against what the player owns.
- Without a handler, or a handler that doesn't call `ApplyMovesFor`, nothing moves.
  `UpdateWeaponFor(player, id, patch)` changes one weapon.
- `CloseFor(player)` closes it. The server events `native-locker:server:opened`
  (`player`, `ok`, `reason`) and `native-locker:server:closed` (`player`, `reason`) say
  when the player's locker opened and closed.
