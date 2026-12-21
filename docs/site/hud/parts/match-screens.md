# Match Screens

Three screens that show around a match, each a part of the HUD like the
[corner lines](/hud/parts/corner): they show with any layout, or with none.

| Part | Is |
| --- | --- |
| `splash` | The countdown splash: a number in a white circle in the upper middle of the screen, the lobby countdown's own scene (it looks like the [countdown circle](/hud/parts/countdown#countdown-circle)). |
| `transition` | The transition screens: player and team intros, the player outro, the winner and MVP screens, the loading card and match completion, and the lobby's game mode card, ready card and countdown. |
| `corona` | The corona's title card: the mode's name and a line under it, drawn on the game's corona prop. |

Each one loads a flow block of its own while its part is set, and lets it go when the part is
cleared or the HUD hides. Texts are plain strings, numbers, or a game text from
`NativeHud.GetGameText(key)`; colors are names from the game's palette or their hashes.

## Countdown splash

::: warning Built from the game's files
The splash is built from the game's UI files and scripts, and it has not been checked in a live
session. What it shows may differ.
:::

```lua
local hud = NativeHud.Show({ splash = 3 })
hud:SetSplash(2)
hud:SetSplash("Go")
hud:SetSplash(nil) -- take it off
```

| Key | Type | Meaning |
| --- | --- | --- |
| `text` | text | The text in the circle. `splash = 3` is short for `splash = { text = 3 }`. |

The splash shows only what you write: you count it down. It isn't `hud:PlayCountdown()`, which plays the small
3-2-1 inside the central block, nor the HUD's own [countdown circle](/hud/parts/countdown#countdown-circle),
which looks the same, reads the same text and needs no flow block.

## Transition screens

