# Missions & Invites

## Nominating a mission

The **Nominate** row opens a list of missions to vote for. The page can have
[tabs](/lobby/menu/stable#tabs) (`"missions"`). Give the missions with
`NativeLobby.SetMissions(list)`, or a definition's `missions`; each is a handle,
`NativeLobby.GetMission(id)`.

![The nominate page on the Showdown tab, with the mission Most Wanted and its mode icon](/screenshots/lobby/nominate.webp)

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `title` | The mission's name | A string or a text value | `""` |
| `text` | A line under its name | A string or a text value | `""` |
| `color` | The color of its name and text | A color name | `"COLOR_WHITE"` |
| `image` | The 64 x 64 picture at the left of its row, tinted by its third entry | An image, `{ dict, texture }` or `{ dict, texture, color }`, or `false` | `false` |
| `tab` | The tab it shows on | A whole number or `nil` (every tab) | `nil` |
| `chosen` | A tick on its row, such as on the one nominated | `true` or `false` | `false` |
| `tooltip` | The footer while it is focused | A string, a text value or `false` | `false` |
| `visible` | Whether it shows | `true` or `false` | `true` |
| `enabled` | Whether it can be picked | `true` or `false` | `true` |

A mission's row has a 64 x 64 picture at its left, with the tick over its corner, and the title
with the `text` on a second line. It has no vote count, creator, rating or new mark of its own. The row keeps the picture's place, empty without an `image`:
give every mission one. The picture is stretched to the square, so a wide one, such as a
`map_card_story_*` map card, shows squeezed. When no mission shows on the tab, the page shows the
game's own empty text (`MP_LOBBY_NOMINATE_NO_BOOKMARKS`). With one tab, the tab bar shows no arrows. Picking a
mission sends `select` with the `mission`. Counting the votes is your resource's; the lobby's
`nominateTip` and `mission` keys (see [The Main Page](/lobby/menu/main)) show the result.

## Invites

The **Invites** row opens the invites the player got. The page can have
[tabs](/lobby/menu/stable#tabs) (`"invites"`). Give them with `NativeLobby.SetInvites(list)`, or a
definition's `invites`; each is a handle, `NativeLobby.GetInvite(id)`. The `invites` row's
`badge` shows that there are some.

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `title` | The invite's title | A string or a text value | `""` |
| `text` | The text under its title | A string or a text value | `""` |
| `image` | The picture on its row | An image, `{ dict, texture }`, or `false` | `false` |
| `tab` | The tab it shows on | A whole number or `nil` (every tab) | `nil` |
| `profile` | Whether its row has the profile prompt | `true` or `false` | `false` |
| `tooltip` | The footer while it is focused | A string, a text value or `false` | `false` |
| `visible` | Whether it shows | `true` or `false` | `true` |
| `enabled` | Whether it can be picked | `true` or `false` | `true` |

Picking one sends `select` with the `invite`; its profile prompt sends `profile`, and the page's
delete prompt sends `delete`, both with the `invite`. Accepting and removing it are your
resource's.

## Inviting players

The **Invite Players** row opens a list of players to invite, on the same page layout as the
players page. The page can have [tabs](/lobby/menu/stable#tabs) (`"invitePlayers"`), such as
friends and recent players, and its `inviteAll` key (default `true`) shows **Invite All**. Give
the players with `NativeLobby.SetInvitees(list)`, or a definition's `invitees`; each is a handle,
`NativeLobby.GetInvitee(id)`.

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `name` | The player's name | A string or a text value | `""` |
| `color` | The name's color | A color name | `"COLOR_WHITE"` |
| `rank` | The rank on the right | A string, a number or `false` | `false` |
| `icon` | The picture at the end of the row | An image, `{ dict, texture }`, or `false` | `false` |
| `tab` | The tab it shows on | A whole number or `nil` (every tab) | `nil` |
| `visible` | Whether it shows | `true` or `false` | `true` |
| `enabled` | Whether it can be picked | `true` or `false` | `true` |

The page's own keys, on `NativeLobby.GetPage("invitePlayers")`:

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `inviteAll` | **Invite All** | `true` or `false` | `true` |
| `prompt` | A left / right prompt at the bottom, such as `"Friends / Recent"` | `{ text, visible, enabled }` (`visible` and `enabled` default to `true`) or `false` | `false` |
| `info` | The text while no player shows | A string or a text value | The game's |

The list counter and arrows are the list's own, as on the players page. Picking one sends
`select` with the `invitee`, **Invite All** sends `inviteAll` with the tab
shown, and the profile prompt sends `profile` with the `invitee` focused. Sending the invites is
your resource's.
