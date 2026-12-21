# Your Server's Rules

`native-roles` only shows the screens. What a rank costs, which rewards a rank brings, who owns
which role and item, what they cost and where it is saved are your server's. `example-roles`
shows one way; read it as a starting point.

## The example's way

1. `config.lua` has the roles: their style or name, rank count, XP per rank, rewards (and what
   each hands out), kit items with their prices and tokens, and a locked role's unlock price.
2. The server keeps each player's state per role, `{ xp, unlocked, given, owned, seen }`, in its
   KVP under the player's license, and a wallet (cash, gold, tokens) and an inventory in memory.
3. The client adds the roles when it starts, asks for the state, and sets every property from it:
   the lock and star, the rank, the card's bar toward the next rank, each rank's status, meter and
   `given`, each kit item's `unlocked` and `owned`, the total line and the unlock price. The
   server sends the wallet with the state, so the client grays out the unlock prompt
   (`unlockEnabled = false`) while the player can't pay for it. The star goes when the player opens
   the role's page (the `page` event): the first card has the focus as soon as the app opens.
4. Each action event asks a server callback (`NativeLib.Server`, with a per-player queue and rate
   limit). The server checks the rank, the price and the wallet, charges, saves, and sends the new
   state, which the client sets. A refusal's reason goes to `event:Refuse`.
5. When the server adds XP and the player reaches a rank, it hands out the rank's reward and tells
   the client, which calls `role:ShowRankUp(rank)`.

Because the server decides and the client only shows, a modified client can't give itself
anything: it can change what its own screens show, never what the server saved.

## Progress that isn't XP

The bars and meters are a minimum, a maximum and a value, so they show whatever your server
counts. The example's rank meters use each rank's XP range (`progressMin` is the XP of the ranks
before it, `progressMax` the XP that completes it, `progress` the player's XP), so the meter fills
itself from one number.

```lua
role:SetProgressMin(0)
role:SetProgressMax(5)
role:SetProgress(medals)
role:SetProgressText(("%d of 5 Medals"):format(medals))
```
