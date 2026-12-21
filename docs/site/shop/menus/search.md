
# Search

Give a menu a `search` key and the core puts a **Search** row on top of its list. Select opens the
game's keyboard, and the list then shows only the rows that match what the player typed. Once
something is searched, **Clear** (the Option prompt on the Search row) shows every row again,
and a grayed-out **No Results** row right under Search says so when nothing on the tab matches:
it is the menu's [Empty row](./list-states#empty), with texts of its own while searching. Every
text of both rows comes from the core, in the player's language, and names what the menu searches.

```lua
NativeShop.CreateMenu({
    id = "players",
    title = "PLAYERS",
    scene = "description",
    search = { name = NativeShop.GetText("players.searchName") }, -- "players"
    items = {
        { label = "Arthur Morgan", search = "12" }, -- found by name or by server id
        { label = "Dutch van der Linde", search = "7" },
    },
})
```

![The World States menu with the Search row focused on top, the example's own List By row under it, rows with number badges, and the tooltip Finds world states by name, place, kind, game flag or script](/screenshots/shop/world-states-search.webp)

`search = true` gives a menu the search with every default; what it searches is then called
"items".

## Automatic search

`search = "auto"` shows the Search row only once the rows are more than the list shows at once:
about eight short rows or four tall ones, counting the [Filter](./filter) and [Sort](./sort) rows.
A short list then needs no search, and the row comes and goes as rows are added and removed. Once
something is searched it stays until the search is cleared, however few rows match. In the search
table, `auto = true` does the same, and `auto = 20` waits for more than 20 rows instead.

![A list of 13 rows with the Search row at the top, which showed once the rows no longer fit](/screenshots/shop/auto-search.webp)

## The search table

| Key | Type | Notes |
| --- | --- | --- |
| `name` | text | What the menu searches, in the plural and as it reads mid-sentence: "players", "resources", "weapons". The default texts put it in place: "Shows only the players that match the text you type." Default: "items". |
| `auto` | bool or number | `true`: the Search row shows only once the rows do not fit on screen; a number: once there are more rows than that. See [Automatic search](#automatic-search). |
| `filter` | bool | `false`: the core does not filter the rows; the [items builder](./menus#where-items-come-from) does it with `event.search`. |
| `keys` | list | Item keys the search matches besides the label, such as `{ "description", "rightText" }`. Any item key that holds a text or a number works; a description or info gives its text. |
| `rank` | bool | `false`: matching rows keep the list's order instead of best first. |
| `label`, `description`, `tooltip`, `prompt` | text | Replace the Search row's label, description, tooltip and Select prompt. |
| `noResults` | table | `label`, `description` and `tooltip` replace the No Results row's. |
| `keyboard` | table | `title`, `description`, `maxLength` (1 to 255, default 40) and `type` of the keyboard, as [NativeShop.ShowKeyboard](/shop/reference/api/native-shop) takes them. The title defaults to the Search row's label. |

## Which rows match

- What the player types is split into words, and a row matches when **every word** is found in
  its label, one of its `search` texts or one of the search's `keys`, in any order: "beans can" finds "Canned Beans".
  Case and the game's color tokens (`~COLOR_RED~`) are ignored; only letters A to Z change case.
- A word is found as a whole word, as the start of a word, anywhere in the text, or, in words of
  4 letters or more, with a typo: one letter added, missing or wrong (two from 8 letters on), so
  "rhods" still finds "Rhodes".
- Matching rows are sorted best first: whole words, then word starts, then anywhere, then typos,
  and the label before a `search` text; rows that match equally keep their order. `rank = false`
  keeps the list's own order. With a [filter](./filter), the search looks only at the rows it
  shows. With a [sort](./sort) too, the player can sort the results by
  something else; a search always starts on Relevance, best first.
- An item's `search` key is a text or a list of texts it is also found by, such as a model name
  or a server id. `search = false` keeps the row shown, in its place, whatever is searched, such
  as a row that does something with the list; such rows do not count as results.
  [Pinned rows](./items#pinned-rows) always show too, first or last.
- Hidden rows and rows on other tabs stay out, as always. Each tab shows No Results on its own,
  and the tab bar stays as it is.
- The Search row works on every scene with a list but the grid scenes. Elsewhere `search` is
  ignored, with a [debug warning](/shop/guide/debugging).
- On a [lazy list](./menus#where-items-come-from) the list does its own searching: its `count`
  function gets `event.search` and counts the matches, and `item(index, event)` builds them.
  `NativeShop.SearchList(list, event.search, getTexts, rank?)` finds them the way the menu's own
  search does, best first (`rank = false` keeps the list's order). `getTexts(entry)` returns an
  entry's text, or a list of texts with its label first; a blank search returns a copy of the list. `search = "auto"` shows the row once `count` is more than a screen with nothing searched or
  filtered (`count` is asked once more for that), and keeps it while a search or filter narrows the list.

## Searching in your own code

Every event the menu's handlers and builder get carries `event.search`: what was searched, as
typed, or nil. A builder runs again whenever the search changes, so it can list rows that only
make sense while searching, such as every model of every group:

```lua
NativeShop.CreateMenu({
    id = "spawn",
    title = "VEHICLES",
    search = { name = "vehicles" },
    items = function(event)
        -- Every model while searching, for the search to filter; the groups otherwise
        if event.search then return getAllModelRows() end
        return getGroupRows()
    end,
})
```

With `filter = false` the core leaves the rows as the builder returns them, for searches it
cannot do by label, or to cap a long list of results; No Results still shows when the builder
returns no row that counts as a result.

- `onSearch` (a menu handler) runs, and the `search` [event](/shop/reference/events) fires, each time
  the search changes, with `event.search`.
- `menu:GetSearchText()` reads the search, and `menu:SetSearchText(text)` searches as if the
  player typed it (nil or "" clears it). On screen, focus moves to the Search row.
- The search stays while the menu is behind the one on screen, so coming back from a row it opened
  shows the same rows. It is forgotten once the player goes back past the menu or the shop closes.
- The Search and No Results rows are the core's own: they are not among `menu:GetItems()`, and
  the menu's handlers, details and extra prompts do not apply to them.
