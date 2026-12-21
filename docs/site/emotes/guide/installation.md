# Installation

`native-emotes` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-emotes` in your resources folder and start them, in that order,
before anything that adds emotes:

```
ensure native-lib
ensure native-emotes
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-emotes` lines.

The wheel opens on the game's own emote control, with no command. It stays empty until a
resource adds emotes, and plays nothing until a resource plays what the player uses.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-emotes"
client_script "@native-emotes/client/api.lua"
```

It defines `NativeEmotes` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-emotes`: every Red Dead Online kit emote in its slot (118 of
them) and one emote of its own. It plays what the player uses, hands each slot's kit emote to the
game's slot buttons, keeps favorites, makes the people around answer, spins guns, and opens a
Manage menu. Its Manage menu is a shop menu, so it needs
`native-shop` too:

```
ensure native-lib
ensure native-shop
ensure native-emotes
ensure example-emotes
```

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

What opens the wheel and which interrupts keep it closed is set in
`native-emotes/client/config.lua`. See [Configuration](/emotes/reference/configuration). How
emotes play, how people answer and gun spinning are the example's, in
`example-emotes/config.lua`.
