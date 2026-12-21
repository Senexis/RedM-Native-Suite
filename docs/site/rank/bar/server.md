# From the Server

Most servers keep XP on the server. Load the server API and set each player's rank from there:

```lua
-- fxmanifest.lua
dependency "native-rank"
server_script "@native-rank/server/api.lua"
```

```lua
AddEventHandler("myLeveling:xpChanged", function(player, xp)
    local rank, rankStart, nextRank = MyLeveling.GetRank(xp)
    NativeRank.SetFor(player, { rank = rank, value = xp, min = rankStart, max = nextRank, text = false })
end)
```

`SetFor(player, key, value)` (or `SetFor(player, table)`), `UpdateFor`, `ClearFor` and
`GetFor(player, key)` work as the client's `Set`, `Update`, `Clear` and `Get`, for one player. They
take the same [keys](./values), checked the same way. `NativeRank.unset` and
`NativeRank.GetGameText(key)` exist on the server too.

`SetFor` and `UpdateFor` return `false` and a problem text for a wrong key, and
`false, "unknownPlayer"` when nobody on the server has that id. `GetFor` returns `nil` while the
server has no rank set for the player (`GetFor(player)` gives a copy of every key set, with
`owner`). `ClearFor` returns `false` when the player's rank isn't your resource's.

## Kept for the player

The server keeps each player's rank until your resource clears it, the player leaves or your
resource stops. When `native-rank` starts on the player's client (they join, or it restarts), the
server sends their rank again, so you set it once and don't need to set it again on join.

## Client and server together

A rank set from the server and one set from a client are one bar: whichever came last shows. The
owner is your resource's name on both sides, so your resource's client can change or `Clear` a
rank its server set. The server's copy stays as it was until your server changes it, and the next
`SetFor` sends the server's keys, replacing the client's.
