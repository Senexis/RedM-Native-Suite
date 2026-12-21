# Installation

`native-documents` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-documents` in your resources folder and start them, in that order,
before anything that opens a document:

```
ensure native-lib
ensure native-documents
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-documents` lines.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-documents"
client_script "@native-documents/client/api.lua"
```

It defines `NativeDocuments` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-documents`, which puts each document in the player's hands. It also needs `native-translate`, for Read:

```
ensure native-lib
ensure native-documents
ensure native-translate
ensure example-documents
```

| Command | What it does |
| --- | --- |
| `/documents_example` | Takes the journal out on its take page: the key icon, twelve gang take rows with their running totals, a sketch on the right page; Extra Option shows the bank debt page. |
| `/documents_example pages` | Takes out a journal of three pages to turn: the take page, the bank debt page and two sketches. |
| `/documents_example newspaper [paper] [edition]` | Takes out The New Hanover Gazette's first edition with two dynamic articles and a fishing article, or the paper (`bl`, `nh` or `sd`) and edition (1 to 14) you name. |
| `/documents_example takes` | Takes the journal out and adds to every gang take total every 2 seconds. |
| `/documents_example editions` | Takes the newspaper out and turns to the next edition every 2 seconds. |
| `/documents_example prop` | Holds the newspaper without reading it (Back does nothing) for 10 seconds. |
| `/documents_example read` | Holds a newspaper the player can flip and read: Read opens a `native-translate` overlay on the articles of the side up. |
| `/documents_example poster [kind]` | Spawns a poster prop in front of the player and draws each kind of wanted poster on it in turn, or the one you name. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

Timings and interrupts are set in `native-documents/config.lua`. See
[Configuration](/documents/reference/configuration) for every setting.
