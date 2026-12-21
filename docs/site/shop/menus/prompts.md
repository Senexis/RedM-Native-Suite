# Prompts & Handlers

## Prompts

The shop has seven prompts of its own at the bottom, and three key prompts the core draws next to
them on keys the seven leave free.

| Prompt | Keyboard / pad | Control | Runs |
| --- | --- | --- | --- |
| `select` | Enter / A | `INPUT_GAME_MENU_ACCEPT` | `onSelect` |
| `option` | Space / X | `INPUT_GAME_MENU_OPTION` | `onOption` |
| `toggle` | F / Y | `INPUT_GAME_MENU_EXTRA_OPTION` | `onToggle` |
| `info` | Tab / RS | `INPUT_GAME_MENU_RS` | `onInfo` |
| `adjust` | Left, Right / D-pad | `INPUT_GAME_MENU_LEFT`, `_RIGHT` | `onAdjust` |
| `modify` | Q, E / LB, RB | `INPUT_GAME_MENU_TAB_LEFT`, `_RIGHT` | `onModify` |
| `back` | Esc, Backspace / B | `INPUT_GAME_MENU_CANCEL` | |
| `secondaryLeft` | Z / LT | `INPUT_GAME_MENU_TAB_LEFT_SECONDARY` | `onPrompt` |
| `secondaryRight` | X / RT | `INPUT_GAME_MENU_TAB_RIGHT_SECONDARY` | `onPrompt` |
| `stick` | Left Ctrl / LS (L3) | `INPUT_GAME_MENU_LS` | `onPrompt` |

The game draws the key a prompt is on, as the player has it bound. `stick` draws only while the
player stands still: not on a menu with `allowWalking`.

```lua
prompts = {
    select = "Buy",                                -- a label: shown and enabled
    option = { label = "Sell", hold = true },      -- hold to confirm
    toggle = { label = "Equip", enabled = false }, -- grayed out, does nothing
    info = false,                                  -- hidden
    modify = "Rotate",
    adjust = "Color",
    back = "Leave",
    secondaryLeft = "Zoom Out",                    -- a key prompt: runs onPrompt
}
```

- A prompt is `false` (hidden), a label, or `{ label, enabled = true, reason, visible = true,
  hold = false, permission, cooldown, busy }`. With `permission`, the prompt grays out while that
  [permission](./permissions) is denied, and the row's tooltip says why. A grayed prompt's
  `reason` is the row's tooltip, in red; see [Checks & Results](./results).
- `cooldown` (milliseconds) grays the prompt out on a row for that long after it was used there,
  with a countdown as the row's tooltip; see [Cooldowns](./results#cooldowns).
- `busy` says what a press of this prompt makes busy while its handler runs, over the row's and
  the menu's: `"menu"`, `"item"`, `false` or `{ scope, text, cancel, spinner, showDelayMs }`; see [Busy](./busy).
- A menu's `prompts` apply to every item; an item's `prompts` override them key by key while it is
  focused.
