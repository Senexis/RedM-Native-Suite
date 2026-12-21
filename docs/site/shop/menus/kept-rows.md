
# Kept Rows & Counts

An [items builder](./menus#where-items-come-from) runs each time its menu is entered. That keeps
the rows fresh, but a builder that asks your server makes the player wait for each answer as they
go back and forth. Three opt-in keys help:

- `cache` on a menu keeps the rows its builder returned for a while, or until you clear them.
- `prefetch` on a row builds the menu it opens while the row has focus.
- `count` on a row shows how many rows the menu it opens has.

## Kept rows

`cache = ms` (0 to 3600000) keeps the rows the builder returned for that many milliseconds. Entering the menu
again within that time shows them at once, without running the builder or asking the server
again:

```lua
NativeShop.CreateMenu({
    id = "bank",
    title = "BANK",
    subtitle = "Your Accounts",
    cache = 10000, -- reuse the rows for 10 seconds
    items = function(event)
        local accounts = NativeShop.Request("bank:getAccounts")
        local rows = {}
        for _, account in ipairs(accounts or {}) do
            rows[#rows + 1] = { id = account.id, label = account.name }
        end
        return rows
    end,
})
```

- The kept rows show only when the menu is entered with the same `context`, search, filter and
  sort as they were built with. Anything else runs the builder.
- `menu:Refresh()`, a new [search](./search), [filter](./filter) or [sort](./sort),
  [refresh triggers](./bound#refresh-triggers) and a store key the builder read changing always
  run it. On a menu that is not on screen, `menu:Refresh()` drops the kept rows, so its builder
  runs the next time it is entered.
- A language or units change drops every menu's kept rows.
- Changes you made to the rows from code (`item:Update`, `menu:RemoveItem`...) stay on the kept
  rows.
- The time counts from when the builder returned. Without `cache`, the builder runs on every
  entry, as before.

### Until cleared

`cache = true` keeps the rows with no time limit, until you clear them with `menu:Refresh()`:
on screen it runs the builder again, and off screen the builder runs the next time the menu is
entered. The new rows are then kept the same way. It fits lists that change only when your
resource says so, such as a list you refresh after a server event:

```lua
local garage = NativeShop.CreateMenu({
    id = "garage",
    title = "GARAGE",
    subtitle = "Your Wagons",
    cache = true, -- ask the server once, until the wagons change
    items = function()
        return getWagonRows(NativeShop.Request("garage:getWagons"))
    end,
})

RegisterNetEvent("garage:changed", function()
    garage:Refresh()
end)
```

Everything else above still applies: a different context, search, filter or sort, a search,
filter or sort change, refresh triggers and a language or units change run the builder too.

## Prefetch

`prefetch = true` on a row that opens a menu runs that menu's builder while the row has focus, so
Select opens it with no wait:

```lua
{ label = "Accounts", opens = "bank", prefetch = true }
```

- The builder starts once the row has kept focus for `Config.prefetch.delayMs` (250 ms), so
  scrolling past the row asks nothing. It runs once per focus, and coming back to the row with
  Back focuses it again.
- Entering the menu within `Config.prefetch.keepMs` (10 seconds), or within the menu's own
  `cache` when that is longer, shows the prefetched rows. Without `cache` they are used for one
  entry only.
- When the player selects the row while the builder still waits, the menu opens as for any
  [builder that waits](./list-states#builders-that-wait), and shows the rows of that same run
  when it returns, instead of starting a new one.
- `prefetch` works on a row whose `opens` is a menu id with an items builder.
- The prefetch runs only the builder, before the menu's `canEnter` guard, and with no `context`,
  as the row opens the menu. It is skipped for disabled rows and for menus the player is already
  in.

## Counts

`count = true` on a row that opens a menu shows how many rows that menu has as a
[number badge](./styles#number-badges) on the row (as the right text on a style without a badge).
It is off unless a row sets it. `count = "deep"` counts the rows inside the menus those rows open instead, however deep,
so a Shop row shows how many goods there are on all its shelves:

```lua
{ label = "Pantry", opens = "pantry", count = true },    -- badge 3: the pantry's rows
{ label = "Shop", opens = "shelves", count = "deep" },   -- badge 7: the goods on every shelf
```

- Only visible rows count, whatever the search or filter, and the core's own rows (Search,
  Filter, Sort, Loading, Empty) never do. A lazy list counts its `count`, as its search and filter leave it.
- A menu with a builder has no count until its builder has returned once (a `prefetch` helps).
  After that it shows the count of its last build. With `"deep"`, a builder menu inside that has
  not returned yet hides the whole count.
- Counts follow live changes, as [sale and new](./items#sale-and-new-carry-up) do.
- A count of 0 shows no badge, and a count above 99 shows 99 (with no warning, since the row
  didn't set the number).
- A row that sets its own `number`, `rightText` or badge image (`icon`, `back`) keeps it, and a
  row style with neither a badge nor right text shows no count.

The Kept Rows demo (`/demos kept_rows`, under Lists & Data > Built Lists) shows all three.
