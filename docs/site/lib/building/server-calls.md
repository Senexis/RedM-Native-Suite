# Server Calls

A client asks its resource's server side something with `NativeLib.Server.Request`, and the
server answers from a callback it registered. The server decides: it gets the calling player's
server id, checks the arguments, and answers `true` and any values, or `false` and a reason.

```lua
-- server
NativeLib.Server.RegisterCallback("buyCard", function(player, cardId)
    if type(cardId) ~= "string" then return false, "Unknown card." end

    local ok, reason = Cards.Buy(player, cardId)
    if not ok then return false, reason end
    return true, Cards.GetState(player)
end, { rateLimit = { count = 5, perMs = 10000 }, queue = true })
```

```lua
-- client, in a thread
local ok, result = NativeLib.Server.Request("buyCard", cardId)
if not ok then
    print(NativeLib.Text.ToString(result)) -- the reason, in the player's language
end
```

A handler runs in its own thread, so it may wait, for a database query for example. Returning
nothing, or `nil` first, answers `true`. A callback's name has no colon. `RegisterCallback` gives
`false` with a warning for a name, handler or option it can't use. Registering a name again
replaces the callback, and `NativeLib.Server.RemoveCallback(name)` removes it (calls to it are
answered as missing). The arguments come from the client: check every one before using it. A call
sends at most 32 arguments, and a player has at most 8 calls running at once; more are refused as
rate limited.

## Options

| Option | What it does |
| --- | --- |
| `ace` | An ace permission the player needs. |
| `check` | A function given the player and the arguments that returns `ok` and a reason. |
| `reason` | What a refused player is told; the game's "This option is not available right now." by default. |
| `rateLimit` | `{ count, perMs }`: refuses calls past `count` per `perMs` milliseconds for each player. |
| `queue` | `true` runs one call of each player at a time, the later ones waiting their turn. |
| `audit` | `true` prints every call to the server console; a function gets each call's entry instead. Audited calls fire the [`native-lib:audit`](/lib/reference/events#native-lib-audit) server event too. |

## Refused and failed calls

A call the server refuses or doesn't answer returns `false` and a reason in the player's
language: the callback's own `reason` (or the game's "This option is not available right now.")
when the player may not call it, "Wait ... before trying again." past its rate limit, "The server
didn't answer." after 10 seconds, and "Something went wrong." when the callback is missing or
fails, including a `check` or a handler that errors.
`NativeLib.Server.GetStatusText(status, waitMs?)` gives that text for a status (`"denied"`,
`"limited"`, `"missing"`, `"error"` or `"timeout"`), and `NativeLib.Server.RequestWithWait(name, ...)` also returns, first, how long a
limited call must wait in milliseconds (nil when the call wasn't limited).
`NativeLib.Server.GetRefusalText(reason, values?)` turns a reason into text: a word such as
`"noRoom"` reads the resource's `reasons.noRoom` text, else the status text of that name; anything
else is read as text.

When the server's handler waits on the player, such as for a pick from a menu it opened,
`NativeLib.Server.PauseTimeouts(true)` holds the timeouts of every waiting call until
`PauseTimeouts(false)`. Each hold needs its own release.

## Calling another resource

Each resource's calls travel on its own events (`<resource>:lib:request` and
`<resource>:lib:answer`), so resources never see each other's calls. `"resource:name"` calls
another resource's callback, such as `NativeLib.Server.Request("my-bank:getBalance")`.
