# Mission Menus

`NativePlayerMenu.Open({ page = id })` opens these menus straight on their page. The menu shows what you set; buying a
shack or starting a mission is your resource's.

## Moonshine shacks

`Open({ page = "moonshine" })`, `NativePlayerMenu.GetPage("moonshine")`

| Key | Default | What it shows |
| --- | --- | --- |
| `title` | `""` | The page's header |
| `titleArrows` | `false` | The arrows either side of the header |
| `locations` | none | The shack locations, `{ { id, label, checked, enabled }, ... }`, bought with a hold |
| `image` | none | The district picture, `{ dict, texture }` |
| `price` | none | The price footer, native-lib's price detail (`{ cash = 25 }`, `{ gold = 2 }`, ...) |

Picking a location sends `select` with `item` `"location"` and its `id`. The header is the one
the camp location and players pages share; it shows these keys while this page is open.

## Telegram playlists

`Open({ page = "telegrams" })`, `NativePlayerMenu.GetPage("telegrams")`. The root page's Telegrams
row (`telegramsEnabled` on `main`) opens it too.

| Key | Default | What it shows |
| --- | --- | --- |
| `title` | the game's `TELEGRAM_MENU_SUBH` | The page's sub header |
| `playlists` | none | The playlists, `{ { id, title, description, enabled }, ... }` |

