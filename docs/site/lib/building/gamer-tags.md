---
beta: true
---

# Gamer Tags

A gamer tag is the name, the icons and the health bar the game draws over a ped's head. `NativeLib.GamerTag` shows one over a ped or any entity and keeps it alive: the game
drops a tag silently, for example under the pause menu or when the ped changes, and the library
creates it again with the options you gave. Verified in game, except what a tag type and the
localized flag change and what a clan tag draws, which showed nothing (unclear).

::: tip Try it
`example-gamertags` shows tags over the player and the peds around them with `/gamertags`, and
cycles the levels, icons and colors with `/gamertags level`, `icon` and `colour`. `type`, `big`,
`posse` and `revive` change the type, the texts and the revive icon, `talk` shows the speaker icon
on every tag, `clear` removes the tags (they come back at the next check), `off` turns them off and
`status` prints the settings.
:::

## Showing a tag

```lua
local GamerTag <const> = NativeLib.GamerTag

local id = GamerTag.Show(ped, {
    name = "Dutch",
    level = 3,
    colour = "COLOR_WHITE",
    secondaryIcon = "SPEAKER",
})

GamerTag.Update(id, { secondaryIcon = false })
GamerTag.Hide(id)
GamerTag.Remove(id)
```

| Call | What it does |
| --- | --- |
| `GamerTag.Show(ped, options)` | Creates a tag over a ped and gives back its id, or nil when the game refuses |
| `GamerTag.ShowOnEntity(entity, options)` | The same over any entity, such as a prop or a horse |
| `GamerTag.Update(id, options)` | Sets the fields given; false when the tag is gone |
| `GamerTag.Hide(id)` | Level 0: nothing shows, the tag stays |
| `GamerTag.IsShown(id)` | Whether the tag exists, shows something and is still the game's |
| `GamerTag.Remove(id)`, `GamerTag.RemoveAll()` | Takes one or every tag of your resource away |

The id is the library's own: it stays the same when the library creates the tag again, so keep it.
A resource's tags go when the resource stops.

## Options

| Option | What it sets |
| --- | --- |
| `name` | The name line. Needed when you show a tag; `Update` renames it |
| `level` | What shows: 0 nothing, 1 the top icon and the big text, 2 the icons, the name and the big text, 3 adds the health bar and the posse name. 3 by default |
| `colour` | The color of every part of the tag, a `COLOR_*` name or a hash; `false` goes back to white; an invalid hash shows magenta |
| `type` | The tag type: `GENERIC_PLAYER`, `DEADDROP`, `HOTPROPERTY` or `MINIGAMES`. No type changed anything visible (unclear) |
| `topIcon` | The icon over the name: `GENERIC_PLAYER`, `POSSE_LEADER`, `REVIVE`, `DEADEYE`, `PLAYER_HORSE`, `PLAYER_HORSE_TEMP` or `GENERIC_OBJECTIVE` |
| `secondaryIcon` | The icon beside the name: `SPEAKER` for a player who talks or `TROPHY` (`THROPY` draws nothing); `false` clears it |
| `posseName`, `bigText` | The posse name line (level 3) and the big text line (levels 1 to 3) |
| `revive` | Whether the tag shows the revive icon, a plus that replaces the top icon and hides the health bar |
| `clanTag` | A clan tag, read when the tag is created over a ped (not an entity); the game draws none |

Names, icons, types and colors take a name or a hash. The name is drawn as written, in capitals; color
codes such as `~COLOR_RED~` work and a label key is not resolved. The health bar follows the tagged
ped's health (a prop's is full); no native sets it.

The game changes a tag's look in ways the library hides from you: the level and the revive icon clear
the secondary icon, and a new tag in a reused slot starts with the old tag's look. The library sets the
secondary icon last, sets it again after a level or revive change, and resets every field when it
creates a tag.

## Limits

- The game has 96 tag slots; the 97th tag is refused and `Show` gives nil.
- Only the newest tag on a ped draws, so keep one tag per ped. Tags on different entities all draw.
- Tags are hidden while the pause menu is open and come back with the same handles, and
  `DisplayHud(false)` hides every tag.
- The game removes a tag when its ped dies; the library creates it again once the ped lives. A tag
  whose entity no longer exists is forgotten.

## What the library keeps and what you decide

The library checks its tags every 250 ms while it has any and creates a tag again, under the same
id, when the game dropped it or moved it off its entity. It forgets a tag whose entity no longer
exists.

Which entities get a tag, how far away, and when an icon shows are your decisions: the library
does not choose them. A common shape, as txAdmin's player ids do it and as `example-gamertags`
does:

1. Every 250 ms, list the peds that should have a tag.
2. `Show` a tag for each one that has none, and keep its id by the ped.
3. In range, `Update` the level and icons that changed; out of range, `Hide`.
4. `Remove` the tags of peds that left.

## Natives

`NativeLib.Natives.GamerTag` has one function per gamer tag native (17); see the
[reference](/lib/reference/api/natives#nativelib-natives-gamertag) and
[UI Natives](/lib/building/natives). Use it when you want the natives without the library keeping
the tags alive.
