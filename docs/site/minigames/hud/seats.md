# The Seats

The player stack sits at the bottom left of the screen, a row per seat, the first at the bottom.
Each row has the seat's picture, a line of text with a turn timer in its background, and either
its money or its hand: one or the other.

![The poker player stack: four bot seats with their money and lines (one folded and greyed out), and the player's seat at the bottom with the dealer icon and two cards](/screenshots/minigames/poker-seats.webp)

*Your seat at the bottom has `moneyVisible = false`, so its hand shows in place of its money.*

```lua
local seat = tableHandle:GetPlayer(2)
seat:Update({ visible = true, money = "$18.50", state = "$0.50, Called" })
```

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the seat shows | `true` or `false` | `false` |
| `enabled` | The row's look: enabled, or grayed out as for a folded player | `true` or `false` | `true` |
| `active` | The highlight that plays in and out on the seat whose turn it is | `true` or `false` | `false` |
| `current` | The seat whose turn it is: its shade fades out, the others' stay | `true` or `false` | `false` |
| `dealer` | The dealer icon, on the bottom-right corner of the picture | `true` or `false` | `false` |
| `state` | The line of text, such as **$0.50, Called** | A string or a [text value](/lib/building/texts) | `""` |
| `money` | The seat's money | A string or a text value | `""` |
| `moneyVisible` | Whether the money shows; when off, the hand shows in its place | `true` or `false` | `true`; `false` for fillet |
| `iconDictionary` | The picture's texture dictionary | A dictionary's name | `"minigames_hud"` |
| `icon` | The picture | A texture's name | `"avatar_generic"` |
| `turnTimer` | The turn timer's meter, a faint fill in the line's background: 0 to 100 full; -1 hides it | `-1` to `100` | `-1` |
| `turnTimerPulse` | The turn timer's pulse, looping while on | `true` or `false` | `false` |
| `background` | The hand's background (the fillet hand picture) | `true` or `false` | `false`; `true` for fillet |

The table HUD draws no prompts. Your resource makes its own prompts, as the example does.

## Tokens

`seat:GetToken(index)` gives a token in the seat's hand: a card, a domino or a life.
`tableHandle:GetCommunityCard(index)` gives a community card, the larger cards in the totals
stack. `seat:GetSecondToken(1)` gives the token of the seat's second hand, which the HUD shows
after the first; it is built the first time one of its keys is set.

![Two five finger fillet seats, each with five hand lives; the last life of the second seat is struck with a red cross](/screenshots/minigames/fillet-seats.webp)

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `texture` | A card or domino: its texture in the set | A texture's name; `""` shows none | `""` |
| `faceDown` | A card face down: the set's back shows in place of `texture`, which stays set to turn it face up again. Poker only: the domino sets and fillet have no back | `true` or `false` | `false` |
| `hand` | A life's hand picture | A texture's name | `FIVE_FINGER_HAND_1` to `_5` for fillet |
| `cross` | A life's cross, shown when it's struck | A texture's name | `FIVE_FINGER_STRIKE_1` to `_5` for fillet |
| `state` | A life's state: `"dim"` faded, `"lit"` full, `"struck"` faded with its cross | `"dim"`, `"lit"` or `"struck"` | `"dim"` |

| Game | Textures |
| --- | --- |
| Poker | `HEARTS_`, `DIAMONDS_`, `SPADES_` or `CLUBS_` with `2` to `10`, `J`, `Q`, `K` or `A`; `BACK`, the card back `faceDown` shows |
| Dominoes | `DOMINO_0_0` to `DOMINO_6_6`, the lower number first; no face down tile |
| Fillet | The lives use `hand`, `cross` and `state` |

```lua
seat:SetMoneyVisible(false)
seat:GetToken(1):SetTexture("HEARTS_A")
seat:GetToken(2):Update({ texture = "SPADES_K", faceDown = true }) -- shows the back
seat:GetToken(2):SetFaceDown(false) -- shows the king
tableHandle:GetCommunityCard(3):SetTexture("CLUBS_7")
tableHandle:GetPlayer(1):GetToken(5):SetState("struck") -- fillet
```
