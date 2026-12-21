# Quick Start

## A first rank

```lua
-- fxmanifest.lua
dependency "native-rank"
client_script "@native-rank/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua
NativeRank.Set({ rank = 12, value = 13250, min = 12000, max = 14000, text = false })
```

Hold the weapon wheel open: the shield shows 12, the header reads "1,250 / 2,000 XP" and the meter
is past half. `text = false` selects the game's XP header; without it the header shows the player's
name. `min` and `max` are the meter's ends, here where this rank starts and where the next one
does, in the same XP as `value`.

If your XP counts from 0 at each rank, leave `min` out:

```lua
NativeRank.Set({ rank = 3, value = 40, max = 100, text = false }) -- "40 / 100 XP"
```

## Changing it

```lua
NativeRank.SetValue(13500)                                     -- one key; the rest stays
NativeRank.Set("rank", 13)                                     -- the same, by name
NativeRank.Update({ rank = 13, min = 14000, max = 16500 })     -- a rank up
```

## From the server

```lua
-- fxmanifest.lua
server_script "@native-rank/server/api.lua"
```

```lua
NativeRank.SetFor(source, { rank = 12, value = 13250, min = 12000, max = 14000, text = false })
```

The server keeps it for that player, and sends it again if `native-rank` restarts. See
[From the Server](/rank/bar/server).

## Clearing it

```lua
NativeRank.Clear()
```

The wheel then shows the bar's defaults again: rank 1, the player's name and an empty meter.

## Where to go next

- [The Bar's Keys](/rank/bar/values) for every key, headers of your own and texts.
- [NativeRank (Client)](/rank/reference/api/client) for every call.