The focused playlist's `description` shows under the list. Picking an enabled playlist opens the
telegram missions page (the row's own link) and sends `select` with `item` `"playlist"` and its
`id`: set the `cloudDrop` missions of that playlist then. A disabled playlist has no link, so it
stays on this page.

## Telegram missions

`Open({ page = "cloudDrop" })`, `NativePlayerMenu.GetPage("cloudDrop")`

| Key | Default | What it shows |
| --- | --- | --- |
| `title` | `""` | The page's header |
| `missions` | none | The missions as cards |
| `description` | `""` | The text under the list |
| `detailsEnabled` | `true` | The Details prompt |

A card is `{ id, title, subtitle, image, done, timed, enabled, details }`: `done` shows the tick,
`timed` the clock. `details = { title, image, text }` fills the details page while the mission is
focused. Picking a mission sends `item` `"mission"` and its `id`.

## Animal sightings

`Open({ page = "animalSightings" })`, `NativePlayerMenu.GetPage("animalSightings")`

![The Legendary Animal Sightings page with two sighting cards and the district map picture](/screenshots/playermenu/sightings.webp)

| Key | Default | What it shows |
| --- | --- | --- |
| `sightings` | none | The sightings as cards, each with `location` |
| `location` | `"TALL_TREES"` | The map picture's district, such as `"BIG_VALLEY"` |
| `hideoutEnabled` | `false` | The Start Poached Animals prompt |

A sighting's `location` is its district's name, as `location` takes it. Picking a sighting sends
`item` `"sighting"` and its `id`; the prompt sends `item` `"hideout"`.

::: details The map picture
![The sightings page's map picture: the New Hanover district with Roanoke Ridge marked](/screenshots/playermenu/sightings-map.webp)
:::

## Legendary bounties

`Open({ page = "bountyReplay" })`, `NativePlayerMenu.GetPage("bountyReplay")`

| Key | Default | What it shows |
| --- | --- | --- |
| `title` | `""` | The page's header (shared as on the moonshine page) |
| `titleArrows` | `false` | The arrows either side of the header |
| `bounties` | none | The bounties, cards with `title` and `mission` (a mission name or hash) |
| `difficulty` | `0` | The difficulty stars, 0 to 5 |
| `description` | `""` | The text under the stars |

Picking a bounty sends `item` `"bounty"` and its `id`.

## Free Roam Missions

`Open({ page = "gfhMissions" })`, `NativePlayerMenu.GetPage("gfhMissions")`

![The Free Roam Missions page on its Legendary Bounties tab, with the focused mission's description, difficulty and Capitale cost](/screenshots/playermenu/legendary-bounties.webp)

*The tab filter on its second tab; the lines under the list and the cost belong to the focused mission.*

| Key | Default | What it shows |
| --- | --- | --- |
| `missions` | none | The missions as cards, launched with a hold |
| `tabs` | `{}` | The tab filter's tabs, `{ text, ... }`; none hides it |
| `difficulty` | none | The difficulty left / right prompt, a stepper (`{ values, index, enabled, visible, label }`) |
| `detailsText` | Details | The Details prompt's text |
| `detailsEnabled` | `false` | The Details prompt |
| `detailsVisible` | `false` | Whether the Details prompt shows |
| `costText` | `""` | The text by the focused mission's Capitale cost |

A card is the telegram missions' card with `tab` (the tab it shows on, from 1), `prompt` (its hold
prompt, Launch Mission by default), `description` and `note` (the two lines under the list while it
is focused; without a note the second shows the difficulty), `cost` (Capitale, shown while it is
focused) and `affordable` (`false` grays the cost).

::: details The focused mission's lines and cost
![The lines under the list, Bring in a legendary outlaw. and Standard, over the Cost row with the Capitale icon and 15](/screenshots/playermenu/mission-cost.webp)
:::

The page sends on its own channel, which the menu reads too. Picking a mission sends `select` with
`item` `"mission"` and its `id`; the Details prompt sends `item` `"details"` with the focused
mission's `id`. Turning the tab filter shows that tab's missions and sends `change` with `key`
`"tabs"`, `index` and the tab's text; turning the difficulty sends `change` with `key`
`"difficulty"`, its `index`, `value` and the focused mission's `id`.

## Post office

`Open({ page = "postOffice" })`, `NativePlayerMenu.GetPage("postOffice")`

| Key | Default | What it shows |
| --- | --- | --- |
| `letters` | none | The mail as cards, collected with a press; none shows "You have no mail to receive." |

![The post office under the DELIVERIES header: three letters, A Word from Sadie, Camp Supplies and Account Statement, with the Collect prompt](/screenshots/playermenu/post-office.webp)

A card is the telegram missions' card; `prompt` is its prompt (Accept by default). The rows are the
game's hold rows, but a hold isn't enforced: a plain press and a 2 s hold both fire the same
`select`, so the first press collects the letter. The `select` carries `item` `"letter"` and its
`id`. The page doesn't remove the letter, so set `letters` again without it; emptying the list shows
"You have no mail to receive." Focusing a letter sends `focus` with the same fields.

The post office screen has no header of its own. The menu titles the
frame "DELIVERIES" (`POST_OFFICE_HEADER`) while the page shows; the main page's `headers` replaces
it. See [The Root Page](/playermenu/menu/root#the-frame).

## Minigame menus

`Open({ page = "minigame" })` opens the minigame's own menu, `"minigameLanding"` its landing page
and `"minigameJoin"` the page shown when joining a game in progress; all three take
`NativePlayerMenu.GetPage("minigame")`.

![The poker minigame's Game Details page with the saloon picture and the description](/screenshots/playermenu/poker-landing.webp)

| Key | Default | What it shows |
| --- | --- | --- |
| `title` | `""` | The menu's header |
| `image` | none | The game's picture, `{ dict, texture }` (every page) |
| `description` | `""` | The text under the picture (Game Details and the landing pages) |
| `forced` | `false` | Hides Back and shows the Leave prompt: the player can't leave the menu |
| `buyIn` | `""` | The menu's buy-in prompt text |
| `buyInVisible`, `buyInEnabled` | `true` | Whether it shows, and can be used |
| `publicBuyIn` | `""` | The landing page's public game prompt text |
| `publicBuyInVisible` | `true` | Whether it shows |
| `publicBuyInEnabled` | `false` | Whether it can be used |
| `privateVisible` | `true` | The landing page's Host Private Game prompt |
| `privateEnabled` | `false` | Whether it can be used |

::: details The landing page's prompts
![The poker landing page's prompts: Poker Rules, Buy In $10.00, Host Private Game and Back, each with its key](/screenshots/playermenu/poker-landing-prompts.webp)
:::

The menu's rows use the root page's keys (`playersEnabled`, `invitePlayersEnabled`,
`invitesEnabled`, `logEnabled`, `quitVisible`). Each row and prompt sends `select` with `page`
`"minigame"` and `item` `"players"`, `"details"`, `"rules"`, `"invitePlayers"`, `"leave"`,
`"buyIn"`, `"publicBuyIn"`, `"hostPrivate"` or `"continue"`, and `focus` with the same item as
the player moves onto a row. Its Invites and Log rows send `item` `"invites"` and `"log"`, with
`page` `"minigame"`. Players shows the players page's list; Continue on the join page moves on to
the menu. Rules has no page in the menu: the screen only sends the event.
