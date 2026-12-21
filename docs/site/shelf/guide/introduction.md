# Introduction

`native-shelf` brings the game's own store shelves to life. In a store such as the Valentine
general store, the goods on the shelves are props the player can look at, pick up and examine.
Their prompts show only when a script answers for them. `native-shelf` answers for the goods
your resource adds. No NUI: only the game's own prompts and
cards.

- **The prompts** on each good: Browse, Examine and Buy with your price ("Buy ($0.25)", or a
  gold price), or Steal, or Take. Each prompt can be hidden or dimmed.
- **The examine card** (the `SHOP_BROWSING` app the game opens): its ammo line and its price
  footer, such as an old price struck through.
- **Events** when the player examines a good, puts it back, buys, takes or steals it.

## How it works

- Each good is a handle from `NativeShelf.AddItem(item, keys)`, by item name, with a setter for
  each key. Goods no resource added show no prompt. See
  [Items & the Store Mode](/shelf/pages/items).
- The store mode, `NativeShelf.SetMode("buy" | "steal" | nil)`, picks the prompts: Buy, Steal, or
  Take.
- `native-shelf` decides nothing: a buy only sends the `buy` event. Your handler charges the
  player and gives the item; a steal is yours to punish.
- Some of the shelf is out of the script's reach: the card's name, description and effect icons, and
  whether the player can afford a good. See [What the Game Keeps](/shelf/pages/limits).

## Where to go next

- [Installation](./installation) to set it up.
- [Quick Start](./quick-start) for a first good.
