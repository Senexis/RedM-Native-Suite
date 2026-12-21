# What the Game Keeps

Parts of the two pages are filled by the game itself, not by any datastore field a script writes,
so `native-hub` can't change them.

| Part | Why |
| --- | --- |
| The hub's feed tiles (the large tiles and the tooltips under them) | They read the game's own `hubFeed` data, which the hub's flow fills from Rockstar's online feed. RedM has no feed, so they stay empty or show the game's defaults. |
| The balance tile | It reads `hubFeed` too, and selecting it waits for an answer from the game's code. |
| Whether the rewards tile is locked | The tile's lock, its darkening and whether it starts enabled come from the game's own progress data (`progress.Rewards.isUnlocked`), which the hub's launcher flow sets. The tile's `enabled` key only turns its prompt on or off. |
| More than six coupons on the hub tile | The coupons tile is made for six; the coupons page lists every coupon. |
| What the rewards tile opens | The hub's flow always launches the game's `rewards` app. [Native Rewards](/rewards/) fills it when it runs. |

## The game's own scripts

The hub and coupons apps start the game's own scripts for their pages (`hub` and `hub_offers`), which
write the same fields: the season tile, the coupons tile and the focused coupon's card. On a server
those scripts find no online data and write their empty values. `native-hub` writes the open page's
fields again every second, and the card again on the frame after each focus, so its values win; the
game's values may show for a moment when a page opens or the focus moves.
