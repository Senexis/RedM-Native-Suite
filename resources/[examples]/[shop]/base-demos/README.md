# Base Demos

A tour of every Native Suite feature, written only against the public API: every scene, row style, details panel, prompt, way to navigate and live update. It also holds the Examples menu that opens the other examples, the catalog example among them.

## Setup

```
ensure native-lib
ensure native-shop
ensure base-demos
```

## The demos

The index has four groups, then the examples, the settings and where Native Suite comes from:

| Group | Demos |
| --- | --- |
| Layout | Scenes, Panels, Row Styles, Tabs |
| Rows | Prompts, Value Rows (with the keyboard), Checks & Results (on the client and from the server, with a menu the server sends), Sale & New, Texts & Formats |
| Menus | Navigation, Steps & Dialogs, Events (after and before), Cards & Toasts |
| Lists & Data | Search, Sort & Filter, Live & Bound, Built Lists (runtime menus, list states, kept rows and counts, presets and a feed) |

Scenes, Panels and the short Row Styles have control rows (toggles, steppers and ranges) for every option. They all write one shared sample, so a price, an effect or a bar set in Panels shows in Scenes too, and the page shows the combined result whatever row has focus. Tall row styles and tiles change in place with their prompts: Option switches the star, Toggle the style's own mark, and left and right step its main value.

## Commands

| Command | What it does |
| --- | --- |
| `/demos` | Opens the demos. Holding the photo mode key until the Shop Demos prompt fills does too. |
| `/demos <menu id>` | Opens any demo menu directly, such as `/demos scene_grid` or `/demos examples`. |
| `/demos card [horse]` | Shows an info card, or the horse card: its speed bar has 6 pips, 1 more from equipment and 1 more of capacity (`speed = { value, equipment, capacity }`). |
| `/demos item [item]` | Prints an item's item database data and shows its pictures; alone, hides them. |
| `/demos pick` | Picks a horse from gameplay: the shop opens on a picker and closes once you pick one. |
| `/demos server` | Opens the Server Menu: a menu the server sends with `NativeShop.OpenFor`, whose handlers run on the server. |
| `/demos disable [reason]` / `/demos enable` | Turns every UI of the suite off (shops, the catalog and the rest), or on again. |
| `/demos help` | Lists these in the F8 console. |

The chat suggests each subcommand.

Settings opens the core's settings menu (`opens = "native-shop:settings"`): General has the player's language, units, hold to close and repeat speed, and Demos is the demos' own settings menu, added with `NativeShop.AddSettings`, which turns on walking, the orbit camera and debug warnings (no command does). Everything is saved between sessions.
