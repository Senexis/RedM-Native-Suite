# The Pass, Ranks & Rewards

`NativeRewards.SetPass(definition)` sets the pass the page shows, in place of the one before, and
gives its handle. Every key below is also a setter and getter on the handles:
`pass:SetVip(true)` is `pass:Set("vip", true)`, `pass:Set({ vip = true, title = "..." })` sets
several, and `pass:GetVip()` reads it back. A value of the wrong kind is refused with a warning.
The pass goes away when the resource that set it stops, and `NativeRewards.ClearPass()` clears it.

Each key goes to one field the game's UI reads; nothing is worked out from another key. Texts can
be strings or [game texts](/lib/building/texts), and images are `{ dictionary, texture }`.

## The pass

| Key | Default | Shows |
| --- | --- | --- |
| `name` | `"Rewards"` | The pass's name, in the resource's own texts and the toasts' title. |
| `vipName` | `"VIP Pass"` | The VIP track's name, in the resource's own texts. |
| `title` | `false` | The page's title; `false` shows `name`. |
| `moreInfo` | `false` | The info link's label; `false` is "{name} Info". |
| `tooltip` | `""` | The tooltip while no reward is focused, or the focused one has none. |
| `vip` | `false` | Whether the player has the VIP track: the page's VIP look and the VIP bars. |
| `rankCount` | `5` | How many ranks; the page shows them five to a page, rounded up. Up to 200. |
| `tabs` | `false` | A list of the pages' tab names; `false` is "Ranks 1-5" and so on. |
| `rulerStartText`, `rulerStartEnabled` | `"0"`, `true` | The ruler's first number on the first page (the rank before rank 1). |
| `totalText`, `totalVisible`, `totalEnabled` | `""`, `true`, `false` | The total line under the ranks, whether it shows, and whether it shows lit. |
| `color` | `"COLOR_WHITE"` | The toasts' title and icon color, one of the game's colors such as `"COLOR_VIP"`. |
| `toastImage` | the game's | The toasts' icon. |

## The VIP pages

The VIP pages are the purchase page, the welcome page after buying, and the pass's info. Each
text is `false` for the resource's own text, which fills in `{name}`, `{vipName}` and `{date}`
(`ends`). A text you set shows as it is.

| Key | Default | Shows |
| --- | --- | --- |
| `purchaseTitle`, `purchaseBody`, `purchaseText` | `false` | The purchase page's title, text and the line under it. |
| `welcomeTitle`, `welcomeBody`, `welcomeText` | `false` | The welcome page's. |
| `infoTitle`, `infoBody`, `infoText` | `false` | The info page's. |
| `ends` | `false` | The pass's end, as a text, for `{date}` in the resource's own texts; `false` is "the pass ends". |
| `purchaseImage`, `welcomeImage`, `infoImage` | the game's | Each page's background. |
| `gradientImage`, `logoImage` | the game's | The gradient and the logo over all three. |
| `buyText` | `false` | The purchase page's buy prompt; `false` is "Buy {vipName}". |
| `buyEnabled` | `true` | Whether the buy prompt can be used. |

![The purchase page: the club logo over Purchase Example VIP Pass and its text, the artwork at the right, and the prompt Buy Example VIP Pass for 25 gold](/screenshots/rewards/vip-purchase.webp)

![The info page: the club logo over Example Pass Info and its text, with the artwork at the right](/screenshots/rewards/info.webp)

## Ranks

`pass:GetRank(number)` gives a rank's handle, from 1 to `rankCount` rounded up to a page of five.
In `SetPass`, `ranks = { [number] = { rank keys, free = { reward keys }, vip = { { reward keys },
{ reward keys } } } }`.

![Five ranks with the ruler, the free rewards above two rows of locked VIP rewards, and the total line](/screenshots/rewards/track.webp)

| Key | Default | Shows |
| --- | --- | --- |
| `rulerText` | `false` | The rank's number on the ruler above the rewards; `false` shows the number. |
| `rulerEnabled` | `false` | Whether its number shows lit, as for a rank reached. |
| `progress`, `progressMin`, `progressMax` | `0` | The bar of the rank's three rewards: how far `progress` is from `progressMin` to `progressMax`. |
| `progressText` | `""` | The line under the rewards while one of the rank's rewards is focused. |
| `progressVisible` | `true` | Whether that line shows. |
| `progressEnabled` | `false` | Whether that line shows lit. |

## Rewards

`rank:GetReward("free")`, `rank:GetReward("vip")` and `rank:GetReward("vip", 2)` give the handles
of a rank's three rewards. Every slot is there: one without a label and icon shows empty. A
reward's handle has `rank`, `track` (`"free"` or `"vip"`) and `slot` (1, or 2 for the second VIP
reward).

![The focused reward's large picture, retail price line, name and tooltip](/screenshots/rewards/details.webp)

| Key | Default | Shows |
| --- | --- | --- |
| `label`, `description` | `false` | The focused reward's name and description. |
| `icon` | `false` | The slot's picture. |
| `image` | `false` | The large picture behind the page while it is focused. |
| `tooltip` | `false` | The tooltip while it is focused; `false` shows the pass's. |
| `priceText` | `""` | The line under its name while it is focused, such as a retail price. |
| `priceColor` | `"COLOR_WHITE"` | That line's color. |
| `priceLock` | `false` | Whether that line shows the lock. |
| `locked` | `false` | The slot's lock. |
| `owned` | `false` | The slot's tick. |
| `enabled` | `true` | Whether the slot shows lit. |
| `prompt` | `false` | The slot's prompt: `"claim"`, `"skip"`, `"buyVip"` or `false` for none. See [Player Actions](./actions). |
| `promptText` | `false` | The prompt's text; `false` is "Claim", "Unlock Rank" or "Buy {vipName}". |
| `promptEnabled` | `true` | Whether the prompt can be used. |

## The Progress tile

`NativeRewards.GetTile()` gives the pause menu's Progress tile's handle. It isn't written until a
resource sets it, and goes back to how it started when the resource that set it last stops.

| Key | Default | Shows |
| --- | --- | --- |
| `image` | the game's | The tile's picture. |
| `overlay`, `overlayVisible` | `false`, `false` | A picture over it, and whether it shows. |
| `vip` | `false` | The tile's VIP look. |
| `enabled` | `false` | Whether the tile opens the page. |
| `text`, `color` | `""`, `"COLOR_WHITE"` | The line on the tile, and its color. |
| `tooltip` | `""` | The tooltip while the tile is focused. While no resource set the tile, it says there are no active passes. |

## Toasts

| Call | Shows |
| --- | --- |
| `pass:ShowRankUp(rank, options?)` | The rank-up toast; its prompt opens the page on that rank. `options.text` replaces "You reached Rank {rank}." |
| `pass:ShowNewPass(options?)` | The new pass's toast. `options.text` replaces its text; `options.page` (`"vip"`, `"buy"` or `"info"`) is the VIP page its prompt opens, else the season page. |

Both are in the pass's `color`, with its `name` as the title.
