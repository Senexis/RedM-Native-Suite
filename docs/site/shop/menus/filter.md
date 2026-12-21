
# Filter

Give a menu a `filter` key with the groups of rows it can show, and the core puts a **Filter** row
on its list, under the [Search](./search) row when there is one and above the [Sort](./sort) row.
Left and right step through the choices, wrapping at the ends; the first is **All**, every row. Once something is
chosen, **Clear** (the Option prompt) goes back to All, the same button as the search's Clear.
Every text of the row comes from the core, in the player's language, and names what the menu
filters.

```lua
NativeShop.CreateMenu({
    id = "goods",
    title = "GENERAL STORE",
    scene = "description",
    filter = {
        name = "goods",
        options = {
            { id = "food", label = "Food" },   -- rows that name "food" on their filter key
            { id = "tool", label = "Tools" },
            { key = "owned", label = "Owned" }, -- rows whose own owned key is set
        },
    },
    items = {
        { label = "Beans", filter = "food" },
        { label = "Coffee", filter = { "food", "drink" }, owned = true },
        { label = "Shovel", filter = "tool" },
        { label = "Show Tools", filter = false }, -- shows under every choice
    },
})
```

## The filter table

| Key | Type | Notes |
| --- | --- | --- |
| `options` | list | The choices, in the order the row steps through them after All; see below. At least one. |
| `name` | text | What the menu filters, in the plural and as it reads mid-sentence: "players", "goods". Default: the search's `name`, else the sort's, else "items". |
| `hide` | bool | `false`: the core does not leave rows out; the [items builder](./menus#where-items-come-from) does it with `event.filter`. |
| `all` | text | Replaces the label of the first choice, All. |
| `label`, `description`, `tooltip` | text | Replace the Filter row's label, description and tooltip. |

Each choice in `options`:

| Key | Type | Notes |
| --- | --- | --- |
| `id` | string or number | What rows name on their `filter` key to show under it. Defaults to `key`. One of the two is needed, and ids must differ between choices. |
| `key` | string | One of the rows' own item keys, such as `"owned"`, `"new"` or `"rightText"`: a row shows when it holds `value`, or anything but false without one. A price reads its cash, else its gold; a quantity or slider its value. |
| `value` | number, bool or text | The value `key` must hold. Texts compare as the search compares them, without case or color tokens. |
| `label` | text | What the Filter row shows for it. Required. |
| `description` | text | Replaces the row's description while it is chosen. |

## Which rows show

- An item's `filter` key is the id of a choice it shows under, or a list of them. A choice with a
  `key` shows the rows that name it, and the rows whose key holds its value.
- `filter = false` shows a row under every choice, in its place, such as a row that does
  something with the list. Such rows do not count as results. [Pinned rows](./items#pinned-rows)
  show under every choice too, first or last.
- When a choice leaves nothing on the tab, the grayed-out [Empty row](./list-states) reads **No
  Results**, right under the Filter row, which stays so the player can choose another.
- The Filter row only shows while there is a row to filter: not on a tab whose rows all have
  `filter = false`. A choice stays on as the player changes tabs.
- Changing a row's `filter` (`menu:UpdateItems`) filters the list again, so live groups such as
  players nearby stay right.
- The Filter row works on every scene with a list but the grid scenes; on any other, debug mode
  warns and the row does not show. On a
  [lazy list](./menus#where-items-come-from) its `count` and `item` functions leave out what
  `event.filter` (the choice's id) does not show themselves. On
  menus with tall rows it shows its choice as text, as tall rows have no stepper.

## With a search and a sort

A search looks only at the rows the filter shows, and keeps the filter: searching and clearing the
search leave the choice as it is. The sort orders what is left. No Results then says to change
the search or the filter.

## Filtering in your own code

- Every event the menu's handlers and builder get carries `event.filter`: the chosen choice's id,
  or nil for All. A builder runs again whenever the filter changes.
- `onFilter` (a menu handler) runs, and the `filter` [event](/shop/reference/events) fires, each time
  the player changes the filter, with `event.filter`.
- `menu:GetFilterChoice()` returns the choice's id, and `menu:SetFilterChoice(id)` filters as if
  the player chose it (nil goes back to All). On screen, focus moves to the Filter row.
- The filter is kept and forgotten with the search: it stays while the menu is behind the one on
  screen, and goes once the player goes back past the menu or the shop closes.
- The Filter row is the core's own: it is not among `menu:GetItems()`, and the menu's handlers,
  details and extra prompts do not apply to it.
