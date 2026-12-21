# Installation

`native-catalog` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib`, `native-translate` (which Read shows its text in) and `native-catalog` in your
resources folder and start them, in that order, before anything that makes a catalog. `native-shop` is only needed for items that open or
customize with shop menus; start it before `native-catalog` when you use it:

```
ensure native-lib
ensure native-shop
ensure native-translate
ensure native-catalog
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib`, `native-shop`, `native-translate` and `native-catalog` lines.

Nothing shows until a resource opens a catalog.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-catalog"
client_script "@native-catalog/client/api.lua"
```

It defines `NativeCatalog` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-catalog`, a catalog with every page layout and kind of stamp,
whose items open and customize with shop menus:

```
ensure native-lib
ensure native-shop
ensure native-translate
ensure native-catalog
ensure example-catalog
```

| Command | What it does |
| --- | --- |
| `/catalog_example [section]` | Opens the catalog in the hand, at a section when given. |
| `/catalog_example counter [section]` | Lays the catalog on a counter in front of you. |
| `/catalog_example shopkeeper [section]` | Opens the book of the nearest shopkeeper in the game's catalog scenario; one is stood in front of you when none is near. |

With `base-demos` started too, the Catalog row in the demos' Examples menu opens the same three
ways.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The book's timings, its counter camera and its interrupts are set in `native-catalog/config.lua`.
See [Configuration](/catalog/reference/configuration) for every setting.
