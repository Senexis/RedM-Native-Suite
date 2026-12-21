# Switching

In `example-playstyle`, a switch is a request:

```lua
local ok, reason = ExamplePlaystyle.SetDefensive(true)
```

| Now | `SetDefensive(true)` | `SetDefensive(false)` |
| --- | --- | --- |
| `offensive` | starts `enabling` | `false, "already"` |
| `enabling` | `false, "already"` | back to `offensive` (canceled) |
| `defensive` | `false, "already"` | starts `disabling` |
| `disabling` | back to `defensive` (canceled) | `false, "already"` |
| `revoked` | starts `enabling` | `false, "already"` |

A cancel posts no ticker and plays no sound. The options are `instant` (straight to `defensive`
or `offensive`), `silent` (no ticker or sound), `force` (goes through a block) and `reason` (what
`OnChange` gets, `"request"` by default).

## Blocking

`/playstyle block` sets `ExamplePlaystyle.blocked`, and every switch returns `false, "blocked"`
until it is turned off, unless the switch has `force`. Put your own rules in the same place,
such as no Defensive while wanted.

## Following changes

```lua
ExamplePlaystyle.OnChange(function(event)
    print(("%s -> %s (%s)"):format(event.previous, event.mode, event.reason))
end)
```

The reasons are `request`, `timer`, `cancel`, `revoke`, `attack`, `server`, `restore` and
`expired` (the revoked icon's time ran out).

## Remembering

With `remember = true` the example keeps the playstyle in the player's KVP
(`example_playstyle:mode`) and puts it back, at once and without a ticker, when it starts.

## The server

The example's client reports every mode to its server, which keeps it in the player's state bag,
replicated to everyone:

```lua
local mode = Player(source).state.playstyle -- "offensive", "enabling", ...
```

The server switches a player with the example's net events
(`example-playstyle:setDefensive` with `{ instant, force }`, and `example-playstyle:revoke`), as
`/playstyle_server` does. The mode comes from the player's client, where the passive flag lives;
a server that must not trust the client checks damage on the server as well.
