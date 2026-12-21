# Teams & Players

The teams, the players and the outfits are lists your resource gives: each item is a table with
an `id` and its keys. Give them in `NativeLobby.Open`'s definition (`teams`, `players`,
`outfits`), replace one with `NativeLobby.SetTeams(list)`, add or change one item with
`NativeLobby.AddTeam(team)`, and remove one with `NativeLobby.RemoveTeam(id)` (the same for
players and outfits). `NativeLobby.GetTeam(id)` returns a team's handle.

## Teams

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `label` | The team's name, in the teams stepper and the players page's tab | A string or a text value | `""` |
| `count` | The count next to it, such as `"2/4"` | A string or a text value | `""` |

The players page has a tab for each team, in the list's order; switching tabs, or turning the
teams stepper, shows that team and sends `team`. `NativeLobby.SetShownTeam(id)` shows one from
script. With no teams, the page shows every player under the game's **All**; with teams, a player
without a `team` shows on none of the tabs.

## Players

![The players page on the Sheriffs tab: three players in blue, the first with a rank shield and the two others ticked ready](/screenshots/lobby/players.webp)

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `name` | The player's name | A string or a text value | `""` |
| `color` | The name's color | A color, such as `"COLOR_RED"` | `"COLOR_WHITE"` |
| `rank` | The text at the right, such as their rank | A string, a text value or `false` | `false` |
| `icon` | The picture at the end of the row | An image, `{ dict, texture }`, or `false` | `false` |
| `team` | Which team's tab the player shows on | A team's id | none |
| `visible` | Whether the row shows | `true` or `false` | `true` |
| `enabled` | Whether it can be picked | `true` or `false` | `true` |

Picking a player sends `select` with the `player`, and opens the player options with their name
at the top.

```lua
NativeLobby.SetTeams({
    { id = "sheriffs", label = "Sheriffs", count = "1/4" },
    { id = "outlaws", label = "Outlaws", count = "0/4" },
})
NativeLobby.AddPlayer({ id = "you", name = "Ada", team = "sheriffs", color = "COLOR_BLUE" })
NativeLobby.GetPlayer("you"):SetIcon({ "generic_textures", "tick" })
```

## The player options

The player options are for the player picked last. `NativeLobby.GetAction(id)`, or a
definition's `actions`, gives each one's keys; set them in the `select` handler to fit the player
picked. Using one sends `action` with the `action` and the `player`.

| Option | Keys | Default label |
| --- | --- | --- |
| `invite` | `visible` | The game's |
| `kick` | `enabled`, `label`, `count`, `tooltip` | The game's **Vote to Kick** |
| `addFriend` | `visible`, `enabled`, `label` | The game's **Add Friend** |
| `removeFriend` | `visible`, `enabled`, `label` | The game's **Remove Friend** |
| `profile` | `visible` | The game's |
| `report` | `enabled` | The game's |
| `mute` | `enabled`, `label` | The game's **Mute** |

`count` is the text next to **Vote to Kick**, such as `"1/3"`. Nothing happens to the player by
itself: kicking, friends and muting are your resource's.

```lua
NativeLobby.AddEventHandler("select", function(event)
    if event.player then
        local isYou = event.player.id == "you"
        NativeLobby.GetAction("kick"):SetEnabled(not isYou)
        NativeLobby.GetAction("mute"):SetLabel(muted[event.player.id] and "Unmute" or "Mute")
    end
end)
```
