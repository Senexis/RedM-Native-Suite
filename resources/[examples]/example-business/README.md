# Business Example

A tour of every Native Business feature, written only against the public API: the trader, stew pot and moonshine boards with sample stock, short plays that change a board over time, and the trader's menu over a small business that runs while it is open.

## Setup

```
ensure native-lib
ensure native-business
ensure example-business
```

## Commands

| Command | What it does |
| --- | --- |
| `/businessdemo` | Lists the boards and the plays in the F8 console. |
| `/businessdemo trader` | The trader: materials with a preview behind them, goods past the small delivery's divider. |
| `/businessdemo halted` | The trader out of materials: both bars red and production halted. |
| `/businessdemo stew <quality>` | The camp stew pot at a quality: `base`, `low`, `medium`, `high`, `best` or `daily`. |
| `/businessdemo moonshine` | The moonshiner: a half-full still, Wild Cider, bottles past the medium delivery's divider. |
| `/businessdemo production` | A trader's run: materials turn into goods until production halts, then a delivery empties the goods. |
| `/businessdemo distilling` | A moonshiner's run: a flavor's time bar fills, then the mash turns into bottles. |
| `/businessdemo flavors` | Every moonshine flavor in turn. |
| `/businessdemo off` | Hides the board. |
| `/traderdemo` | Opens the trader's menu (or closes it), with the trader board beside it. Donate adds materials and restarts production, as does Order Supplies; production turns materials into goods every second until the materials run out (it idles while the goods are full), and a delivery sells up to a medium wagon's 50 goods. Focusing Production while it is halted shows the supplies' price, $2.00 struck from $2.50, with a rank 4 badge (`price.rank`). |
| `/traderdemo reset` | Puts the business back: 20 materials, 30 goods, production halted. |
