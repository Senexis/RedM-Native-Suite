# Input & Prompts

## Input

The book takes this input:

| Input | Does |
| --- | --- |
| Tab left or right, tapped | Turns one spread back or forward. |
| Tab left or right, held | Jumps to the previous or next section. |
| Up, down, left, right | Moves focus inside a page and across to the other page. |
| Mouse | Hovering an item focuses it; clicking selects it. |
| Select | `onSelect` on the focused item; on the index, turns to that section. |
| Buy (held) | `onBuy` once the hold completes, when the item shows Buy. |
| Back, tapped | Goes up one level: from a section's page to the index; on the index, closes. |
| Back, held | Closes the book after [`Config.bookCloseMs`](/catalog/reference/configuration) (1.5 seconds). |
| View | Shows or hides the [item panel](#the-item-panel); at the counter, on a weapon, opens the [weapon view](./opening#the-weapon-view). |
| Read | Opens the [Read overlay](#read). |

The book plays the game's shop sounds for focus, selecting, the panel and closing. Select and Buy
play a select sound when pressed; a purchase sound once a purchase has gone through is yours to
play (`PlaySoundFrontend`).

## Prompts

```lua
prompts = {
    select = "Buy",                       -- default the game's "Select" where something happens
    buy = { label = "Buy", hold = true }, -- hold to buy, runs onBuy
    view = "View",
    back = false,
}
```

The same forms as [menu prompts](/shop/menus/prompts): `false`, a label, or
`{ label, enabled, visible, hold }`. Item prompts override their section's, which override the
catalog's, key by key.

- `select` runs
  `onSelect` and a `buy` prompt runs `onBuy` once its hold completes; both may show together.
- `hold` works on `select` (on an item without Buy) and on extra prompts. Buy is always a hold.
- `back = false` (or `{ enabled = false }`) hides (or grays) Back, and Back then does nothing
  there, holding it included. A `back` label replaces "Index" and "Close".
- **Extra prompts** work as in menus: any other name with a `control` shows next to the book's
  prompts and runs `onPrompt` with `event.prompt`.
- Every prompt hides while the book opens and while a page turns.

## Handlers

| Handler | On | Runs when | Extra in `event` |
| --- | --- | --- | --- |
| `onSelect` | item, section, catalog | Select | |
| `onBuy` | item, section, catalog | the Buy hold completes | |
| `onView` | item, section, catalog | View | `shown` (the panel's new state), or `weapon = true` |
| `onPrompt` | item, section, catalog | an extra prompt | `prompt` |
| `onCustomize` | item, section, catalog | a customization menu opens or closes | `open` |
| `onFocus` / `onBlur` | item, section, catalog | focus moves | |
| `onTurn` | section, catalog | a turn ends | `page`, `section` |
| `onOpen` / `onClose` | catalog | opened / closed | `reason` on close |

The item's handler runs, else its section's, else its parent section's, else the catalog's; only one runs. `event` has
`event.catalog` (the handle), `event.section` (the section's id), `event.item` (the item's
handle), `event.data`, `event.page` and `event.context`. Handlers run in their own thread, may
`Wait`, and make the book busy until they return: it takes no other press meanwhile.

To hear these from anywhere in your resource, or from every resource's catalogs, use
[`NativeCatalog.AddEventHandler`](/catalog/reference/events).

The `reason` of `onClose` is one of the [close reasons](/catalog/reference/events#close-reasons).

## The item panel

Next to the book a panel shows for the focused item: its name, description, price,
effect icons or weapon bars. It shows by itself while an item is focused, and View hides or shows
it; the choice stays for later books. `prompts = { view = false }` hides View.

![The item panel with the item's name, effect icons, description and price](/screenshots/catalog/item-panel.webp)

| Key | Panel |
| --- | --- |
| `label` | The name. |
| `description` | The text under it. |
| `price` | The price footer, as for [menus](/shop/menus/details#price). Give every item a price or a `text`. |
| `effects` | The effect icons, as for [menus](/shop/menus/details#effects). |
| `weaponStats` | The weapon bars, as for [menus](/shop/menus/details#weapon-stats). |
| `ammo` | `{ current, max, image }`: an ammo count such as "3 / 10", with its icon. It takes the effect icons' place. |
| `mail` | A text on the mailbox line, such as "1 in the mailbox"; the line shows only with it. |

The panel and [info cards](/shop/features/extras#info-cards) share the screen's spot, so the panel
steps aside while a card shows.

## Read

On item pages the book shows a **Read** prompt. Read opens the
game's translation overlay ([Native Translate](/translate/)'s `catalog` page) with the item's text as plain lines: its brand, its label, its price
and its description, one row per line, up to 22 lines. An item's `read` list replaces the description lines, and
`read = false` hides Read for that item (`prompts = { read = false }` everywhere). Items with an
`advert` have no Read.
