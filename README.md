# Native Suite

> [!IMPORTANT]
> Native Suite was released as a mostly complete but also somewhat work-in-progress manner due to the upcoming holidays. Feel free to use, improve, or learn from it. Some resources might contain bugs outside of known issues or beta labels.

## Overview

Native Suite is a RedM resource that provides a fully native implementation of the shop UI for Red Dead Redemption 2 servers. It allows developers to create custom shopping systems using the game's original shop interface, complete with all the visual elements players expect from the authentic Red Dead experience: menus, items, details panels, prompts and tabs, all changeable while they are on screen. Its sibling Native Catalog drives the Wheeler, Rawson & Co. catalog book the same way.

Unlike traditional web-based or custom UI implementations, Native Suite leverages the game's built-in interface systems to provide seamless integration with the player's existing UI experience. There is no NUI involved: players get the exact menus they already know from the game.

Native Suite is part of a suite: the same repository holds `native-lib`, the library every suite resource shares, and one resource for each of the game's other UIs, such as the satchel, the emote wheel, the ability cards, the match HUD, the leaderboard, the pause map's cards, the lobbies menu and the death screen. Each follows the same rules: it only shows what your resource sets, and every player action reaches your resource as an event. The [documentation](https://senexis.github.io/RedM-Native-Suite/) has a section for each.

📖 **[Read the Documentation](https://senexis.github.io/RedM-Native-Suite/)**

## Getting Started

Download the latest release from [Releases](https://github.com/Senexis/RedM-Native-Suite/releases): `native-suite-x.y.z-split.zip` has each of the suite's resources on its own, `native-suite-x.y.z-all-in-one.zip` has all of them as one resource (`native-suite`), and `native-suite-x.y.z-examples.zip` has the `[examples]` folder. Put `native-lib` and the resources you want in your resources folder, and start `native-lib` first, then the suite's resources, then anything that uses them (the full order is on the [installation page](https://senexis.github.io/RedM-Native-Suite/lib/guide/installation)). With the all-in-one zip, `ensure native-suite` starts them all; it is the one to use on a production server, because a client can start a resource that others include, such as `native-lib`, without its files when a dependent resource starts while its changed files are still downloading. The split and examples zips have a guard that prints one line when that happens; the all-in-one zip needs none, and a git checkout has none (see [Restarting resources](https://senexis.github.io/RedM-Native-Suite/lib/guide/installation#restarting-resources) for adding it). The `[examples]` folder holds a tour of every feature (`ensure base-demos`, then `/demos` in game) and small example resources; the shop's are in `[examples]/[shop]/`.

> [!CAUTION]
> Never run the examples on a live server. They hand out things for free that change gameplay for the player and for others (weapons, horses, items and more). Leave the examples zip out on a server with players.

In your own resource, add the API to your manifest:

```lua
dependency "native-shop"
client_script "@native-shop/client/api.lua"
server_script "@native-shop/server/api.lua" -- only for server actions, callbacks and server menus
```

Then create a menu and open it. This is client code in your own resource, and `scene` picks the game's page layout:

```lua
local store = NativeShop.CreateMenu({
    id = "store",
    title = "GENERAL STORE",
    subtitle = "Valentine",
    scene = "description",
    items = {
        {
            id = "beans",
            label = "Canned Beans",
            description = "Restores a little health.",
            price = { cash = 0.75 },
            prompts = { select = "Buy" },
            onSelect = function(event)
                event.item:Update({ price = { text = "Owned" } })
            end,
        },
    },
})

RegisterCommand("store", function()
    store:Open()
end)
```

The [documentation](https://senexis.github.io/RedM-Native-Suite/) covers everything else: installation, every menu and item key, the catalog book (Native Catalog), events, configuration and the full API reference.

## Feature Requests

If you're missing functionality or have ideas for new features that would improve Native Suite, please don't hesitate to [open an issue](https://github.com/Senexis/RedM-Native-Suite/issues/new/choose). Feature requests from the community are always welcome, and feedback about use cases and requirements helps shape the direction of this project!

## License & Monetization

This resource is provided free of charge and represents countless hours of development work. Like most RedM resources, it builds upon the game's existing functionality rather than being created from scratch: the underlying native functionality belongs to Rockstar Games.

While the RedM community is fantastic and there's certainly a space for paid resources, there's unfortunately a trend of knowledge being gatekept behind paywalls, making important development knowledge harder to access for the community.

**For Server Owners:** You're absolutely welcome to use Native Suite on your servers without any restrictions beyond the license terms.

**For Resource Developers:** If you want to use this as a base for your own projects or distribute modified versions, please pay close attention to the license requirements. As stated in the GNU GPL v3 license, any distributed modifications must be shared under the same open source license. This ensures that improvements benefit the entire community rather than being locked behind paywalls.

The goal is to foster collaboration and shared knowledge, not to enable profiteering from freely contributed work. This is simply a request for license compliance: since the code is open source and properly licensed, you are free to do with it what the license permits. Ultimately, everyone should strive to make the whole of RedM a better place for all players and developers.

Native Suite is licensed under the [GNU GPL v3](LICENSE.md).

## Attribution

This project builds upon the hard work and research of many talented individuals in the RedM community. Their contributions made this Native Suite implementation possible:

- [0xAhmedBero's Databinding Research](https://github.com/0xAhmedBero/0x_Databinding), the HUD's fields
- [aaron1a12's Research](https://github.com/aaron1a12/wild/)
- [alloc8or's Native DB](https://alloc8or.re/rdr3/nativedb/)
- [femga's RDR3 Discoveries](https://github.com/femga/rdr3_discoveries/)
- [gottfriedleibniz's DataView implementation](https://github.com/gottfriedleibniz)
- [MagnarRDC](https://x.com/magnarrdc)'s Support
- [VORPCORE's Research](https://github.com/VORPCORE/vorp_core/)
- [VitePress](https://vitepress.dev/), the documentation website
- [Vue's Reactivity](https://vuejs.org/guide/extras/reactivity-in-depth.html), the model for stores and bound rows

Each example credits what it is modeled on in its own README.

## Contributing

Thank you for considering contributing to Native Suite! Before contributing, please take a moment to read the [Contribution Guide](https://github.com/Senexis/RedM-Native-Suite/blob/main/docs/CONTRIBUTING.md) to understand the development process, the offline tests and the code style.
