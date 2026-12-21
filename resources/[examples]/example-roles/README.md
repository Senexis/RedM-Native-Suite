# example-roles

Shows `native-roles` on a server. native-roles only shows the roles, ranks and kit items it is
given, so this example does everything else: its server keeps each player's XP, unlocked roles,
given rewards, owned kit items and seen roles (in its KVP), a wallet (cash, gold, tokens) and an
inventory in memory, and decides every unlock and every kit item taken. Its client adds the roles
and sets every property from that state (the lock and star, the rank, the card's bar, each rank's
status, meter and tick, each item's lock and ownership, the total line), answers the app's
`unlock`, `claim`, `buy` and `tokens` events, showing the server's refusal as the tooltip, and
shows the rank-up toast when the server says a rank was reached.

| Role | Shows |
| --- | --- |
| `trader` | the game's Trader card, 20 ranks: cash every fifth rank, and kit items to claim (Apple), buy (Bandana, Fire Arrows), take with tokens (Lock Breaker), or either (Pocket Watch) |
| `collector` | the game's Collector card, locked: hold Unlock on its card to pay 15 gold |
| `lawman` | a role of the server's own, with its own name, tiers (Deputy, Marshal) and a $50 unlock |

The roles, their XP per rank, rewards and prices are in `config.lua`.

| Command | Does |
| --- | --- |
| `/roles` | opens the role cards |
| `/roles <role id>` | opens that role's page |
| `/roles_admin xp <role> <n>` | adds XP (negative takes it away), handing out the rewards it reaches |
| `/roles_admin rank <role> <n>` | sets your rank |
| `/roles_admin unlock <role> [off]` | gives you a locked role without paying, or takes it |
| `/roles_admin own <role> <item> [off]` | marks a kit item owned, or not |
| `/roles_admin seen <role> [off]` | marks the role as looked at, or not, so its card shows the star again |
| `/roles_admin money <cash> [gold] [tokens]` | sets your wallet |
| `/roles_admin show <role>` | prints your rank, XP, wallet, rewards, items and inventory |

Add `@<player id>` to any admin subcommand to target another player. The admin command is
restricted: allow it with `add_ace group.admin command.roles_admin allow`.
