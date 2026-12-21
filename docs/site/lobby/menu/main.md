# The Main Page

The lobby opens on its main page: the title and subtitle at the top, the rows on the left, the
footer under them, **Ready Up** and **Join Team** at the bottom, and the timers and counters at the
right. The lobby's own keys go at the top level of `NativeLobby.Open`'s definition, and change
with `NativeLobby.Set(key, value)`, `NativeLobby.Set({ ... })` or `NativeLobby.SetName(value)`.

## The lobby's keys

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `title` | The large title at the top | A string or a text value | `""` |
| `subtitle` | The line under it | A string or a text value | `""` |
| `footer` | The footer, when the focused row has no tooltip | A string or a text value | `""` |
| `description` | The game details page's text | A string or a text value | `""` |
| `playerCount` | The game details page's player count, such as `"2-8 Players"` | A string or a text value | `""` |
| `photo` | The game details page's 432 x 242 picture, above its text, such as `{ "map_card_story_clay2_rhodes", "image" }`; hidden while the **Nominate** row is focused | An image, `{ dict, texture }` | `false` |
| `currency` | The player's cash and gold at the right, as the game knows them | `true` or `false` | `false` |
| `ammo` | The ammo line at the right | `true` or `false` | `false` |
| `ammoClip` | The ammo in the clip | A whole number | `0` |
| `ammoReserve` | The ammo in reserve | A whole number | `0` |
| `queue` | The queue line at the right, such as "Position in queue: 2/5" | A string, a text value or `false` | `false` |
| `nominateTip` | The tip under the rows while the **Nominate** row is focused, such as "Nominate a mode for the next match." | A string, a text value or `false` | `false` |
| `mission` | The nominated mission's card under the rows while the **Nominate** row is focused: a header over a box with the 64 x 64 `image` and the `text`, as the nominate row shows them: `{ header, text, image }` | A table or `false` | `false` |
| `shownTeam` | The team the teams stepper and the players page show | A team's id | The first team |
| `exitAlert` | Which of the game's leave alerts **Quit** opens | `"solo"`, `"posseLeader"`, `"posseMember"` or `"posseLeaderWithPosse"` | `"solo"` |

![The main page with the Nominate row focused and the Nominated card under the rows: Target Race: Strawberry with its mode icon](/screenshots/lobby/nominated-card.webp)

The area under the rows follows the focus: while the **Nominate** row is focused it shows
`nominateTip` and the `mission` card, and otherwise the `photo`. Which of the tip and the card to
show, and what the footer says, are yours to set. Nothing writes the queue line unless you set
`queue`.

The player opens the leave alert by picking **Quit to Free Roam** or by holding Back on the main
page (about 1.8 s; a tap does nothing), as the **Quit** prompt at the bottom shows. `exitAlert`
picks which one:

- `"solo"` asks **Are you sure you want to exit?** with yes and no.
- `"posseLeader"` adds "If you leave alone, you will be separated from your Posse." and offers
  **Exit Alone**, **Exit With Posse** and **Cancel**.
- `"posseLeaderWithPosse"` offers only the posse.
- `"posseMember"` is the alert for a posse member.

An unknown value opens the `"solo"` alert. The player's answer is the `exit` event, and the lobby
closes after it. When the game refuses the alert, the lobby stays open (a debug warning says so).

## The rows

`NativeLobby.GetRow(id)` returns a row's handle, and a definition's `rows` gives their keys by
id. The page shows them in this order. Most are hidden until you set `visible = true`.

| Row | What it is | Keys | Shown by default |
| --- | --- | --- | --- |
| `teams` | A stepper through the teams; turning it shows a team (`team` event) | `visible`, `enabled`, `label`, `tooltip` | No |
| `players` | Opens the players page | `visible`, `tooltip` | Yes |
| `position` | A stepper through the preferred positions (`position` event) | `visible`, `enabled`, `label`, `values`, `index`, `tooltip` | No |
| `inventory` | Opens the starting inventory page | `visible`, `tooltip` | No |
| `stable` | Opens the stable page | `visible`, `enabled`, `tooltip` | No |
| `details` | Opens the game details page | `visible`, `tooltip` | Yes |
| `options` | Opens the game options page | `visible`, `enabled`, `tooltip` | No |
| `nominate` | Opens the nominate page, with an icon | `visible`, `enabled`, `icon`, `iconColor`, `tooltip` | No |
| `loadout` | Opens the weapon loadout page | `visible`, `enabled`, `tooltip` | No |
| `invitePlayers` | Opens the invite players page | `visible`, `enabled`, `tooltip` | No |
| `backfill` | The matchmaking toggle; its label is yours | `visible`, `enabled`, `label`, `tooltip` | No |
| `purchases` | Opens the purchases page | `visible`, `enabled`, `tooltip` | No |
| `outfits` | Opens the outfits page | `visible`, `enabled`, `tooltip` | No |
| `invites` | Opens the invites page, with a badge | `visible`, `enabled`, `badge`, `tooltip` | No |
| `quit` | **Quit to Free Roam**: opens the leave alert | `enabled`, `tooltip` | Always |

Every row sends the `select` event when picked, and the rows that open a page open it. The side
pages are filled from lists your resource gives: see [Stable & Inventory](/lobby/menu/stable)
(`stable`, `inventory`), [Loadout & Purchases](/lobby/menu/loadout) (`loadout`, `purchases`) and
[Missions & Invites](/lobby/menu/missions) (`nominate`, `invites`, `invitePlayers`). A row's
`tooltip` shows in the footer while it is focused; the default is the game's own, such as "View
players in the lobby". The page shows eight rows at a time; with more, it scrolls and shows
**n of 15** under them. The lobby opens on the row that was focused when the last one closed:
the game keeps the main page's focus between opens.

The teams stepper's values are the [teams](/lobby/menu/players#teams)' labels. The position
stepper's `values` are a list of strings or text values, and `index` (from 1) is the one shown;
turning it changes `index`, and it wraps from the last value to the first.

```lua
NativeLobby.GetRow("position"):Update({
    visible = true,
    values = { "Any", "Front", "Flank", "Back" },
    index = 1,
})
```

## The prompts

`NativeLobby.GetPrompt(id)`, or a definition's `prompts`:

| Prompt | Keys | Default |
| --- | --- | --- |
| `readyUp` | `text`, `visible`, `enabled` | **Ready Up**, shown |
| `joinTeam` | `text`, `visible`, `enabled` | The game's **Join Team**, hidden |
| `showStable` | `text`, `visible` | The game's **Show Stable**, hidden; on the players page only |

Pressing one sends `ready`, `joinTeam` (with the team shown) or `showStable`. None changes
anything by itself: show the player ready, move them, or open the stable page for them, with the
setters. `showStable` has no `enabled`: the game turns it on while it shows.

## The timers

`NativeLobby.GetTimer(id)`, or a definition's `timers`:

| Timer | Keys | Default |
| --- | --- | --- |
| `start` | `text`, `time`, `visible`, `enabled` | The game's **Game Start**, shown, dimmed |
| `teamsLock` | `time`, `visible`, `enabled` | Shown, dimmed |

A timer's `time` is a text you set, such as `"0:10"`, so a countdown is a key you set every
second. `enabled = true` lights it; a dimmed timer shows only its label and hides its `time`, so
keep a timer lit while it has a time to show, such as a teams lock timer that reads "Locked".
The teams lock timer's label is the game's **Teams Lock In** and has no key. `native-missioninfo` replaces that text for the whole game while it runs (its
`lockTimerText`; `example-missioninfo` sets **Posse Locks**), and the lobby shows that text too.
