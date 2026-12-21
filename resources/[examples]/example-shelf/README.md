# Shelf Example

A tour of every Native Shelf feature, written only against the public API: the Valentine general store's shelves stocked with seven goods (bread rolls, biscuits, crackers, peaches, sweet corn, baked beans, pomade) at their prices, with the Browse, Examine and Buy prompts, a sale with old prices on the examine card, dimmed Buy prompts and an ammo line. It prints what the player examines, buys, takes, steals or puts back, and charges, gives and adds bounty for nothing.

## Setup

```
ensure native-lib
ensure native-shelf
ensure example-shelf
```

## Commands

| Command | What it does |
| --- | --- |
| `/shelf` | Stocks the store (its goods' entity sets) and puts the player in buy mode: walk up to the goods. |
| `/shelf steal` | Steal mode: the goods show Steal. |
| `/shelf take` | The game's own mode: the goods show Take. |
| `/shelf sale` | Halves every price; the examine card's footer shows the old price. Again to end the sale. |
| `/shelf lock` | Dims every Buy (or Steal, Take) prompt. Again to undim them. |
| `/shelf ammo` | Adds a "12/50" ammo line to the sweet corn can's examine card. Again to take it off. |
| `/shelf off` | Takes every good and the mode back: the goods show no prompt. |
