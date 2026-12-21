# native-satchel

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-satchel` shows the game's own satchel (the inventory a player opens with the satchel
key: category tabs along the top, a grid of items, folders that open into lists, and the
selected item's name, description, effects and value) for any resource. It is a rebuild of
`Senexis/RedM-Native-Satchel` (reference only, as v1 is for the shop) on [native-lib](lib.md), in
v2's style.

The satchel is a view: it shows the items resources give it and tells them what the player did
(used, broke down, dropped, discarded, sent). It never changes an item by itself; the resource
that owns an item decides what an action does and changes the count. An inventory system on the
server sends its items to its own client script, which gives them to the satchel.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Inventories, categories and folders](#inventories-categories-and-folders)
4. [Items](#items)
5. [The item database](#the-item-database)
6. [Prompts and actions](#prompts-and-actions)
7. [Client API](#client-api)
8. [Server API](#server-api)
9. [Config](#config)
10. [Resource layout](#resource-layout)
11. [Testing](#testing)
12. [What carries over from the old resource](#what-carries-over-from-the-old-resource)
13. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua of the server's own resource
dependency "native-satchel"
client_script "@native-satchel/client/api.lua"
```

```lua
-- client: give the satchel the player's items
NativeSatchel.SetItems({
    { id = "bread", count = 3, max = 10, itemDatabase = "CONSUMABLE_BREAD_CHUNK" },
    { id = "letter", count = 1, label = "A Letter from Home", category = "documents", use = "read" },
})

-- react to what the player does with them
NativeSatchel.AddEventHandler("use", function(event)
    if event.item == "bread" then
        TriggerServerEvent("my-inventory:eat", "bread") -- the server checks and sends new counts
    end
end)

-- the server answered: show the new count (0 takes the item out)
RegisterNetEvent("my-inventory:count", function(id, count)
    NativeSatchel.SetCount(id, count)
end)
```

The satchel key opens it (as in the game, a short hold of `INPUT_OPEN_SATCHEL_MENU`), and
`NativeSatchel.Open()` opens it from code.

## The game UI

The UI is the game's `satchel` UI app (flow block `satchel_flow`), read from its UI files
(`satchel_launcher_flow`, `satchel/satchel_menu_flow`, the `satchel/*` screens and widgets) and
the game's own script (`satchel_ui_event_handler`):