::: details Player intro
![The player intro screen: the player's name over the posse name The Night Riders in blue](/screenshots/hud/transition-player-intro.webp)
:::

::: details Team intro
![The team intro screen: Team Blue over the team name The Night Riders in blue](/screenshots/hud/transition-team-intro.webp)
:::

::: details Player outro
![The player outro screen: the player's name over four lines of results](/screenshots/hud/transition-player-outro.webp)
:::

::: details Winner
![The winner screen: Winner over the winner's name in blue and the line Held the Flag for 2:31](/screenshots/hud/transition-winner.webp)
:::

::: details Winner's key players
![The winner screen's key players: two names, each in its color over its style line](/screenshots/hud/transition-awards.webp)
:::

::: details MVP
![The MVP screen: Most Valuable Player over the player's name in blue](/screenshots/hud/transition-mvp.webp)
:::

::: details Loading
![The loading card: Dead Drop, Free Roam Event and a line of text](/screenshots/hud/transition-loading.webp)
:::

```lua
local hud = NativeHud.Show({
    transition = {
        screen = "winner",
        visible = false,
        gamerTag = "Winner",
        teamName = GetPlayerName(PlayerId()),
        teamNameColor = "COLOR_NET_PLAYER1",
        info = { "Held the flag for 2:31" },
    },
})

-- A moment later, fade the text in
hud:SetTransition({ visible = true })
```

`screen` picks the screen, and the other keys fill its fields. `hud:SetTransition(keys)` merges
keys, so another screen can show with the fields it shares; a key set to `false` is cleared
(`visible = false` hides the text instead), and `hud:SetTransition(false)` takes the screen off.

| Key | Type | Meaning |
| --- | --- | --- |
| `screen` | string | `playerIntro`, `teamIntro`, `playerOutro`, `winner`, `mvp`, `loading` or `matchCompletion`, or a lobby screen: `gameMode`, `ready`, `countdown` or `lobbyCompletion`. Without it nothing shows. |
| `visible` | boolean | Whether the screen's text shows. The winner screen fades it in when it turns `true` and out when it turns `false`. `true` when left out. |
| `gamerTag` | text | The big name: the player on the intros, outro and MVP screen, the title over the winner's name on the winner screen. |
| `gamerTagColor` | color | The name's color on the MVP screen. |
| `teamName` | text | The line under the name: the posse or team on the intros, the winner's name on the winner screen. |
| `teamNameColor` | color | Its color. |
| `mvpTitle` | text | The MVP screen's title. |
| `info` | list of text | Up to four lines: the outro's results, the first line under the winner. |
| `keyPlayers` | list | Up to four players at the top right of the winner screen, each `{ name, color, style }`, `style` being the line under the name. |
| `largeHeader`, `subHeader`, `body` | text | The loading card's title, subtitle and text. |
| `completionTitle`, `completionSubtitle` | text | Match completion's and the game mode card's title and the line under it (the map); the ready card shows the title. |
| `modeDescription` | text | The game mode card's line under the map. |
| `modeIcon` | string | The game mode card's icon at the bottom right: a texture name in `mp_lobby_textures`. |
| `modeBackground` | image | The game mode card's full-screen background, `{ dictionary, texture }`. Hidden while left out. The game's card draws it over the title, map and description (only the icon stays on top), so show it only once the texts have been read, or leave it out. The background shows once its dictionary has loaded; a texture the loaded dictionary lacks still counts as shown and draws nothing, so check the texture's name. A dark one, such as `pm_background` / `PAUSE_BACKGROUND` (the pause menu's paper), makes a dark card with the icon; `SCOREBOARD_BG_1A` and the ink splashes of `mp_lobby_textures` are white. |
| `countdown` | text | The number on the lobby countdown. |

Which fields each screen shows:

| Screen | Fields |
| --- | --- |
| `playerIntro`, `teamIntro` | `gamerTag`, `teamName`, `teamNameColor` |
| `playerOutro` | `gamerTag`, `info` (four lines) |
| `winner` | `gamerTag`, `teamName`, `teamNameColor`, `info` (the first line), `keyPlayers` |
| `mvp` | `mvpTitle`, `gamerTag`, `gamerTagColor` |
| `loading` | `largeHeader`, `subHeader`, `body` |
| `matchCompletion`, `lobbyCompletion` | `completionTitle`, `completionSubtitle` |
| `gameMode` | `completionTitle`, `completionSubtitle`, `modeDescription`, `modeIcon`, `modeBackground` |
| `ready` | `completionTitle` |
| `countdown` | `countdown` |

The ready and match completion cards draw an ink strip at the right, with no text on it.

To fade a screen's text in, show it with `visible = false`, turn it `true` later, and turn it
`false` before you take the screen off. The example's `/huddemo transitions` plays every screen
like this.

### Lobby screens

::: details Game mode card
![The game mode card: Shootout over Valentine and the line The team with the most kills when time runs out wins., with the gold bars icon at the right](/screenshots/hud/transition-game-mode.webp)
:::

::: details Countdown
![The lobby countdown: GO in a white circle](/screenshots/hud/transition-countdown.webp)
:::

`gameMode`, `ready`, `countdown` and `lobbyCompletion` come from the lobby's own flow block,
which native-hud loads in place of the match one while one of them shows. They link to each
other, so going from the game mode card to the ready card and the countdown swaps the screen in
place. `visible` doesn't apply to them: their text always shows. `lobbyCompletion` is the same
card as `matchCompletion`, reached from the other lobby screens.

```lua
local hud = NativeHud.Show({
    transition = {
        screen = "gameMode",
        completionTitle = "Shootout",
        completionSubtitle = "Valentine",
        modeDescription = "The team with the most kills when time runs out wins.",
        modeIcon = "LEADERBOARD_GOLD",
    },
})

hud:SetTransition({ screen = "countdown", countdown = 3 })
```

The countdown reads the same text as the [countdown splash](#countdown-splash): while a splash
shows, its text wins.

## Corona title

![The corona prop's title card reading Races over 4 of 8 Players, with the player standing beside it](/screenshots/hud/corona.webp)

```lua
local hud = NativeHud.Show({
    corona = { gameMode = "Races", playerCount = "3 of 8 Players" },
})
hud:SetCorona({ playerCount = "4 of 8 Players" })
```

| Key | Type | Meaning |
| --- | --- | --- |
| `gameMode` | text | The mode's name. |
| `playerCount` | text | The line under it. |

The title card isn't drawn on the screen: the game draws it on its corona prop
(`mp001_s_mpcorona01x`), the ring that marks a series on the map. Place the prop where you want
the title. Every corona prop shows the same title. `/huddemo corona` places a prop ahead of the player.

## With the rest of the HUD

The match screens are parts of the one HUD: showing another HUD, `hud:Hide()` or the resource
stopping takes them off with the rest. A HUD can show only match screens: leave `layout` out.
`hud:Get("transition")` (or `hud:GetTransition()`) gives a copy of a part as the HUD shows it.
