# Installation

`native-abilities` comes in every
[release](https://github.com/Senexis/RedM-Native-Suite/releases) of the suite. See
[Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-abilities` in your resources folder and start them, in that order:

```
ensure native-lib
ensure native-abilities
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-abilities` lines.

On its own it shows the game's cards with their prices, none owned, and the game's own Abilities
page (from its wheel or pause menu) opens on them. Buying and equipping do nothing until a
resource [answers the events](/abilities/cards/actions).

## Using it from your resource

```lua
-- fxmanifest.lua
dependency "native-abilities"
client_script "@native-abilities/client/api.lua"
server_script "@native-abilities/server/api.lua" -- only for OpenFor and CloseFor
```

The client API defines `NativeAbilities` on your clients, where the cards and slots are set. See
[Quick Start](./quick-start).

## Trying the example

The examples zip has `example-abilities`: ranks, prices and XP decided on
its server, each player's cards and loadout saved in its KVP, a wallet kept in memory, and two
commands to try everything.

| Command | Does |
| --- | --- |
| `/abilities` | Opens the abilities page. |
| `/abilities view <id>` | Opens another player's loadout to look at. |
| `/abilities_admin rank <n>` | Sets your rank (slots unlock at 10, 20 and 40). |
| `/abilities_admin xp <n> [card]` | Adds XP to a card, or to every equipped card. |
| `/abilities_admin money <cash> [gold]` | Sets your wallet. |
| `/abilities_admin give <card> [tier]`, `take <card>`, `tier <card> <n>` | Changes your cards. |
| `/abilities_admin free`, `gold`, `cash` | Makes every card free, priced in gold, or priced in cash again. |
| `/abilities_admin show` | Prints your rank, wallet and cards. |

Add `@<player id>` to any admin subcommand to target another player. Allow the admin command with
`add_ace group.admin command.abilities_admin allow`.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The client's settings (the launcher entry and which interrupts close the page) are in
`native-abilities/config.lua`. See [Configuration](/abilities/reference/configuration).
