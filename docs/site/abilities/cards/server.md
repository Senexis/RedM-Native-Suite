# Your Server's Rules

`native-abilities` only shows the page. Who owns what, what it costs, which ranks unlock it, how
cards earn progress and where it is saved are your server's. `example-abilities` shows one way;
read it as a starting point.

## The example's way

1. The server keeps each player's state, `{ rank, cards = { [id] = { tier, xp } }, loadout }`,
   in its KVP under the player's license, and a wallet in memory.
2. Its rules live in `config.lua`: each card's slot kind and rank, each tier's price and XP, the
   slots' ranks.
3. The client asks for the state when it starts and sets every card and slot from it: owned,
   tier, locked (when the rank is too low), the progress toward the next tier's XP, each tier's
   price, `ready` when the XP is there (native-abilities shows the game's "XP Required" when it
   isn't), and `affordable` from the wallet the server sends with the state.
4. Each action event asks a server callback (`NativeLib.Server`, with a per-player queue and rate
   limit). The server checks the card, rank, price and XP, charges the wallet, saves, and sends the
   new state, which the client sets. A refusal's reason goes to `event:Refuse`.

Because the server decides and the client only shows, a modified client can't give itself cards:
it can change what its own page shows, never what the server saved.

## Another player's loadout

`/abilities view <id>` asks the server for the other player's state, sets the cards to it, and
opens the page with `remote`, which shows the loadout as theirs, to look at only. When the page
closes, the example sets the player's own cards back.

```lua
apply(theirState)
NativeAbilities.Open({ remote = theirName })
```

## Applying the effects

`native-abilities` doesn't run the cards' effects. Apply them where
your server changes the loadout, as the example's `equip` and `unequip` callbacks do.
