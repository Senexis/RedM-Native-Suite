# Online Options & Jobs

## Online Options

`NativePlayerMenu.GetPage("options")`

| Key | Default | What it shows |
| --- | --- | --- |
| `respawnEnabled` | `true` | Respawn (a hold) |
| `voice` | none | The voice chat stepper |
| `session` | none | The session preference stepper |
| `passive` | none | The playstyle stepper |
| `emotesEnabled` | `false` | Emotes |
| `walkStylesEnabled` | `false` | Walking Style |
| `gunSpinningEnabled` | `false` | Gun Spinning |
| `hostility` | none | Hostility's value, at the right of its row; hidden without one |
| `hostilityColor` | `"COLOR_WHITE"` | Its color |
| `changeAppearanceEnabled` | `false` | Change Appearance (a hold, then the game's confirm alert) |
| `changeAppearanceNew` | `false` | Its new mark |
| `changeAppearanceSale` | `false` | Its sale mark |
| `image` | none | The details panel's picture, `{ dict, texture }` |
| `imageColor` | `"COLOR_WHITE"` | Its tint |
| `text` | `""` | The details panel's text; hidden when empty |
| `price` | none | The details panel's price footer: `{ cash = 5 }`, `{ gold = 2, was = 3 }`, with `rank`, `affordable`, `label` as the shop's price detail takes them; hidden without one |

A stepper is `{ values = { ... }, index = 1, label = ..., enabled = true, visible = true }`; its
label is the game's unless you give one. The emote, walk and gun spinning pages behind their rows
are [lists you fill](/playermenu/menu/lists); those rows start disabled.

The rows send `select` with `item` `"respawn"`, `"emotes"`, `"walkStyles"`, `"gunSpinning"`,
`"changeAppearance"` and, once the player confirms, `"changeAppearanceConfirm"`. Focusing a
stepper or Hostility sends `focus` with its key.

## Jobs

`NativePlayerMenu.GetPage("jobs")`: the page the root page's Quick Join row opens. Each playlist
has `<playlist>Visible` (shown at all) and `<playlist>Enabled` (not grayed), both `false` by
default.

| Playlist | Row |
| --- | --- |
| `hardcore` | Hardcore Series |
| `capture` | Takeover Series |
| `shootout` | Shootout Series |
| `featured` | Featured Series |
| `showdownSmall`, `showdown`, `showdownLarge` | Showdown Series Small, Showdown Series, Showdown Series Large |
| `elimination`, `eliminationLarge` | Elimination Series, Elimination Series Large |
| `race` | Race Series |
| `nominated` | Nominated Series |
| `story` | Story Mission On-Call |
| `onCall` | Series Playlist On-Call |
| `psn1`, `psn2`, `debug1`, `debug2`, `debug3` | The game's console and debug playlists |

| Key | Default | What it shows |
| --- | --- | --- |
| `image` | none | The details picture, `{ dict, texture }` |
| `socialClubVisible` | `false` | The Social Club prompt and the nominated series tip |
| `socialClubEnabled` | `false` | The Social Club prompt, usable |

Picking a playlist sends `select` with `item` the playlist, such as `"race"`.
