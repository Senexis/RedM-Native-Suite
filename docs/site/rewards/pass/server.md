# Your Server's Rules

`native-rewards` only shows the page. When a season starts and ends, what a rank costs in XP, who
reached which rank, who has the VIP track, what is claimed, what everything costs and where it is
saved are your server's. `example-rewards` shows one way; read it as a starting point.

## The example's way

1. `config.lua` has the pass: its names, XP per rank, the VIP track's and a rank's price, and each
   rank's rewards with what each hands out (and `claim = false` for those it hands out by itself).
2. The server keeps the pass's dates, and each player's state, `{ xp, vip, claimed, seen, pass }`,
   in its KVP under the player's license, with a wallet (cash, gold) and an inventory in memory.
   `pass` is the pass's number: setting a new start makes a new pass, and a state for an earlier
   one starts over.
3. The client sets the pass when it starts, asks for the state, and sets every property from it:
   the VIP track, the title and total line, each rank's ruler, bar and line, and each reward's lock,
   tick, prompt, prompt text, tooltip and price line. A prompt the wallet can't pay for is
   disabled. While the pass doesn't run it clears it.
4. It sets the tile too: the player's rank in the VIP color, a countdown in the tooltip near the
   end, "Coming Soon" before the start and "Closed" after the end, written again every 30 seconds.
5. Each action event asks a server callback (`NativeLib.Server`, with a per-player queue and rate
   limit). The server checks the dates, the rank, the track and the wallet, charges, hands out,
   saves, and sends the new state, which the client sets. A refusal's reason goes to
   `event:Refuse`.
6. When the server adds XP and the player reaches a rank, it hands out the rewards that need no
   claim and tells the client, which calls `pass:ShowRankUp(rank)`. The first time a player sees
   the pass, the client calls `pass:ShowNewPass()`.

Because the server decides and the client only shows, a modified client can't give itself
anything: it can change what its own page shows, never what the server saved.

## Progress that isn't XP

The bars are a minimum, a maximum and a value, so they show whatever your server counts. The
example's ranks use each rank's XP range (`progressMin` is the XP of the ranks before it,
`progressMax` the XP that completes it, `progress` the player's XP), so each bar fills itself from
one number.

```lua
local rank = pass:GetRank(1)
rank:Set({ progressMin = 0, progressMax = 5, progress = medals })
rank:SetProgressText(("%d of 5 Medals"):format(medals))
```
