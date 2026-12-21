# example-rewards

Shows `native-rewards` on a server. native-rewards only shows the pass, ranks, rewards and tile it
is given, so this example does everything else: its server runs the pass's dates, keeps each
player's XP, VIP track and claimed rewards (in its KVP), a wallet (cash, gold) and an inventory in
memory, and decides every claim, rank bought and VIP track bought. Its client sets the pass and
every property from that state (the title, the total line, each rank's ruler, bar and line, each
reward's lock, tick, prompt, tooltip and price line, the purchase page's buy prompt) and the pause
menu's tile (the rank, the VIP look, the countdown, "Coming Soon" and "Closed"), answers the app's
`claim`, `skip` and `buyVip` events, showing the server's refusal on the page, and shows the toasts
when the server says a rank was reached or the pass starts.

The pass has twenty ranks (500 XP for rank 1, 100 more for each rank after), a VIP track for 25
gold and ranks at $5 each. Every fifth rank's free reward is cash handed out by itself, and every
fourth rank's second VIP reward is handed out by itself once you have the VIP track; every other
reward is claimed from its prompt. Each reward shows the prompt for what you can do with it:
Claim when it is ready, Buy Example VIP Pass on a VIP reward while you don't have the VIP track,
Unlock Rank on a rank you haven't reached, and none once it is claimed or on an empty slot. The
pass, its XP and prices are in `config.lua`.

| Command | Does |
| --- | --- |
| `/rewards` | opens the season page |
| `/rewards vip`, `/rewards buy`, `/rewards info` | opens the VIP purchase page (back goes to the season page), the purchase page alone, or the pass's info |
| `/rewards <rank>` | opens the season page on a rank |
| `/rewards_admin xp <n>` | adds XP (negative takes it away), handing out the rewards it reaches |
| `/rewards_admin rank <n>` | sets your rank |
| `/rewards_admin vip [off]` | gives you the VIP track without paying, or takes it |
| `/rewards_admin money <cash> [gold]` | sets your wallet |
| `/rewards_admin reset [reward id]` | marks a reward unclaimed again, such as `3_free_1` or `4_vip_2`, or every reward |
| `/rewards_admin ends <days>` | moves the pass's end, in days from now (negative ends it) |
| `/rewards_admin starts <days>` | moves the pass's start, in days from now (positive hasn't started) |
| `/rewards_admin show` | prints your rank, XP, VIP, wallet, claims and inventory |

Add `@<player id>` to any admin subcommand to target another player. The admin command is
restricted: allow it with `add_ace group.admin command.rewards_admin allow`.