- By default `select` shows the game's "Select" only where Select does something (an `onSelect`,
  `opens` or `menu`), or "Type" on a range or long options row where it is free (see
  [Typing a value](./values#typing-a-value)). `back` shows "Back", or "Exit" on the first menu.
  `adjust` shows on items with options, a palette, a slider, a quantity or an `onAdjust`.
  `toggle` shows "Use Gold" or "Use Cash" on a price that [converts to gold](./details#gold).
  The others stay hidden until given a label.
- Back works only while its prompt shows and is enabled, so `back = false` lets a menu offer its
  own way out (`onSelect = NativeShop.GoBack` on a row). Holding Back still closes the shop unless
  the shop or the menu turns `holdToClose` off; the player's own Hold to Close Off doesn't count
  there, so a menu without Back always has a way out. A menu with `holdToClose = false` and no Back
  must offer its own.
- `hold` works on `select`, `option`, `toggle` and the key prompts. A held prompt runs the same
  handler once the hold completes. Select is held by itself on a [costly price](./details#buying-is-held).
- `modify` cannot work on scenes with tabs, because the tabs use the same buttons; it is hidden
  there.

### Key prompts

`secondaryLeft`, `secondaryRight` and `stick` take the same values as the seven, plus `order`,
and stay hidden until given a label. Using one plays the game's shop `SELECT` sound
(`HUD_SHOP_SOUNDSET`), then runs the item's
`onPrompt`, else the menu's, with `event.prompt` set to its name, and sends the `prompt` event.

```lua
prompts = {
    secondaryLeft = "Zoom Out",
    secondaryRight = "Zoom In",
    stick = { label = "Offers & Rewards", hold = true },
},
onPrompt = function(event)
    if event.prompt == "secondaryRight" then
        zoomIn()
    end
end,
```

- A key prompt is `false`, a label, or `{ label, enabled = true, reason, visible = true,
  hold = false, order = 0, permission, cooldown, busy }`; its control is fixed, so it takes no
  `control`.
- Key and extra prompts show after the seven, in `order` (lower first), then by name.
- A grayed out prompt does nothing and plays no sound; while the menu or row is busy a press does
  nothing either.
- While the player can walk (`allowWalking`), only `secondaryLeft` and `secondaryRight` draw;
  debug mode warns about any other key or extra prompt on such a menu. None show while the player
  types on the keyboard.
- Two more keys draw no script prompt over the shop:
  `INPUT_SHOP_CHANGE_CURRENCY` (Use Gold) and `INPUT_INSPECT_ZOOM` (the wardrobe's View). The
  mouse wheel draws in both modes, but it scrolls a long list, so it is no key prompt.

### Extra prompts

Any other name in `prompts` is an extra prompt on a control you give, such as
`whistle = { label = "Whistle", control = "INPUT_WHISTLE" }`.

- An extra prompt is `false`, a label, or a key prompt's table with `control`. `control` is
  needed where the extra is first given; an item that gives only a label or `enabled` keeps its
  menu's control, so `prompts = { whistle = false }` on one item hides the menu's extra there.
- It plays `SELECT` and runs `onPrompt` as a key prompt does.

::: warning Use the key prompts first
While the shop is open, the game draws a prompt only on a key the shop's controls reach; the key
prompts are on such keys. An extra on one of the seven's controls fights the shop for that button,
and one on a control the shop's controls leave out may not show at all. `INPUT_WHISTLE` (H) and
`INPUT_RELOAD` (R) draw only while the player can walk, on keyboard only, and still whistle and
reload when pressed.
:::

## Handlers

| Handler | On | Runs when | Extra in `event` |
| --- | --- | --- | --- |
| `onSelect` | item, menu | Select is used, except on a toggle or input row, where Select changes the value | `value` on a palette row: its chosen swatch |
| `onOption` | item, menu | Option is used | |
| `onToggle` | item, menu | Toggle is used | |
| `onInfo` | item, menu | Info is used | |
| `onModify` | item, menu | Modify is used | `direction` (-1 or 1) |
| `onAdjust` | item, menu | left or right on the row | `direction` (-1 or 1) |
| `onChange` | item, menu | an option, range, toggle, input, palette, slider, quantity or view changes (see [Value Rows](./values)) | `value`, `previous`, `option` or `text`; for views `group` and `view` |
| `onPrompt` | item, menu | a key or extra prompt is used | `prompt` |
| `onFocus` / `onBlur` | item, menu | the item gets or loses focus | |
| `onEnter` / `onLeave` | menu | the menu is shown or left | `from` / `to` |
| `onTab` | menu | the tab changes | `tab`, `previous` |
| `onSearch` | menu | the menu's [search](./search) changes | `search` |
| `onFilter` | menu | the menu's [filter](./filter) changes | `filter` |
| `onSort` | menu | the menu's [sort](./sort) changes | `sort` |
| `onTick` | menu | every `tickInterval` ms (default 1000, 0 for every frame) while the menu shows | `tick` (1, 2, ... since entered) |

- The item's handler runs first; the menu's runs when the item has none. `opens` and `menu` act
  on Select only when the item has no `onSelect`.
- Every handler gets one table, `event`: `event.menu`, `event.item` (nil for lazy items),
  `event.index` (the position in the list), `event.data` (the item's `data`), `event.context`
  (from `Open` or `GoTo`), `event.search` (what the menu is [searched](./search) by),
  `event.filter` (what it is [filtered](./filter) by), `event.sort` (what it is
  [sorted](./sort) by), `event.value` on a [value row](./values), `event.currency` and
  `event.amount` on a [priced](./details#price) row (what the player pays, quantity and
  [gold](./details#gold) included), plus the extras above.
- Handlers run in their own thread in your resource and may `Wait`. See
  [API Basics](/shop/guide/basics#handlers-run-in-your-resource).
- A handler of a row can return `ok` and a text to show what it did on the row: `return false,
  "Not enough money"` in red, `return true, "Bought"` as is. One that raises an error says so on
  its row. See [Checks & Results](./results).
- A row's `serverAction` is a Select handler the core writes for you (on a [value row](./values),
  an `onChange`): it calls a server callback and shows its answer. When the call fails or
  gets no answer, the prompt that made it reads Retry and runs it again. See [Server Actions](./server-actions).

### Timers

Use `onTick` for anything that updates a menu over time: a clock, a countdown. For rows that
follow your data or game state, [bound keys](./bound) and polls update only what changed.

`onTick` runs only while its menu is the one on screen, every `tickInterval` ms (0 to 3600000).
A tick whose handler is still running (it may `Wait`) is skipped rather than stacked.

## Busy while a handler runs

From a prompt press until its handler returns, the menu is busy: every prompt hides, nothing takes input and the busyspinner shows
"Processing". The `busy` key makes only the pressed row busy instead, or nothing, and a busy can
show progress and be canceled. See [Busy](./busy).
