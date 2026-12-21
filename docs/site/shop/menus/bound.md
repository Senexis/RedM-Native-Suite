
# Bound Rows

A bound key gets its value from a function instead of a fixed value, and keeps it up to date by
itself. Put your data in a **store**, set keys to functions that read it, and write to the store
from anywhere: every key, row, builder and menu title that read what changed updates on the next
frame. You no longer call `item:Update` or `menu:Refresh()` to keep a menu in step with your
data.

```lua
local state = NativeShop.CreateStore({ gold = 0, godMode = false, players = {} })

NativeShop.CreateMenu({
    id = "admin",
    title = function() return ("ADMIN (%d)"):format(#state.players) end,
    store = state,
    items = {
        { id = "gold", label = "Gold", rightText = function() return ("%d"):format(state.gold) end },
        { id = "god", label = "God Mode", toggle = true, bind = "godMode" },
    },
})

-- Anywhere in your resource: the row and the title follow
state.gold = state.gold + 10
table.insert(state.players, { id = 3, name = "Sadie" })
```

## Stores

`NativeShop.CreateStore(data)` returns a table you read and write as any other. It remembers which
bound keys, builders and polls read each of its keys, and runs them again when one changes. Tables
in it are watched too, as are tables you write into it, so `state.players[3] = player` or
`table.insert(state.players, player)` updates whatever went through `state.players`. `pairs`,
`ipairs`, `#` and the table library work on it. The store takes over the table you give it: write
through the store from then on. `CreateStore` warns and starts empty when the table has a
metatable of its own. `NativeShop.IsStore(value)` tells whether a value is a store, or a table
read from one.

- Writing the value a key already has changes nothing. Writing a new table to a key updates
  everything that read through the old one.
- Several writes in one frame update each bound key once, and each menu gets one change.
- A store is your resource's own: it never leaves it, so its functions and tables can be anything.

::: warning Natives, events and exports see an empty table
A store and the tables read from it are stand-ins for your data. Pass
`NativeShop.ToPlain(state)` (or `NativeShop.ToPlain(state.players)`) to `TriggerServerEvent`,
`json.encode`, exports and natives. It gives the data itself, not a copy: keep writing through the
store, or nothing updates.
:::

## Bound keys

Any key of a menu or item that is not a handler can be a function: `label`, `description`,
`tooltip`, `rightText`, `price`, `enabled`, `reason`, `visible`, `options`, `value`, `title`,
`subtitle`, `details` and the rest. The function returns the key's value, as you would write it in
the definition, and gets an event with `menu`, and on an item also `item` and its `data`:

```lua
NativeShop.DefinePreset("player", {
    label = function(event) return state.players[event.data.index].name end,
    tooltip = function(event) return ("Ping %d"):format(state.players[event.data.index].ping) end,
})
```

- Keys starting with `on`, `items`, `item`, `validate`, `closeWhen`, `canEnter`, `canLeave` and
  `serverArgs` take handler functions, as before. `onHorse` is a value, so it can be bound.
- A bound key has its value as soon as the menu or item is created, before it shows.
- Only the store keys a function reads make it run again. A function that reads no store runs
  once.
- Returning `nil` clears the key. A function that raises an error prints it and keeps the key's
  last value.
- Setting the key by hand (`item:SetLabel("Done")`, or `item:Set("label", "Done")`) replaces its
  binding. `item:Update({ label = function() ... end })` binds a key later.
- Bound keys work on menus and items. Rows of a lazy list (`item = function(index)`) get their
  values once, each time they are built.

## Two-way binding

`bind = "godMode"` on a [value row](./values) ties its value to a store key both ways: the row
shows the store's value, and a change the player makes is written into the store before your
`onChange` runs (with [debounce](./values#debounce), once it runs). Toggles, ranges, inputs and
options all bind their `value`.

```lua
NativeShop.CreateMenu({
    id = "settings",
    title = "SETTINGS",
    store = state,
    items = {
        { id = "god", label = "God Mode", toggle = true, bind = "godMode" },
        { id = "volume", label = "Volume", range = { min = 0, max = 10 }, bind = "audio.volume" },
    },
})
```

| Key | Type | Notes |
| --- | --- | --- |
| `bind` | string | The store key the row's value is, or a path through the store's tables such as `"audio.volume"`. The tables on the way must exist. |
| `store` | store | On an item, the store its `bind` reads; by default its menu's. On a menu, the store its items bind to. |

The store is the source: set the store, not the row. A `value` next to `bind` is ignored with a
warning, and setting the value by hand ends the binding.

## Polling game state

```lua
local stop = state:Poll("distance", function()
    return #(GetEntityCoords(PlayerPedId()) - STORE_COORDS)
end, 500)
```

`store:Poll(key, read, intervalMs)` writes what `read()` returns into the key every `intervalMs`
milliseconds (500 by default), but only while a menu of your resource that reads the key is on
screen, and once right away when such a menu shows. With no menu reading it, a poll costs nothing:
a resource's polls share one loop, which runs only while one of its menus is on screen.
It returns a function that stops it, and polling the same key again replaces its poll. `read` must
not `Wait`. An error in `read` prints once and the key keeps its value.

## Builders that follow the store

An [items builder](./menus#where-items-come-from) that reads the store runs again, keeping focus,
when what it read changes while its menu is on screen. A menu that is not on screen builds again
when it is entered, as always. Only what the builder reads before its first `Wait` counts.

```lua
NativeShop.CreateMenu({
    id = "players",
    title = "PLAYERS",
    items = function()
        local rows = {}
        for _, player in ipairs(state.players) do
            rows[#rows + 1] = {
                id = player.id,
                label = player.name,
                rightText = function() return ("%d ms"):format(player.ping) end,
            }
        end
        return rows
    end,
})
```

Here a player joining or leaving rebuilds the list, while a ping changing only updates that row.
Read only what decides the rows in the builder itself, and let the rows' own bound keys read the
rest: a builder that reads a polled key rebuilds at every poll.

## Refresh triggers

For data that is not in a store, a menu can run its builder again by itself while it is on screen:

| Key | Type | Notes |
| --- | --- | --- |
| `refreshOn` | string or list | Event names: when one fires in your resource (`TriggerEvent`, or a net event you registered with `RegisterNetEvent`), the menu refreshes, once a frame however often it fires. |
| `refreshEvery` | int | Milliseconds, 100 to 3600000: the menu refreshes on that timer while it shows. The timer waits while a builder that waits is loading. |

```lua
NativeShop.CreateMenu({
    id = "bounties",
    title = "BOUNTIES",
    refreshOn = { "bounties:changed" },
    refreshEvery = 10000,
    items = buildBounties,
})
```

Both do what `menu:Refresh()` does: a builder runs again, or a lazy list asks for its rows again.
For values that change over time without your code writing them, such as a countdown, keep using
[`onTick`](./prompts#timers).
