# Installation

`native-quickselect` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-quickselect` in your resources folder and start them, in that order,
before anything that uses the wheels:

```
ensure native-lib
ensure native-quickselect
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place
of the `native-lib` and `native-quickselect` lines.

The wheels then put the fishing rod away from the fishing wheel and keep their events coming;
everything else waits for a resource to use it.

## Using it from your resource

```lua
-- fxmanifest.lua
dependency "native-quickselect"
client_script "@native-quickselect/client/api.lua"
```

The client API defines `NativeQuickSelect` in your client scripts. There is no server API: the
wheels are each player's own, so your server reaches them through your resource's client side. See
[Quick Start](./quick-start).

## Trying the example

The examples zip has `example-quickselect`: food and horse treats in the item wheels that
get used when picked, a named horse for the horse panel, the fishing wheel's tackle, a block, and
a console line for every wheel event.

| Command | What it does |
| --- | --- |
| `/quickselect_example horse` | Names the horse you ride or stand next to for the horse panel. |
| `/quickselect_example tackle` | Switches the fishing wheel's tackle between bait and a lure. |
| `/quickselect_example block` | Keeps the wheels closed, or opens them again. |
| `/quickselect_example keeprod` | Makes the fishing wheel's Put Away keep the rod in hand, or not. |
| `/quickselect_example events` | Prints every wheel event in the F8 console, or stops. |
| `/quickselect_example reset` | Puts the example's items back in the item wheels. |
| `/quickselect_example clear` | Takes them out. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-quickselect/config.lua` holds only the library's settings, the interrupts among them. The
horse panel and the Put Away prompt are set through the API. See
[Configuration](/quickselect/reference/configuration).
