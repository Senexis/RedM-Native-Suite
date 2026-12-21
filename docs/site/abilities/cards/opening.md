# Opening the UI

## From the game

When the game opens its own Abilities page (from its wheel or pause menu), the resource fills it
with the cards and slots as they are set, with no call needed. `NativeAbilities.Open` launches it
with the game's wheel entry (`FromWheel`), and another player's loadout with the player menu's
(`FromPlayerMenu`); both load the page's "Ability Cards" title.

## From a client script

Load the client API with `client_script "@native-abilities/client/api.lua"`. It defines
`NativeAbilities` on the client.

| Call | Does |
| --- | --- |
| `NativeAbilities.Open(options?)` | Opens the page on the cards and slots as they are set. Returns `false` and a reason when it can't open. |
| `NativeAbilities.Close()` | Closes it. |
| `NativeAbilities.IsOpen()` | Whether it is open. |

| Option | What it does |
| --- | --- |
| `remote` | A name: shows the loadout as that player's, to look at only, with no prompts. Set the cards and slots to theirs first (see [Your Server's Rules](/abilities/cards/server#another-player-s-loadout)). |
| `interrupts` | Changes which of the [interrupts](/lib/guide/interrupts) in `NativeLib.GetInterrupts()` apply for this open: a table of check to mode, or `false` to turn them all off. |

```lua
local ok, reason = NativeAbilities.Open()
```

`Open` refuses with `"open"` when it is open already, `"busy"` when another UI app is up (the game
decides that), an interrupt's name such as `"dead"` while one holds, `"disabled"` while a resource
has turned the suite's UIs off, or `"stopped"` while `native-abilities` doesn't run.

## From the server

```lua
NativeAbilities.OpenFor(player)
NativeAbilities.CloseFor(player)
```

`OpenFor` takes the same options as `Open`, and opens on the cards and slots the player's client
has set.

## In the UI

Everything the player sees is the game's own UI and text: the footer gives the game's text for
what is focused (or the `footer` you set), and a handler's refusal shows in the footer as a
warning. Buy and Upgrade are the game's hold prompts, so there is no extra confirm.

![The Combat Abilities browser with three owned cards, card backs for the rest, and the game's footer and prompts](/screenshots/abilities/passive-cards.webp)
