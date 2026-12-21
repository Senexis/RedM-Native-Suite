# Introduction

`native-rewards` shows a season pass rewards page on your server: five ranks per page, a free reward and two VIP rewards per rank, the VIP pages (buying the
VIP track, the welcome after it, and the pass's info), the pause menu's Progress tile, and the
toasts for a new pass and a rank reached.

![The rewards page on Ranks 1-5, with the free track, the locked VIP tracks and a focused reward ready to claim](/screenshots/rewards/pass.webp)

`native-rewards` only shows what your resource sets. The pass, each rank, each reward and the tile
are handles with a setter for every field the game's UI reads: locked, owned, the prompt and its
text, the bars, the ruler, the title, the tile's text and color, and so on. Nothing is worked out
from anything else, and there is no XP, clock, money or saving inside it. When the player does
something (claims a reward, buys ranks, buys the VIP track), your resource hears an event with the
handles and sets what changed, so your server decides every rule. `example-rewards` shows a whole
server built this way.

## Concepts

| Word | Meaning |
| --- | --- |
| **Pass** | What the page shows: its names, title, total line, the VIP track's state and the VIP pages. One pass shows at a time. |
| **Rank** | A column of the page, five to a page: its ruler number, the bar of its rewards and the line under them. |
| **Reward** | One of a rank's three slots (one free, two VIP): its icon, lock, tick, prompt and the lines while it is focused. |
| **Tile** | The pause menu's Progress tile: its pictures, text, color, tooltip and whether it opens the page. |
| **Handle** | What `NativeRewards.SetPass`, `pass:GetRank`, `rank:GetReward` and `NativeRewards.GetTile` give you: `reward:SetOwned(true)`, `rank:SetRulerEnabled(true)`, `tile:SetText("Rank 5")`. |
| **Event** | What the player did, with the handles it is about: `claim`, `skip`, `buyVip`, plus `focus`, `page`, `info`, `open` and `close`. |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) for a first pass.
- [The Pass, Ranks & Rewards](/rewards/pass/passes) for every property.
