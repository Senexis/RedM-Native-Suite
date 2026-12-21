# Server Menus

A resource can show a menu from its server alone, with no client script of its own: a vote, a
reward to pick, a job board, an admin panel. `NativeShop.OpenFor(player, menu)` sends the menu to
the player, the core's client shows it, and every handler runs back on the server. Rows, prompts,
tabs, value rows, builders and pickers work as they do in a client script.

```lua
-- fxmanifest.lua
server_script "@native-shop/server/api.lua"
```

```lua
-- server.lua
local votes = {}

RegisterCommand("vote", function(player)
    NativeShop.OpenFor(player, {
        id = "vote",
        title = "TOWN VOTE",
        subtitle = "Who Runs the Saloon?",
        items = {
            { id = "dutch", label = "Dutch", tooltip = "Has a plan" },
            { id = "hosea", label = "Hosea", tooltip = "Knows people" },
        },
        onSelect = function(voter, event)
            votes[voter] = event.item
            return true, "Vote counted"
        end,
    }, { allowWalking = true })
end)
```

The menu needs no `client_script`, and so no client code: the definition travels to the player,
and a press runs the handler on the server, whose answer shows on the row as a
[result](./results#results).

## Opening

`NativeShop.OpenFor(player, menu, options)` takes the player's server id, a menu definition (or a
list of them, whose first one opens) and the [open options](./navigation) a client would pass to
`NativeShop.Open`: `focus`, `path`, `context`, `replace`, `allowWalking`, `orbitCamera` and the
rest. It waits for the client and returns `ok, reason` as `NativeShop.Open` does, with
`"no answer"` when the player's client didn't answer within 10 seconds. Outside a thread it
returns `true` at once. Commands, event handlers and callbacks run in one. A player id that is not
connected returns `false, "no such player"`, and a `menu` that is not a table returns
`false, "no such menu"`, both with a warning.

When the player already has a shop open, the menu shows in it, as `NativeShop.GoTo` would: Back
returns to where they were, only the navigation options (`focus`, `path`, `context`, `history`)
count, and the menus' handlers can run until that shop closes. With `replace = true` the open
shop closes and a new one opens on the menu instead. A shop that another resource's server menu
opened answers `"busy"` unless `replace` is set.

A menu's `id` is a string without `:`, `|` or `#`; a menu without one is `"main"`, or
`"_menu<position>"` after the first of a list. A bad id warns and opens nothing.

Send every menu the first one leads to in the same call. Rows open them by id, and inline
menus (`menu = { ... }` on a row) work too:

```lua
NativeShop.OpenFor(player, {
    { id = "board", title = "JOB BOARD", items = {
        { id = "jobs", label = "Jobs", opens = "jobs", tooltip = "Open jobs" },
    } },
    { id = "jobs", title = "JOBS", items = buildJobRows },
})
```

A menu key with a resource (`opens = "my-shop:store"`) opens another resource's menu, and a
`path` can put another resource's menus behind the one that opens, so Back goes there.

| Option | Type | Notes |
| --- | --- | --- |
| `onClose` | function | Server only: gets the player and the reason when the shop the menu opened closes, as the [close event](/shop/reference/events) does. `"script"` after `NativeShop.CloseFor`, `"dropped"` when the player leaves and `"stop"` when your resource stops. |

`NativeShop.CloseFor(player)` closes the player's shop when it shows a menu your resource sent;
`-1` closes it for every player. Your resource stopping closes them too.

## Handlers

Every handler a client menu has works here, and gets the player's server id first, then the
event. In the event, `menu` and `item` are ids rather than handles, `from` and `to` are menu ids,
and `data` is the row's data from the server:

```lua
{
    id = "deliver",
    label = "Deliver the Crate",
    data = { pay = 15 },
    onSelect = function(player, event)
        -- event.menu == "jobs", event.item == "deliver", event.data.pay == 15
        if not payPlayer(player, event.data.pay) then return false, "The job is taken" end
        return true, "Paid"
    end,
}
```

| Key | Answer |
| --- | --- |
| `onSelect`, `onChange`, `onPrompt` and the other row and menu handlers | `false` and a reason, or `true` and a text, show on the row |
| `items` | The rows, built on the server each time the menu is entered |
| `validate` | `false` and a reason refuses the typed text |
| `canEnter`, `canLeave` | `false` and a reason keeps the player where they are |

A row's `data` never leaves the server, so a client can't change it. The client can still send
any event, as for a [server callback](./server-actions#callbacks): check what you need on the
server, not on the row. A handler's answer shows only as the row's result: a server menu has no
way to change a row (its right text, label or value) after it, so a row that shows what the
player chose, such as `rightText = rewards[player]`, shows the new choice once the menu is sent again
(or, with an `items` builder, entered again). A value row's own value (`toggle`, `options`, `input`) changes on the client
as the player picks it. The handlers of the menus you sent to a player run only for that player,
and only until the shop they opened closes. Menus sent while it is open join them, and a menu
sent again with the same id replaces its rows and handlers.

Some keys need an answer at once or come too often to ask the server for, so a server menu
can't have them: `onTick`, `onFocus`, `onBlur`, `closeWhen`, `item` (lazy lists), a `serverArgs` function (use a list, or an `onSelect`), bound keys and
stores. They are left out with a warning in the server console. `serverAction` rows work, and call
your resource's callbacks.

Texts work as in [server actions](./server-actions#texts-from-the-server):
`NativeShop.GetText(key)` reads your resource's locales on the client, in the player's language.
List them in `files { "locales/*.lua" }` so the client has them.

## Pickers

`NativeShop.PickFor(player, menu, options)` shows a menu as a [picker](./pickers) and waits until
the player picks a row with Select. It returns the row's id, its data and the menu's id, or
nothing when the player goes back or closes the shop. It needs a thread; elsewhere it warns and
returns nothing. `options` are the navigation options, and the open options when the shop is closed.

```lua
onSelect = function(player)
    local id, reward = NativeShop.PickFor(player, {
        id = "rewards",
        title = "REWARDS",
        items = {
            { id = "hat", label = "Stetson", data = "hat", tooltip = "A wide brim" },
            { id = "watch", label = "Pocket Watch", data = "watch", tooltip = "Keeps good time" },
        },
    })
    if not id then return false, "No reward picked" end

    giveReward(player, reward)
    return true, "Took it"
end
```

With the shop open, the picker shows over it and Back returns there; with it closed, the shop
opens on the picker and closes again after the pick. A handler may wait for a pick for as long as
the picker shows: the row stays busy, and the 10 seconds the client gives a handler don't count
while it shows.

## What the client sees

The core defines your menus under its own name with your resource in front, so a menu `vote` of
the resource `town` is `native-shop:town/vote` to [events](/shop/reference/events) of every resource and
to `NativeShop.GetCurrent`. The player must have the core running, which every player of a server
with `ensure native-shop` has.