- **Entries**: `ingame` (the satchel on its own, with slow motion and the radar) and `shop` (a
  shop's sell screen, no slow motion; the game enables the `HUD_CTX_INSPECT_ITEM` context).
- **Event channel** `SATCHEL_MENU`: `TAB_PAGE_INCREMENT`/`TAB_PAGE_DECREMENT` (a new category;
  the tab index is read back from `Satchel.Selected.CategoryIndex`), `ITEM_FOCUSED` and
  `ITEM_UNFOCUSED` (the row's datastore holds our `uiItemID`/`uiItemType`), `ITEM_SELECTED` with
  the prompt's hash parameter: `USABLE_ITEM` (select), `BREAKABLE_ITEM` (hold select),
  `DROP_ITEM`, `DISCARD_ALL`, `SEND_ALL` (folder lists only) and `FOLDER_ITEM` (open a folder).
- **Lists**: three script data lists the flow streams in with a fixed size, filled by child
  index and sized with `_DATABINDING_SET_TEMPLATED_UI_ITEM_LIST_SIZE`:
  `satchel_category_items` (at most 11 tabs, template `category_item`), `satchel_menu_items`
  (the grid, at most 448, built 112 per frame, templates `inventory_item` and `folder_item`) and
  `satchel_list_items` (an open folder, at most 130, template `list_item`).
- **Datastore** `Satchel`: `FolderEmpty` (the folder page goes back when it is set and empty),
  the prompt fields `PromptSelectLabel/Enabled/Visible`, `PromptHoldSelectLabel/Enabled/Visible`,
  `PromptDropVisibile` (the game's spelling), `PromptDiscardAllLabel/Enabled/Visible`,
  `PromptSendLabel` (a list row's select prompt binds it after `PromptSelectLabel`, and the game
  writes it once, as `SATCHEL_PROMPT_USE`; the satchel keeps it equal to `PromptSelectLabel`),
  `PromptSendAllVisible`; and `Satchel.Selected`: `Name`/`NameAsString`,
  `Description`/`DescriptionAsString`, `PriceLabel` and `Price` (the value panel shows while
  `Price` has text), `Value` (`PAN_ItemValue`'s line, shown while it has text; its
  `TXT_ITEM_PRICE` has `SHOP_TOTAL_VALUE` as its text, but binds `RawText` to `Value` too, so the
  value replaces the title and no field carries it), `Category` (the tab title), `DefaultCategoryIndex`, `CategoryIndex`,
  `CategoryCount`, `IndexDescription` (the "3 of 40" counter), `Tip` (the footer), `Folder` (an
  open folder's title) and `effects` (one int and one `<name>DurationCategory` hash per effect:
  `health`, `stamina`, `deadeye`, the `Core` ones and the horse ones).
- **Rows**: `item` (hash), `uiItemID`, `uiItemType`, `focusable`, `color`, `ItemTXD`,
  `ItemTexture`, `quality` (0 to 3 stars), `overpowered` (the gold tint), `count` and `maxCount`
  (the count turns red); list rows `label`/`label_as_string` and `equipped` (the tick).
- **Texts**: the game's satchel texts (`SATCH` block): `SATCHEL_TITLE`, `SATCHEL_PROMPT_USE`,
  `_EAT`, `_DRINK`, `_EQUIP`, `_OPEN`, `_BREAKDOWN`, `_COOK`, `_DISCARD_ALL`, `READ`, `IB_SEND_ALL`,
  the footer tips `SATCHEL_TIP_UNIQUE`, `_CAPACITY`, `_CAPACITY_FULL`, `_INFINITE`, the value label
  `SHOP_VALUE` and `SHOP_ITEM_VALUE` ("$~1~"), and `ENTRY_COUNTER`. The category titles and
  descriptions are known by hash only (the game's script has no names for them).

## Inventories, categories and folders

An **inventory** is a set of items: `"player"` (the satchel itself) and any other a resource
names (`"horse"`, `"wagon"`, `"stash"`, ...). Each open shows the inventories it asks for,
`{ "player" }` by default, so a saddlebag or a wagon is just `Open({ inventories = { "player",
"horse" } })`. The game hides the tab bar of a satchel with one tab (`CategoryCount` 1), so an
open of one inventory alone shows no tabs: a stash opens with the player's inventory, as the
horse does, which puts its tab after the player's.

A **category** is a tab. It belongs to one inventory and shows its items one of three ways:

| `show` | Shows |
| --- | --- |
| `"recent"` | the inventory's most recently added or changed items, newest first, at most the tab's `maxItems` (16) |
| `"all"` | every item of the inventory (the horse, wagon, send, sell and donations tabs) |
| `nil` | the items whose category is this one, and the folders of this category, plus the items whose `categories` list it (each on its own, outside its folder) |

The config lists the game's own: Recent, Provisions, Remedies, Ingredients, Materials, Kit,
Valuables and Documents for `"player"`, and Horse, Wagon, Donations, Send and Sell for those
inventories, with the game's icons (`satchel_textures`) and texts. `NativeSatchel.AddCategory`
adds more (removed again when the resource stops). The game shows at most 11 tabs; tabs past
that are left out with a warning. A category has `id`, `inventory`, `after` (the id of the tab it follows in its inventory's
tabs; last by default), `show`, `icon` (a
`satchel_textures` texture, as the tab strip only reads that dictionary), `title`,
`description` (the panel's text under the title while no item or folder is focused, as
the game's `satchel_ui_event_handler` writes the tab's title and description for a focused row with
no item), `empty = { label, description }` (shown instead while the tab holds no
item or folder, falling back to the title and `description`), `locked = { label, description }`
(a focused locked slot's texts, with or without items; the title and native-lib's `slots.locked`,
"This slot is locked.", by default), `slots` (the satchel's capacity: free slots show empty, the
rest of the last row locked, as the game draws an upgradeable satchel; a focused empty slot shows
what a row with no item shows, and a locked slot, the library's own, its `locked` texts) and `tags` (item database tags that put an item in it).

A **folder** groups items of one category into one tile that opens into a list (the game's
cooked meat, cigarette cards, letters, ...). The config lists the game's own (the old resource's
list); `NativeSatchel.AddFolder` adds more. A folder has `id`, `category`, `label`, `title` (the
open folder's header; the label when left out), `description`, `image`, `order` and `tags`, plus `count` (the number its tile shows, or
`true` for how many items it holds), `minItems`, `openEnabled`, the extra prompt keys (`extra1`,
`extra2` and their `Hold`, `Enabled` and `Visible`, as an item's) and `tip` (the footer while its
tile is focused; `SATCHEL_TIP_INFINITE` with the items it holds when left out, so the footer is
never empty under its divider). A folder shows as a tile once
it holds `minItems` items (2); with fewer, its items show on their own, unless an item is
`folderOnly`. An open folder whose last item leaves (a count of 0, moved, sent) goes back to the
grid: the satchel sets `Satchel.FolderEmpty` and asks the app for `satchel_menu_flow`'s
`check_folder_empty_flag` link, which goes back to `root_menu` while the flag is set, and shows
the grid row at the folder tile's place. `GetCategoryHandle` and `GetFolderHandle` also take the game's own tabs and folders:
the resource then holds them until it removes them or stops, and the game's come back.

## Items

Items are owned by the resource that gave them; ids are the resource's own and only need to be
unique in that resource and inventory. Every key but `id` and `count` is optional.

| Key | Is |
| --- | --- |
| `id` | the item's id (string or number) |
| `count` | how many the player has; 0 hides it |
| `max` | the most the player can carry: the footer tip says "3 of 10" (full at the max), and `maxCount = true` shows the count red |
| `itemDatabase` | the game's item name (`"CONSUMABLE_BREAD_CHUNK"`), which fills every key below it can (see [The item database](#the-item-database)) |
| `category`, `folder`, `folderOnly` | where it shows; without a category (or one from the item database) it goes in `"provisions"` |
| `categories` | more tabs it shows in, by id: a Favorites tab, say; there it shows on its own, outside its folder |
| `label`, `description` | texts: strings, `NativeSatchel.GetGameText(key)`, or translated texts |
| `image` | `{ dict, texture }`; without one, an item's tile shows its folder's image (a `folderOnly` key shown on its own in a listed tab or the stash) |
| `quality` | 0 to 3 stars |
| `special` | the gold tint of overpowered and legendary items |
| `effects` | the effect icons, as the shop's items take them: `health = 2` or `health = { level = 2, duration = 3 }`, for `health`, `stamina`, `deadeye`, `healthCore`, `staminaCore`, `deadeyeCore`, `healthHorse`, `staminaHorse`, `healthCoreHorse`, `staminaCoreHorse` |
| `value`, `valueLabel` | the value panel: a number (dollars, shown as the game's "$1.50") or a text, under "Value" or `valueLabel`; shown in shop mode unless `valueVisible` says otherwise |
| `totalValue` | the "Total value" line under the value panel (`Selected.Value`): dollars or a text, shown with the value panel |
| `selectionValue`, `selectionLabel` | `SelectedItems.Value` and `SelectedItems.label`: a second line under `totalValue`, as raw text; the label defaults to the game's `SHOP_TOTAL_VALUE`. Nothing in the game writes `SelectedItems`; native-satchel adds the container |
| `tip` | the footer, in place of the count tip |
| `use`, `hold`, `drop`, `discard`, `send`, `extra1`, `extra2` | the prompts (see [Prompts and actions](#prompts-and-actions)) |
| `equipped` | the tick on its row in a folder |
| `disabled` | shown, but can't be focused |
| `order` | sort order in its tab or folder, lower first; equal ones keep the order they were given in |

A key set to `false` stops the item database from filling it.

## The item database

`native-shop` already reads an item's data from the game's item database for its `itemDatabase`
key, and the satchel needs the same reads, so they move to the library as
`NativeLib.ItemDatabase` (the suite's rule: code moves to the library once two resources need it):

- `ItemDatabase.Lookup(item)` reads, once per item and cached: the label and description (the
  game shop's fallbacks), the alternative name and description, brand, labels, category, textures
  and image, catalog texts, effects (in the shop's shape), weapon stats, tags, warmth and price.
- `ItemDatabase.HasTag(info, tag)` checks an item's tags.

The shop's own parts (filling a menu item, catalog pictures, debug dumps) stay in `native-shop`.
For a satchel item, the satchel fills:

| Key | From |
| --- | --- |
| `label`, `description` | the item's texts; its alternative name and description |
| `image` | its inventory icon |
| `effects` | its effects |
| `quality` | its quality flags: 3 for legendary or perfect, 2 for high, 1 for poor |
| `special` | overpowered, or tagged legendary |
| `category` | its `CI_TAG_CATEGORY_*` tag, through the categories' `tags`; the item's own `category` (or `false`) wins |
| `folder` | its `CI_TAG_FOLDER_*` tag, through the folders' `tags`; the item's own `folder` (or `false`) wins |
| `use` | consumables as the game's script picks the prompt: drink and eat tags, horse items "use", watches "equip", documents "read" |
| `hold` | `"breakdown"` for `CI_TAG_ITEM_CAN_BREAKDOWN`, `"cook"` for raw meat and fish |
| `drop`, `discard` | `true` unless tagged `CI_TAG_ITEM_CANNOT_DISCARD`; the item's own keys win |

## Prompts and actions

| Key | Prompt | Values | Control (PC key) | Event |
| --- | --- | --- | --- | --- |
| `use` | select (`fwuiInputMessageAccept`) | `"use"`, `"eat"`, `"drink"`, `"read"`, `"equip"`, or a text of its own | `INPUT_GAME_MENU_ACCEPT` (Enter) | `use` |
| `hold` | hold select (`fwuiInputMessageAcceptHold`) | `"breakdown"`, `"cook"`, or a text of its own | `INPUT_GAME_MENU_ACCEPT`, held | `hold` |
| `drop` | drop (`uiInputMessageSatchelDiscard`) | `true` | `INPUT_GAME_MENU_OPTION` (Space) | `drop` |
| `discard` | discard all (`fwuiInputMessageToggleHold`) | `true`, or a text of its own | `INPUT_GAME_MENU_EXTRA_OPTION` (F) | `discard` |
| `send` | send all (folder lists, `fwuiInputMessageToggleHold`) | `true` | `INPUT_GAME_MENU_EXTRA_OPTION` (F) | `send` |
| `extra1` | extra prompt (script prompt) | a text | `INPUT_GAME_MENU_TAB_LEFT_SECONDARY` (Z / LT) | `extra1` |
| `extra2` | extra prompt (script prompt) | a text | `INPUT_GAME_MENU_TAB_RIGHT_SECONDARY` (X / RT) | `extra2` |

State keys: `useEnabled`, `holdEnabled`, `discardEnabled`, `extra1Enabled`, `extra2Enabled` (`false`
grays it out), `useVisible`, `holdVisible`, `discardVisible`, `extra1Visible`, `extra2Visible`
(shown while enabled by default), `extra1Hold`, `extra2Hold` (a hold).

The game draws only one of select and hold select at a time: an item with both shows the hold.
Folders show the game's "Open" prompt, which a folder's `openEnabled = false` grays out. Each
item prompt is an item key.

The game's satchel binds no UI prompt to the two extra keys, so the extra prompts are script
prompts (`NativeLib.ExtraPrompts`, type 0, as the shop's and the catalog's) on fixed controls. A
prompt draws only on a control the active control context reaches. In `settings.meta`, neither
`Satchel` nor `SatchelFolder` lists `INPUT_GAME_MENU_TAB_LEFT_SECONDARY` or `_RIGHT_SECONDARY`,
and neither has `DisallowedActions`; `OnFoot`, `OnMount` and `InVehicle` list both. In game the
two draw in `Satchel` while `INPUT_GAME_MENU_LS` (in none of those) doesn't, so the context under
the satchel's reaches them, on keyboard and pad (LT / RT; the tab bar is LB / RB). In
`SatchelFolder` (an open folder's list) only `_LEFT_SECONDARY` (Z / LT) draws: in game (846285d1,
trace and debug on) a prompt on `_RIGHT_SECONDARY` is made but never drawn there, press or hold,
while one on Z draws and fires, holds included. So in a folder's list an item's `extra2` shows on
Z when the item has no `extra1` (its event stays `extra2`), and is left out with a debug warning
when it has. The other keys the satchel reaches are taken (Space, F, Enter) or unsuitable (Tab,
the mouse). The extras show on focused items, in the grid and in a folder's list, and on a focused
folder tile from the folder's own `extra1` / `extra2` keys (not the open's `prompts`); a press
raises `extra1` or `extra2` for the item's owner, or for a folder `{ folder, inventory }` for the
folder's owner (every resource for the game's folders). On a focused folder tile both draw and
fire, Z / LT and X / RT, next to the game's Open (in game on a0bfe16c, keyboard,
`/satchel_example foldertest`): the X / RT limit holds only inside an open folder's list.

The game plays no sound for a script prompt, so a press plays `AFFIRM_ACCEPT` in
`HUD_SATCHEL_SOUNDSET`, the sound the satchel's list items play when selected
(`Widgets/satchel/list_item`: `uiSoundTriggerBehavior` on `uiSelectableSelected`). The game's
own prompts sound through the UI app. A grayed out extra never completes, so it plays nothing.

An open's `prompts` option gives every item of an inventory prompt keys for that open:
inventory to item prompt keys (any key above), checked as an item's are. An item's own key wins
(`false` included); the open's win over the item database's. A stash's Take and Store are the
stash's and the player's `extra1`; the example moves the items. The example's Favorite and
Unfavorite are each player item's own `extra2`, a hold (`extra1` while Take and Store are on `extra2`),
with its `categories` listing the Favorites tab.

Every action raises an event for the item's owner; the satchel changes nothing itself.

## Client API

`@native-satchel/client/api.lua` defines `NativeSatchel` in the resource that loads it. Item
definitions are copied into `native-satchel`; handlers stay in the resource, which
`native-satchel` calls through its dispatcher (`NativeLib.Consumers`). When `native-satchel`
restarts, each resource gives it its items, categories, folders and listeners again.

| Call | Does |
| --- | --- |
| `NativeSatchel.SetItems(items, inventory?)` | replaces this resource's items in an inventory (`"player"` by default) |
| `NativeSatchel.AddItem(item, inventory?)` | adds an item, or replaces this resource's item with the same id; returns the item's handle |
| `NativeSatchel.GetItemHandle(id, inventory?)` | the item's handle: `item:Set(key, value)`, `item:Set(table)`, `item:Set<Key>(value)`, `item:Update(table)`, `item:Get(key)`, `item:Get<Key>()`, `item:ChangeCount(by)`, `item:Remove()` (U12) |
| `NativeSatchel.UpdateItem(id, patch, inventory?)` | changes keys; `NativeSatchel.unset` clears one |
| `NativeSatchel.SetCount(id, count, inventory?)` | sets the count; 0 hides the item |
| `NativeSatchel.ChangeCount(id, by, inventory?)` | adds to the count (never below 0), returns the new count |
| `NativeSatchel.RemoveItem(id, inventory?)` | takes the item out |
| `NativeSatchel.GetItem(id, inventory?)`, `GetItems(inventory?)` | copies of this resource's items |
| `NativeSatchel.ClearItems(inventory?)` | takes out this resource's items, of one inventory or all |
| `NativeSatchel.AddCategory(definition)`, `UpdateCategory(id, patch)`, `RemoveCategory(id)`, `GetCategoryHandle(id)` | a tab of this resource's; Add returns its handle, with the same forms as an item's |
| `NativeSatchel.AddFolder(definition)`, `UpdateFolder(id, patch)`, `RemoveFolder(id)`, `GetFolderHandle(id)` | a folder of this resource's; Add returns its handle, with the same forms as an item's |
| `NativeSatchel.Open(options?)` | opens it, from a thread: `inventories`, `category` (the tab to open on), `mode` (`"shop"` for a shop's sell screen), `title`, `interrupts`, `prompts` (item prompt keys by inventory); returns ok and a reason (`"open"`, `"disabled"`, `"empty"`, `"canceled"`, `"busy"` or an interrupt's name) |
| `NativeSatchel.Close()`, `IsOpen()` | |
| `NativeSatchel.AddEventHandler(name, handler, options?)` | listens; returns a function that stops listening |
| `NativeSatchel.GetGameText(key)` | a game text by key (or hash, for the texts known only by hash) |
| `NativeSatchel.SetDebug(on)` | as the `native_satchel_debug` convar |

Changes show at once while the satchel is open: a changed count rewrites its row, anything else
rebuilds the tab.

**Events**, after they happen, for the item's owner (and every resource with
`allResources = true`); `open` also has a `"before"` phase that can cancel it:

| Event | Fields |
| --- | --- |
| `open` | `inventories`, `category`, `mode` |
| `close` | `reason`: `"back"` (the player closed it), `"script"`, `"interrupt"`, `"disabled"`, `"stopped"` |
| `category` | `category`, `inventory` |
| `focus` | `item` or `folder`, `inventory` |
| `folder` | `folder` (opened), `inventory` |
| `use`, `hold`, `drop`, `discard`, `send` | `item`, `inventory`, `count`, `prompt` (the `use` or `hold` kind, such as `"eat"`; `"custom"` for a text of the item's own) |
| `extra1`, `extra2` | `item`, `inventory`, `count` |

`item` is this resource's id for its own items, `{ resource, id }` for another's.

## Server API

`@native-satchel/server/api.lua`: `NativeSatchel.OpenFor(player, options?)` and
`NativeSatchel.CloseFor(player)`, as `native-shop` and `native-abilities` have; they send the
client the `native-satchel:open` and `native-satchel:close` net events, so `native-satchel` has no
server script. The items stay on the client side; a server sends them to its own client script.

## Config

`native-satchel/config.lua` lists the satchel's settings, and the library settings it changes:

| Setting | Default | Does |
| --- | --- | --- |
| `openControl`, `openHoldMs` | `"INPUT_OPEN_SATCHEL_MENU"`, 250 | the key that opens it and how long it is held; `false` for no key |
| `blockControls` | `true` | keeps the controls the game's satchel blocks from acting while it is open |
| `library` | | The library settings the satchel changes: the `"menu"` interrupts preset with damage and combat off and melee, vehicles, horse care (opening only) and the cinematic camera on, following the game's satchel |

## Resource layout

```
native-satchel/
  fxmanifest.lua
  config.lua
  client/
    api.lua         -- NativeSatchel for other resources
    layout.lua      -- the game's own tabs and folders
    store.lua       -- items, categories, folders, by owner and inventory
    fill.lua        -- the item database's keys
    view.lua        -- what a tab and a folder show, in order, with empty and locked slots
    render.lua      -- the datastore and the three lists
    satchel.lua     -- opening, closing, the UI events, the open key
    bridge.lua      -- the exports api.lua calls, the server's open and close
  server/
    api.lua         -- OpenFor, CloseFor (loaded by other resources)
[examples]/example-satchel/   -- a player inventory with every kind of item, /satchel_example
```

## Testing

`tests/native-satchel/` and `tests/example-satchel/` run `native-satchel` and `example-satchel`
against the mock with the real library, and check what each open writes, the tabs, folders,
slots, prompts and events. In game: tested, see [in-game-results.md](../notes/in-game-results.md).

## In-game answers

Round 1 (SA1-SA50, 2026-10-29): opening by the key's short hold (once, no second satchel), the
tabs and their titles, Recent, folders and their lists, the item panel and its preview, eating,
drinking, cooking, dropping, discarding, sending, the counter ("1 of 18" at the bottom right below
the list), the horse, the stash with locked slots, shop mode and the interrupts all work. The
game's categories decide where an item shows: whiskey is a remedy, prime beef an ingredient.
Changes after it:

- Restarting example-satchel while it was open crashed in `_DATABINDING_ADD_DATA_INT` (SA7).
  The satchel's tabs changed under it; it now looks for the streamed lists again and fills them
  all once they are there, with a trace.
- That didn't fix it (SA51): the restart still failed in `_DATABINDING_ADD_DATA_INT`, and switching
  tabs a minute later crashed the game. The game's own satchel script fills the streamed rows with
  `_DATABINDING_WRITE_DATA_SCRIPT_VARIABLES` and never adds fields to them, while the satchel
  added every field of every row again on each redraw. Rows now go through
  `NativeLib.Bind.CreateRowWriter`: each field is added once and its entry written in place after
  (`_DATABINDING_WRITE_DATA_*`). A redraw that fails anyway closes the satchel with reason
  `script` instead of leaving it half drawn.
- Round 2 (SA51-SA61, 2026-10-29): quality stars (the legendary beaver pelt shows 3), Break Down,
  the pictures, the coin's focus, the tab order and the notice on opening ("You cannot use this in
  deep water") work. 1000 row rewrites and 300 full redraws in a row no longer crash (SA60, SA61;
  the probe is removed). Restarting the example still failed in `_DATABINDING_ADD_DATA_INT`, but
  now closes the satchel, and it opens again fine (SA59). The rows now keep their fields when the
  lists are looked for again after the tabs change (they were added again then), and a field
  that can't be added names itself, its row and its list in the error.
- Walking into deep water closed the satchel without a notice (SA58): the app session closed it
  as `"interrupt"` and the notice needs the interrupt's own reason, which `onFinish` now gets.
- Round 3 (SA62-SA64, 2026-10-29): reopening after the restart works (SA63). The restart still
  closes it with the raw `_DATABINDING_ADD_DATA_INT` error, so the failing add isn't a row field
  (SA62): `NativeLib.Bind.Set` now names the field it couldn't add too. Deep water still closed
  it without a notice (SA64): the game closes the satchel's app itself, before the interrupt reads
  the water, so the session saw it as `"back"`. An app the game closes is now checked against the
  interrupts once, and their reason is passed on.
- Round 4 (SA65-SA66, 2026-10-29): the deep water notice shows (SA66). The restart failed adding
  `Satchel.Selected.CategoryCount` again (SA65). The game's satchel script adds each of the
  datastore's fields once and writes its entry after (`_DATABINDING_WRITE_DATA_INT`); every
  datastore field now goes the same way, as the rows already do.
- Round 5 (SA67, 2026-10-29): the restart still failed the same way. Senexis's call: the
  satchel no longer draws itself again when a resource that gave it items, tabs or folders stops,
  it closes at once with reason `"stopped"`, and opens again fine after.
- A carcass and a pelt showed no stars (SA14): their quality is an item database tag
  (`CI_TAG_ITEM_QUALITY_*`), read after the inventory flags. Legendary and perfect show 3 stars,
  high 2, poor 1.
- Flight feathers can't be broken down (SA22); the example adds a squirrel carcass, which can.
  The gold necklace can be discarded (SA23): the item database doesn't forbid it.
- The letter's and lockpick's pictures were wrong (SA34, SA36): the game's are `generic_note` and
  `consumable_lock_breaker` in `inventory_items`.
- Flipping the coin moved the focus to the first slot (SA35): any change rewrote every row. A
  change to a key that doesn't move an item (only `count`, `itemDatabase`, `category`, `folder`,
  `folderOnly`, `order` and `image` do) now rewrites its row and panel only.
- The example's Quest tab came after the Horse tab (SA39): an inventory's tabs now stay together.
- The satchel didn't say why it didn't open or closed (SA47, SA48): it now posts the suite's
  interrupt notice at the top left (open question 2).

## What carries over from the old resource

Kept, as the game needs it: the datastore names and lists, the list sizes, the prompt hash
parameters, the item database reads (now the library's), the effect field names, the open key's
short hold, the game's category and folder lists.

Changed:

- One API (`NativeSatchel.*`, as every suite resource has) instead of `native_satchel:*` events
  and exports; actions are events with the item's owner, not global events anyone can fake.
- Items belong to a resource; two resources can fill the same inventory without replacing each
  other's items.
- Inventories are picked per open (`inventories`) instead of global activate/deactivate calls.
- `catalog` is `itemDatabase` (as in the shop); `maxCount` is `max`; `priority` (higher first) is
  `order` (lower first); `enabled = false` is `disabled`; the many `*Hash` keys are game texts;
  the `usable`/`edible`/`drinkable`/`readable`/`breakable`/`cookable` flags are the `use` and
  `hold` keys.
- The validator (a strict schema with proxies) is gone: unknown keys warn once in debug mode, wrong
  types are left out with a warning, as the shop's items do.
- The suite's interrupts keep it from opening and close it.
- The value panel's text uses the game's own value text and money format.
- `move_item` is gone: a resource changes the counts of both inventories.

## Open questions

1. Does the game itself open the satchel app from the satchel key in RedM? Answered (SA2): it
   opens once, from the resource's key watch.
2. Should a refused open tell the player? Answered (SA47, SA48): yes, with the interrupt notice.
3. `SelectedItems.Value`/`label` (a total under the value panel, the game's sell screen) isn't
   used yet. Worth a `total` open option for shop mode?
