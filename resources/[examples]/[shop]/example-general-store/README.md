# General Store Example

A general store: goods on tabs, a quantity picked with left and right, stock that runs out, a sale, and a wallet that prices are checked against. Names, descriptions, images and effects come from the game's item database; the prices and the stock are set here. The wallet and the stock live in a store (`NativeShop.CreateStore`) that every row's changing keys read, so buying one good updates every row by itself, and Buy says what it bought on its row. The texts that count are in `locales/en.lua`.

## Setup

```
ensure native-shop
ensure example-general-store
```

`/general_store` opens it. The command, the starting cash and the stock are in `client/config.lua`.
