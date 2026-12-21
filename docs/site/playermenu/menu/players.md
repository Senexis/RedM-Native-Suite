# Players

The root page's Players row (`playersEnabled` on the [root page](/playermenu/menu/root)) opens
the players list; a player opens their options.

## The players list

`NativePlayerMenu.GetPage("players")`

| Key | Default | What it shows |
| --- | --- | --- |
| `players` | none | The players, `{ { id, name, rank, color, icon, enabled }, ... }` |
| `filter` | `""` | The list's header, such as "All Players" |
| `filterArrows` | `false` | The arrows either side of the header |
| `filterPrompt` | `""` | The left / right prompt's text |
| `filterPromptEnabled` | `false` | The left / right prompt, usable |
| `filterPromptVisible` | `false` | The left / right prompt, shown |
| `inviteAllEnabled` | `false` | Invite All, on the invite players page |
| `inviteAllVisible` | `false` | Invite All, shown |

A player is `{ id = 7, name = "Sadie", rank = "42", color = "COLOR_YELLOW", icon = { dict, texture } }`:
`rank` is the text on the badge `icon` draws (such as
`{ "generic_textures_tu", "mp_rank_shield" }`), `color` the name's color, and `enabled = false`
grays the row and keeps it from opening the options. A player also takes `position`,
`reputation`, `hostility` (texts) and `hostilityColor` for the member panel of the
[posse members](/playermenu/menu/posse) list, and `posse` (a posse's `details`) for the posse
panel on the player's options (below). `name` is required; `rank` and the other texts are strings
or text values.

![The All Players list: player 1, Sadie Adler in yellow and Charles Smith, each with a rank badge on the right](/screenshots/playermenu/players.webp)

The header is the one the camp location page shows too: it shows the players page's keys once
the player opens Players, and the camp location page's again on Set Camp Location.

Picking a player sends `select` with `item` `"player"` and its `id`, and opens their options. The
left / right prompt sends `select` with `item` `"filter"`; turn `filter` and `players` to the next
filter yourself. Invite All sends `item` `"inviteAll"`.

## Player options

`NativePlayerMenu.GetPage("playerOptions")`: the options of the player picked last. The sub header
shows that player's name, color and badge from the players list. Each row has `<row>Enabled` and
`<row>Visible`:

| Row | Enabled | Visible |
| --- | --- | --- |
| `kickFromPosse` | `true` | `false` |
| `inviteToPosse` | `true` | `false` |
| `inviteToSession` | `true` | `true` |
| `joinSession` | `true` | `true` |
| `viewAbilityLoadout` | `true` | `true` |
| `viewPosse` | `true` | `true` |
| `addFriend` | `true` | `true` |
| `removeFriend` | `true` | `false` |
| `message` | `true` | `true` |
| `report` | `true` | `true` |
| `gamerCard` | `true` | `true` |

The counter under the rows counts from 0 on this page: "0 of 8" on the first row and "7 of 8" on
the last. On opening, it shows the place of the first shown row among all rows, hidden ones
included ("2 of 8" with the two posse rows hidden). The report pages, Posse Versus, Camp Size and the
walk styles count the same way.

View Posse opens the posse options page; see [Posse](/playermenu/menu/posse#view-posse). A
player's `posse` (a posse's `details`, as on the posse list) fills the posse panel on their
options.

| Key | Default | What it shows |
| --- | --- | --- |
| `voiceChat` | `""` | The Game Voice Chat row's channel; hidden when empty |
| `muteText` | `""` | The Mute prompt's text |
| `muteEnabled` | `false` | The Mute prompt, usable |
| `muteVisible` | `false` | The Mute prompt, shown |
| `abilityLoadoutVisible` | `false` | The ability cards panel (its cards are the abilities resource's) |
| `reportText` | `""` | The report text on the Report > Cheating page |

Each row sends `select` with `item` the row (such as `"addFriend"`) and `player`, the id of the
player picked. Mute sends `item` `"mute"`; going back sends `item` `"back"`, and the menu returns
to the players list by itself.
