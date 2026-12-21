# Gunsmith Example

A gunsmith: a main menu lists weapons on tabs. A weapon the player doesn't have is bought there, and one they have opens its customization menus, which Native Suite builds from the game's item database. Focusing a part tries it on the weapon in the player's hands, and Buy keeps it.

## Setup

```
ensure native-shop
ensure example-gunsmith
```

`/gunsmith` opens it. The command, the ammo count and the prices of weapons the game has no price for are in `client/config.lua`.
