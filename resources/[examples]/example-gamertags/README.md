# Gamer Tags Example

Gamer tags over the player and the peds around them through `NativeLib.GamerTag`: the name, the
health bar and the icons the game draws over a head. The example decides which peds get a tag (the
player, every player and the 8 nearest other peds within 30 m), hides the tag of anyone further
away, and shows the speaker icon in yellow while a player talks. The library keeps each tag alive
when the game drops it, for example under the pause menu.

## Setup

```
ensure native-lib
ensure example-gamertags
```

## Commands

| Command | What it does |
| --- | --- |
| `/gamertags` | Turns the tags on or off. |
| `/gamertags on`, `/gamertags off` | Turns them on or off explicitly. |
| `/gamertags level [0-3]` | Sets the visibility level of every tag; without a number it cycles. 0 shows nothing, 1 the icon, 2 the name, 3 the name with the health bar. |
| `/gamertags icon [name\|none]` | The icon over the name: `GENERIC_PLAYER`, `POSSE_LEADER`, `REVIVE`, `DEADEYE`, `PLAYER_HORSE`, `PLAYER_HORSE_TEMP`, `GENERIC_OBJECTIVE`; cycles without a name. |
| `/gamertags colour [name\|none]` | The tag's colour: `COLOR_WHITE`, `COLOR_FRIENDLY`, `COLOR_POSSE_ENEMY`, `COLOR_POSSE_NEUTRAL`, `COLOR_NOTORIETY_LOW`, `COLOR_NOTORIETY_HIGH`, `COLOR_WINNING_PLAYER`; cycles without a name. A talking player's tag stays yellow. |
| `/gamertags type [name\|none]` | The tag type: `GENERIC_PLAYER`, `DEADDROP`, `HOTPROPERTY`, `MINIGAMES`; cycles without a name. |
| `/gamertags revive` | Switches the revive icon on and off. |
| `/gamertags big [text\|none]`, `/gamertags posse [text\|none]` | Sets the big text and the posse name (a sample text without one). |
| `/gamertags self` | Includes or leaves out the player's own tag. |
| `/gamertags talk` | Shows the talking icon on every tag, to see it without a second player. |
| `/gamertags clear` | Removes every tag; while the tags are on they come back at the next check. |
| `/gamertags status` | Prints the settings in the F8 console. |
