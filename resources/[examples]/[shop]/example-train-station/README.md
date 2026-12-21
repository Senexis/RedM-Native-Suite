# Train Station Example

A train station ticket office: every station on region tabs, with the game's own names and descriptions, nearest first. The fare shows on each row and the distance in its tooltip; `refreshEvery` builds the rows again every second while the menu shows, so the distance, the fare and the order follow the player. Walk around with it open to see it. Select buys a ticket and travels there.

## Setup

```
ensure native-shop
ensure example-train-station
```

`/train_station` opens it, with walking on. The command, the fares and the fade time are in `client/config.lua`.
