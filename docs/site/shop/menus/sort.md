
# Sort

Give a menu a `sort` key with the things its rows can be sorted by, and the core puts a **Sort**
row on its list, right under the [Search](./search) and [Filter](./filter) rows when there are. Left and right step
through the choices; the first is **Standard**, the list's own order. Once something is chosen,
**Direction** (the Select prompt) turns the order around and **Clear** (the Option prompt) goes
back to Standard. These are the same buttons as Search and its Clear. Every text of the row comes
from the core, in the player's language, and names what the menu sorts.

```lua
NativeShop.CreateMenu({
    id = "goods",
    title = "GENERAL STORE",
    scene = "description",
    sort = {
        name = "goods",
        options = {
            { key = "label", label = "Name" }, -- each row's own label
            { key = "price", label = "Price", directions = { "Cheapest First", "Dearest First" } },
            { id = "weight", label = "Weight", descending = true }, -- each row's sort.weight
        },
    },
    items = {
        { label = "Beans", price = { cash = 0.75 }, sort = { weight = 1 } },
        { label = "Shovel", price = { cash = 4 }, sort = { weight = 6 } },
        { label = "Rope", price = { cash = 2.5 }, sort = { weight = 4 } },
    },
})
```

## The sort table

| Key | Type | Notes |
| --- | --- | --- |
| `options` | list | What the rows can be sorted by, in the order the row steps through them; see below. At least one. |
| `name` | text | What the menu sorts, in the plural and as it reads mid-sentence: "players", "goods". Default: the search's `name`, else "items". |
| `reorder` | bool | `false`: the core does not reorder the rows; the [items builder](./menus#where-items-come-from) does it with `event.sort`. |
| `label`, `description`, `tooltip`, `prompt` | text | Replace the Sort row's label, description, tooltip and Direction prompt. |

Each choice in `options`:

| Key | Type | Notes |
| --- | --- | --- |
| `key` | string | One of the rows' own item keys it sorts by, such as `"label"`, `"price"`, `"quantity"`, `"rightText"` or `"rank"`. A price sorts by its cash, else its gold; a quantity or slider by its value. |
| `id` | string or number | The key of the rows' `sort` tables it sorts by; a row's `sort` value wins over its own key. Defaults to `key`. One of the two is needed, and every choice's id must differ. |
| `label` | text | Required. What the Sort row shows for it. |
| `descending` | bool | `true`: it starts from high to low, such as play time longest first. |
| `directions` | list of two texts | What the two directions are called, low to high first: "Nearest First", "Farthest First". Default: "Ascending" and "Descending". The direction shows in the row's tooltip and description. |
| `description` | text | Replaces the row's description while it is chosen. |

## How rows are sorted

- A choice with a `key` reads what the rows already show, so nothing is copied. For values the
  rows do not show, such as a weight, an item's `sort` key is a table of its values by choice id:
  numbers, texts or true and false. Numbers sort as numbers; texts as the search compares them,
  without case or color tokens.
- Rows without a value for the choice go last, and rows with equal values keep their order.
- `sort = false` keeps a row in its place, such as a row that does something with the list. Rows
  with `search = false` keep their place too. [Pinned rows](./items#pinned-rows) stay first or
  last.
- The Sort row only shows while there is a row to sort: not on a tab whose rows all keep their
  place, and not while a search has No Results.
- Changing a row's `sort` values (`menu:UpdateItems`) sorts the list again, so live values such
  as distances keep it in order.
- The Sort row works on every scene with a list but the grid scenes. On a
  [lazy list](./menus#where-items-come-from) its `count` and `item` functions sort by
  `event.sort` (`{ id, descending }`, nil for the list's own order or Relevance) themselves. On
  menus with tall rows it shows its choice as text, as tall rows have no stepper.

## With a search

With a [search](./search) too, the first choice reads **Relevance** while something is searched:
the best matches first. A search always starts on Relevance, whatever was sorted before, and
clearing the search puts back what the list was sorted by before it. Sorting by something else
while searching sorts the results, best match first among equal values.

## Sorting in your own code

- Every event the menu's handlers and builder get carries `event.sort`: `{ id, descending }`, or
  nil for Standard and Relevance. A builder runs again whenever the sort changes.
- `onSort` (a menu handler) runs, and the `sort` [event](/shop/reference/events) fires, each time the
  player changes the sort, with `event.sort`.
- `menu:GetSortOrder()` returns the choice's id and whether it is descending, and
  `menu:SetSortOrder(id, descending)` sorts as if the player chose it (nil goes back to Standard;
  `descending` defaults to the choice's own). On screen, focus moves to the Sort row.
- The sort is kept and forgotten with the search and the filter: it stays while the menu is behind the one on
  screen, and goes once the player goes back past the menu or the shop closes.
- The Sort row is the core's own: it is not among `menu:GetItems()`, and the menu's handlers,
  details and extra prompts do not apply to it.
