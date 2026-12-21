# Introduction

Native Suite is a RedM resource that gives any other resource the game's own shop UI: the
`shop_menu` app. You describe menus and items in plain Lua, and the
core resource (`native-shop`) does the rest: the databinding, the UI events, the paged list,
prompts, tabs, camera and input.

![A general store menu with a tab bar, priced rows, the focused item's effect icons and description, and the price footer](/screenshots/shop/general-store.webp)

Unlike web-based shop UIs, nothing is drawn by NUI. The menus are the game's own `shop_menu`
UI, with the game's sounds, fonts and controls.

## What you can build

- **Shop menus**: lists of items with prices, descriptions, stats, color palettes, steppers,
  sliders, tabs, search, filter and sort rows and up to seven prompts, on any of 25 scenes (page layouts) the
  game has.
- **Extras**: info cards, feed toasts that open a menu, the onscreen keyboard, short notices and
  keys that open a menu from gameplay.

## Concepts

| Word | Meaning |
| --- | --- |
| **Shop** | The game's shop UI. One can be open at a time on a client. |
| **Menu** | One page of the shop: a title, a subtitle, a scene, a list of items, prompts and optional tabs. |
| **Scene** | The page layout (`"menu"`, `"description"`, `"palette"`, ...). It decides which details can show. |
| **Item** | One entry in a menu's list. Its **style** picks the row template. |
| **Details** | What the scene shows around the list for the focused item: description, price, stats, palette strip and so on. |
| **Prompt** | One of the buttons at the bottom: `select`, `option`, `toggle`, `info`, `adjust`, `modify`, `back`, plus extras of your own. |
| **Handler** | A function of yours the shop calls when the player does something (`onSelect`, `onChange`, ...). |
| **Handle** | A small object in your resource with methods (`menu:Open()`, `item:SetPrice(...)`). |
| **Owner** | The resource that created a menu. Its menus and handlers are removed when it stops. |

## Where to go next

- [Installation](./installation) to get the resource running on your server.
- [Quick Start](./quick-start) for your first menu.
- [API Basics](./basics) for the rules every part of the API follows.
