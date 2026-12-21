# Emotes Example

An emote wheel with every Red Dead Online kit emote in its slot (118 of them, the dances in Actions as in the game), and one emote of its own. Kit emotes take their names, descriptions and pictures from the game. Hold the game's emote control to open the wheel, point at a slot, cycle through its emotes with the slot's prompt, and let go to play the one shown.

`native-emotes` only shows the wheel and sends its events; this example does the rest, as a server would:

- **Playing** (`client/main.lua`): each emote the player uses plays with the game's emote task, on the upper body while they walk or ride and on the whole body while they stand (`playback`). "Sit Down" has an `onUse` handler instead, so it can do anything.
- **The game's slot buttons**: each slot's shown kit emote goes in the player's inventory and is equipped (`NativeEmotes.AddToInventory`, `NativeEmotes.Equip`), so the game plays it from the slot's button, also with the wheel shut (`gameButtons`).
- **Favorites**: the Favor prompt makes the emote its slot's favorite (one per slot), the one the wheel starts on, kept in the player's storage (`remember`).
- **People around** (`client/reactions.lua`, `client/peds.lua`): the person you're locked on to, or the nearest one in front of you, looks at you and answers a greet, a taunt or a threat (`reactions`).
- **Gun spinning** (`client/spins.lua`): with a gun that can be spun in hand, the game's spin controls play the tricks of the twirl kit (`gunSpinning`).
- **Manage** (`client/manage.lua`): the wheel's Manage prompt opens a native-shop menu laid out as the game's own Emotes menu: a row for each slot, telling its favorite, and in it a row for each emote to equip (put in the wheel) or unequip, and to favor, marked with the wheel's star. Gun Spinning, as the game's menu of that name, turns gun spinning off or equips up to four of the six tricks.

The settings are in `config.lua`.

## Setup

```
ensure native-lib
ensure native-shop
ensure native-emotes
ensure example-emotes
```

There is no command: the wheel opens on the game's own emote control.
