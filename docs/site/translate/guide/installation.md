# Installation

`native-translate` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-translate` in your resources folder and start them, in that order,
before anything that opens a page. [Native Catalog](/catalog/) needs it for Read, so start it
before `native-catalog`:

```
ensure native-lib
ensure native-translate
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-translate` lines.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-translate"
client_script "@native-translate/client/api.lua"
```

It defines `NativeTranslate` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-translate`, a page in each layout:

```
ensure native-lib
ensure native-translate
ensure example-translate
```

| Command | What it does |
| --- | --- |
| `/translate_example` | Opens a letter: a heading, body rows, a struck-through line and a centered sign-off. |
| `/translate_example catalog` | Opens a catalog item's page. |
| `/translate_example journal` | Opens a journal page. |
| `/translate_example newspaper` | Opens a newspaper article. |
| `/translate_example update` | Opens the letter and changes it 3 seconds later. |
| `/translate_example minigame [deck]` | Opens the poker hands, drawn from card set 1 or the set you name (1 to 9, or a texture dictionary). |
| `/translate_example decks` | Opens the poker hands and changes the card set every 2 seconds, from 1 to 9. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The overlay's HUD context, timings and interrupts are set in `native-translate/config.lua`. See
[Configuration](/translate/reference/configuration) for every setting.
