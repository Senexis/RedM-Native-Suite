
# Loading & Empty

Two rows of the core's own can stand in for a menu's items: **Loading** while its
[items builder](./menus#where-items-come-from) waits, and **Empty** once a menu on screen has no
rows. Both are grayed out, show only Back, and come in the player's language. They go right under
the [Search](./search) row when the menu has one, and under the rows
[pinned](./items#pinned-rows) on top.

## Builders that wait

An items builder may `Wait`, for example for an answer from your server:

```lua
local accounts

RegisterNetEvent("bank:accounts", function(list)
    accounts = list
end)

NativeShop.CreateMenu({
    id = "bank",
    title = "BANK",
    subtitle = "Your Accounts",
    items = function(event)
        -- Ask the server, and wait up to 5 seconds for its answer
        accounts = nil
        TriggerServerEvent("bank:getAccounts")
        if not NativeShop.WaitFor(function() return accounts ~= nil end, 5000) then
            error("The bank did not answer.") -- see When a builder fails
        end

        local rows = {}
        for _, account in ipairs(accounts) do
            rows[#rows + 1] = { id = account.id, label = account.name, rightText = account.balance }
        end
        return rows
    end,
})
```

- A builder that returns within `Config.loadingRowAfterMs` (250 ms by default) shows no Loading
  row: the menu opens with its rows, as with a builder that does not wait.
- A slower one opens the menu with the **Loading** row. Its rows replace it as soon as the
  builder returns and their images have loaded. Focus goes to the row the player would have
  been on (the one they come back to, or the first available one).
- The player can go Back while it loads; what the builder returns after that is ignored, and it
  runs again the next time the menu is entered.
- A menu with [`cache`](./kept-rows) shows its kept rows without Loading, and a
  [prefetched](./kept-rows#prefetch) menu may have its rows before the player goes in.
- `menu:Refresh()`, a new [search](./search) or [sort](./sort) and a language change run the
  builder again: Loading shows again while it waits, and focus comes back to the same row.
  When a builder runs again before the last run returned, only the newest run counts.
- A builder that raises an error, before or after its `Wait`, fails as any builder does; see
  [When a builder fails](./navigation#when-a-builder-fails).

Only `items` builders can wait. The `item` function of a [lazy list](./menus#where-items-come-from)
must still return straight away.

## Empty

A menu with no rows does not open when the player goes to it: they stay where they are (see
[Navigation](./navigation#moving-between-menus)). A menu that is already open shows the **Empty**
row when it has no rows left, for example:

- its last row was removed or hidden, or a refresh returned none,
- a builder that waited returned none,
- only [pinned rows](./items#pinned-rows) are left, as they do not count.

While the menu is [searched](./search) or [filtered](./filter), the same row reads **No Results**
and takes the search's `noResults` texts. Scenes without a list and grids show neither row, and a
lazy list shows only No Results, when its `count` is 0 while searched or filtered.

## Texts

The `loading` and `empty` menu keys change the rows' texts. Each takes `label`, `description`
and `tooltip`:

```lua
NativeShop.CreateMenu({
    id = "stall",
    title = "STALL",
    subtitle = "Today's Goods",
    loading = { tooltip = "Asking the vendor" },
    empty = {
        label = "Sold Out",
        description = "Everything is gone for today. Come back tomorrow.",
        tooltip = "Come back tomorrow",
    },
    items = function() ... end,
})
```

| Row | Default label | Default description | Default tooltip |
| --- | --- | --- | --- |
| Loading | "Loading..." (the game's text) | "This list is still loading. Its rows show here as soon as they are ready." | "Please wait" |
| Empty | "Empty" | "There is nothing in this list right now." | "Nothing to show" |

The rows are the core's own: they are not among `menu:GetItems()`, and the menu's handlers,
details and extra prompts do not apply to them.

The List States demo (`/demos list_states`, under Lists & Data > Built Lists) shows each case.
