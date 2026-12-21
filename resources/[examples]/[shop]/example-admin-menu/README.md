# Admin Menu Example

An admin menu built from the game's own shop UI. Each part has its own menu, opened from the first one:

| Menu | What it has |
| --- | --- |
| Players | Everyone on the server (Online) and the players seen before (Recent), with Search and Sort. Each player's menu has two tabs: Actions (teleports to go to, bring, send back, ride along or send them to your waypoint, healing, freezing, spectating, messages, weapons, moderation and trolls) and Info (live health, stamina, dead eye, speed, status, distance, session and play time, when they were first and last seen, and their identifiers). Your own menu leaves out what does not work on yourself. |
| Reports | What players sent with `/report`, open or closed: go where it was sent from, claim it, answer the player, close or delete it. |
| Yourself | Noclip, Freecam, God Mode and Super Jump, healing, toggles in three tabs (Body: Golden Cores, Full Bars, Super Run, No Ragdoll, Steep Slopes, Super Punch, Endless Eagle Eye, Always Clean; Weapons: Infinite Ammo, Infinite Clip, Perfect Aim, Clean Weapons; Others: Invisible, Ignored, No Hogtying, No Melee, Auto Teleport, Hide HUD), your model, your weapons (picked from a list, or all of them and all ammo at once), cancelling an animation and dying. |
| Teleport | Your waypoint (when one is set), coordinates, Back, Guarma, the towns and the places admins saved. |
| Horse & Vehicle | Spawning a horse or vehicle from a list, bringing your horse or teleporting onto it, fixing, boosting and deleting the one you are on, and toggles in two tabs (Horse: God Mode, Super Run, Full Bars, Full Cores, Always Clean, No Ragdoll, Steep Slopes, Always Calm, Flaming Hooves; Vehicle: God Mode, Super Drive, Super Brake, Stay Hitched). |
| World | The weather, the time of day and the wind for every player (joiners included), freezing time, Clear Area (people and animals, vehicles, objects or all of them, within a range you pick), and player blips and names. |
| Server | Announcements, staff messages, kicking everyone, closing the server to new players, the whitelist and its requests, the bans and the resources. |
| Developer | Positions (printed, shown on screen or recorded as a list), spawning peds and objects, the closest object, the interior and scenario, an animation tester, hashes and the aim inspector. |

Moderation covers warnings (shown in the middle of the player's screen), kicks, bans of a set length on every identifier, notes only admins see, a history of all of these, the whitelist and making admins. Bans, notes, history, the whitelist, saved places and admins are kept in `data.json` in the resource's folder, so they last between restarts; reports last until the server restarts.

Weapons, horses and vehicles are picked from lists in `client/models.lua`, grouped by kind or breed and searchable; Manual Input takes any other model name. Trains are left out. Anything to type uses the game's onscreen keyboard; there is no NUI.

The menu's texts are in `locales/en.lua`, English only; add a file per language to translate them (see the docs' Translations page). The model lists are game names and stay English. The server's own messages, such as kick and ban texts, use the `native_shop_language` convar.

## Setup

```
ensure native-shop
ensure example-admin-menu
add_ace group.admin adminmenu allow

# Lets the menu make admins: it puts them in group.admin with add_principal
add_ace resource.example-admin-menu command.add_principal allow
add_ace resource.example-admin-menu command.remove_principal allow
```

## Commands

| Command | What it does |
| --- | --- |
| `/admin_menu` | Opens the menu. |
| `/admin_menu noclip` | Turns Noclip on or off. Its controls show on screen while it is on, and Reload steps through its speeds. |
| `/admin_menu freecam` | Turns Freecam on or off: a camera of its own flies while you stay put. Its controls and speeds are Noclip's. |
| `/admin_menu inspect` | Turns the aim inspector on or off: print or delete what you aim at, with its controls on screen. |
| `/report [id]` | Sends a report to the admins, about the player with that server id when given. Any player may use it, once per cooldown. |
| `/staff [message]` | Sends a message to every admin on the server. |

All of them but `/report` need the `adminmenu` ace permission. The commands, the permission and the timings are in `config.lua`.

Noclip and Freecam turn off as soon as a menu opens over them: a shop menu, the pause menu, or another screen of the suite or the game (satchel, player menu, catalog, ledger, journal and more), as the controls they block would stay blocked under it. Stopping the resource while one is on gives the player back too.

Everything the menu asks of the server goes through the core's server callbacks (`NativeShop.RegisterCallback`): each one checks the ace permission, has a rate limit, and every action is written to the server console. The menu's lists (players, reports, bans, resources, saved places and the server state) live in one store that polls the server only while a menu shows them. Kicking, banning, deleting a report or a saved place and kicking everyone ask to confirm first.

## Attribution

- [txAdmin's In-Game Menu](https://github.com/citizenfx/txAdmin/tree/master/resource/menu) by the Cfx.re team, the model for the menu, and txAdmin's warnings, bans, notes, whitelist requests and resources
- [VORPCORE's vorp_admin](https://github.com/VORPCORE/vorp_admin), the model for the toggles, Guarma, the trolls, Send Back, reports and the developer tools
- [Rexshack-RedM's rsg-adminmenu](https://github.com/Rexshack-RedM/rsg-adminmenu), the model for staff messages, the weather, time and wind, player blips, saved places, recording positions, the animation tester, hashes and the Haunt, Jump Scare, Buck Off and Everyone Attacks trolls
- [qbcore-redm's qbr-adminmenu](https://github.com/qbcore-redm/qbr-adminmenu), the model for Ride Along, refilling ammo and showing your position on screen
- [femga's RDR3 Discoveries](https://github.com/femga/rdr3_discoveries/), for the weapon, horse and vehicle model names in `client/models.lua`
