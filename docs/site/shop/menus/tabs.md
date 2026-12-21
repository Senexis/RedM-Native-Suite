# Tabs

Scenes marked with tabs in the [scene table](./scenes) have a tab bar. Elsewhere `tabs` is
ignored.

![A train station menu on the All tab, with the tab bar's page dots under the subtitle](/screenshots/shop/train-station.webp)

```lua
NativeShop.CreateMenu({
    id = "store",
    title = "GENERAL STORE",
    scene = "description",
    tabs = {
        { id = "all", label = "All", all = true },
        { id = "food", label = "Food" },
        { id = "tools", label = "Tools" },
    },
    items = {
        { label = "Beans", tabs = { "food" } },
        { label = "Hammer", tabs = { "tools" } },
        { label = "Lantern" }, -- no tabs: shows on every tab
    },
    onTab = function(event)
        print(event.tab, event.previous)
    end,
})
```

Each entry of `tabs`:

| Key | Type | Notes |
| --- | --- | --- |
| `id` | string or number | Required. What an item's `tabs` list names, and what `menu.tab`, `SetTab` and `onTab` use. |
| `label` | text | The tab's name in the bar and the subtitle line. |
| `all` | bool | `true`: the tab shows every item. |

An item's `tabs` is a list of tab ids.

- A tab shows the items that list its id, items with no `tabs`, and everything when `all = true`.
- A tab with no visible item of its own (items without `tabs` don't count) is left out of the tab
  bar and comes back when one shows. A [lazy list](./menus#where-items-come-from)
  keeps every tab. When no tab has an item, all of them show. When the open tab loses
  its last item, the menu moves to the first tab, keeping the focused row if it shows there.
- The subtitle line shows the current tab's label.
- Each tab keeps its own focus. Switching tab runs `onTab`.
- `menu:SetTab("tools")` (or `menu:Set("tab", "tools")`) switches tab from code and runs `onTab`
  too; it takes a tab's id or its position, and an unknown tab, or a scene without a tab bar, warns
  and changes nothing. `menu:GetTab()` (or `menu:Get("tab")`) reads the id. Give the menu `tab = "tools"` to
  open on that tab; the first tab shows when it is unset or gone.

![The All tab between its Q and E keys, with a dot for each tab under it, listing the rows of every tab](/screenshots/shop/tabs-all.webp)

*An `all = true` tab.*
