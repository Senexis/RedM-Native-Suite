# example-abilities

Shows `native-abilities` on a server. native-abilities only shows the cards and slots it is
given, so this example does everything else: its server keeps each player's rank, cards, tiers,
XP and loadout (in its KVP), keeps a wallet in memory and decides every buy, upgrade, equip and
unequip. Its client sets every card and slot property from that state (owned, tier, rank, locks,
the progress bar's min, max and value, each tier's price and readiness) and answers the app's
`buy`, `upgrade`, `equip` and `unequip` events, showing the server's refusal in the footer.

| Command | Does |
| --- | --- |
| `/abilities` | opens the abilities app |
| `/abilities view <id>` | opens another player's loadout to look at |
| `/abilities_admin rank <n>` | sets your rank (slots unlock at 10, 20 and 40) |
| `/abilities_admin xp <n> [card]` | adds XP to a card, or to every equipped card |
| `/abilities_admin money <cash> [gold]` | sets your wallet |
| `/abilities_admin give <card> [tier]`, `take <card>`, `tier <card> <n>` | changes your cards |
| `/abilities_admin free`, `gold` | makes every card free, or priced in gold |
| `/abilities_admin show` | prints your rank, wallet and cards |

Add `@<player id>` to any admin subcommand to target another player. The admin command is
restricted: allow it with `add_ace group.admin command.abilities_admin allow`.
