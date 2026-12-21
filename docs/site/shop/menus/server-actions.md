# Server Actions

Most rows that do something real ask the server: buy, kick, save. The core carries those calls
for you. Register a callback on the server, point a row at it with `serverAction`, and the core
sends the call, checks it on the server, waits for the answer and shows it on the row. There are
no event names or answer events to write.

```lua
-- fxmanifest.lua
client_script "@native-shop/client/api.lua"
server_script "@native-shop/server/api.lua"
```

```lua
-- server.lua
NativeShop.RegisterCallback("buy", function(player, item)
    if item ~= "beans" then return false, "We don't sell that" end
    if not takeMoney(player, 0.75) then return false, "Not enough money" end

    giveItem(player, item)
    return true, "Bought"
end, { rateLimit = { count = 5, perMs = 10000 }, audit = true })
```

```lua
-- client.lua
{
    id = "beans",
    label = "Canned Beans",
    tooltip = "In stock",
    prompts = { select = "Buy" },
    serverAction = "buy",
    serverArgs = { "beans" },
}
```

Pressing Select sends `"beans"` to the `buy` callback. While the server works, the menu is
[busy](./busy) as it is for any handler, and pressing again sends nothing; with `busy = "item"`,
only the row waits. The answer then shows on the row as a
[result](./results#results): `false` and a reason in red with the error sound, `true` and a text
as is, and `true` alone shows nothing.

## Callbacks

`NativeShop.RegisterCallback(name, handler, options)` in a server script registers a callback of
your resource and returns whether it did. The name is a non-empty string without a colon. A bad
name, a handler that is not a function or an invalid option warns on the server console and
registers nothing. The handler gets the calling player's server id, then the arguments the client
sent. It returns `true` and any values to answer with, or `false` and a reason; returning nothing
answers `true`. It runs in its own thread, so it may wait, for a database for example.

| Option | Type | Notes |
| --- | --- | --- |
| `ace` | string | An ace permission the player needs. Without it the call is refused with `reason`. |
| `check` | function | Gets the player and the arguments, and returns `ok, reason`; `reason` replaces the option's. A call it refuses doesn't run. A `check` that raises an error refuses the call too, with a warning, and the client gets "Something went wrong." |
| `reason` | text | What a refused player is told. By default the game's "This option is not available right now." |
| `rateLimit` | table | `{ count, perMs }`: at most `count` calls per `perMs` milliseconds, per player. |
| `queue` | boolean | `true` runs one call of each player at a time; later calls wait their turn. |
| `audit` | `true` or function | Logs every call. See [Audit log](#audit-log). |

Registering a name again replaces its callback, and `NativeShop.RemoveCallback(name)` removes it;
calls to a removed name are answered as missing. A call carries at most 32 arguments; the rest are dropped.

::: warning Arguments come from the client
A player can send any arguments, with or without the menu. Check every argument before using
it, and keep the decision on the server: a callback that takes a price from the client lets the
client set the price.
:::

The rows a [permission](./permissions) grays out on the client are only what the shop shows. Give
the callback the same `ace` so the server checks it too:

```lua
-- client: grays the rows out for players without the ace
NativeShop.SetPermission("admin", { ace = "adminmenu" })

-- server: refuses calls from players without it
NativeShop.RegisterCallback("kick", kickPlayer, { ace = "adminmenu", audit = true })
```

## Rows

| Key | Type | Notes |
| --- | --- | --- |
| `serverAction` | string | The callback that Select calls, or a change of a [value row](./values): options, a range, a toggle or an input. `"resource:name"` calls another resource's. |
| `serverArgs` | list or function | The arguments to send; a change adds the new value after them. A function gets the Select or change event and returns the whole list, or `nil` to send nothing. |

On a value row (options, a range, a toggle or an input), `serverAction` runs when the value
changes instead of on Select, and the callback gets the new value after `serverArgs`: for
options, the chosen option's position. A `serverArgs` function gets the change event and returns
the whole list. The change shows at once, and goes back by itself when the
server says no, see [Value rows](./values#the-value). Every change is sent, so give a range a
[debounce](./values#debounce) to send one call when the player stops. To act on Select instead,
as a stepper that picks the count to buy, give the row an `onSelect` that calls
[`NativeShop.Request`](#asking-the-server-yourself).

```lua
{ id = "wager", label = "Wager", range = { min = 0, max = 100, step = 10 }, serverAction = "wager", debounce = 300 }
-- server: NativeShop.RegisterCallback("wager", function(player, amount) ... end)
```

A menu can have them too, for every row that has no Select handler of its own, with
`serverArgs` reading the row from the event:

```lua
NativeShop.CreateMenu({
    id = "players",
    title = "PLAYERS",
    serverAction = "teleport",
    serverArgs = function(event)
        return { event.data.serverId }
    end,
    items = buildPlayerRows,
})
```

A call past the callback's `rateLimit` plays the error sound and grays Select out on the row until
the server allows the next one, with "Wait 10 s before trying again." counting down in its
tooltip; once it ends, the row shows its own tooltip again. See [Cooldowns](./results#cooldowns).

A row with both `serverAction` and `onSelect` (`onChange` on a value row) runs only
its own handler, with a warning. Both keys can
change like any other: `item:Update({ serverArgs = { 5 } })`, and
`item:Update({ serverAction = NativeShop.unset })` takes the action off again.

## Asking the server yourself

`NativeShop.Request(name, ...)` calls a callback from any handler or thread, and waits for the
answer. It returns what the callback returned: `true` and its values, or `false` and a reason.

```lua
onSelect = function(event)
    local ok, reasonOrPlayers = NativeShop.Request("players")
    if not ok then return false, reasonOrPlayers end

    event.menu:SetItems(toRows(reasonOrPlayers))
end
```

A call the server refuses, or doesn't answer, returns `false` and a reason in the player's
language too, so a handler can return it as it is:

| What happened | Reason |
| --- | --- |
| The player lacks the `ace`, or `check` refused | The callback's reason, or the game's "This option is not available right now." |
| Past the `rateLimit` | "Wait 5 s before trying again." with the time left. |
| No answer within 10 seconds | "The server didn't answer. Try again." A row offers [Retry](#retry). |
| The callback failed | "Something went wrong." The server console has the error (once, while it fails the same way). A row offers [Retry](#retry). |
| No such callback | "Something went wrong." The server console says which. |

## Retry

When a call fails or gets no answer, the row says so in red and the prompt that made the call
becomes Retry: Select for `serverAction`, Option for an `onOption` that called
`NativeShop.Request`, and so on. A change of a value row retries on Select, whether it came from
Select or from left and right, since left and right only step. Retry runs the same handler again with the same event: the same call with the same arguments, and
on a value row the same change, shown again at once. A refusal (`false` and a reason from the
callback, a missing `ace`, a `check` or the rate limit) and a callback that doesn't exist offer no
Retry, since asking again gets the same answer.

This works for any handler of a row that returns the reason `NativeShop.Request` gave, not only
for `serverAction`:

```lua
onSelect = function(event)
    local ok, reason = NativeShop.Request("save", event.value)
    if not ok then return false, reason end -- Retry after a failure or no answer
end
```

Retry stays until the player presses it, moves the row's value or leaves the menu.

## Texts from the server

A callback's reasons and texts can be translated: `NativeShop.GetText(key, values)` on the server
names a text of your resource's [locales](/shop/guide/translations), and the player's client shows it in
their language. `NativeShop.GetGameText(key)` names one of the game's.

```lua
return false, NativeShop.GetText("shop.short", { amount = price })
```

## Audit log

`audit = true` prints every call of a callback to the server console, refused ones included:

```
[MyShop] Audit: Arthur (3) used buy ["beans"]: ok (Bought)
```

`audit = function(entry)` gets each entry instead, to write it where you keep your logs. Every
audited call also fires the `native-lib:audit` server event, so one logging resource can collect
the calls of every resource:

```lua
AddEventHandler("native-lib:audit", function(entry)
    -- entry.resource, entry.name, entry.player, entry.playerName, entry.arguments,
    -- entry.status, entry.ok, entry.reason, entry.time
end)
```

`status` is `"ok"` when the handler ran, and `ok` then says what it answered. Otherwise it is
`"denied"`, `"limited"`, `"missing"` or `"error"`.

Besides each callback's own `rateLimit`, a player can have at most 8 calls of one resource running
at once; more are refused as past the limit.
