# Rank Example

A tour of every Native Rank feature, written only against the public API: ranks set from the client and the server, XP that fills the bar and ranks the player up, the top rank, and a header of its own. The bar is part of the game's weapon wheel: hold the wheel open to see it.

## Setup

```
ensure native-lib
ensure native-rank
ensure example-rank
```

## Commands

| Command | What it does |
| --- | --- |
| `/rankdemo` | Lists the demos in the F8 console. |
| `/rankdemo show` | Rank 12, 3,000 of the rank's 12,000 XP. |
| `/rankdemo gain` | XP comes in for ten seconds and the player ranks up twice. |
| `/rankdemo simple` | XP that counts from 0 at each rank: rank 3, 40 / 100 XP. |
| `/rankdemo top` | The top rank: a full meter and a faded header. |
| `/rankdemo prestige` | A header of the example's own, "Prestige 2", in place of the game's. |
| `/rankdemo server` | The server sets the rank with `NativeRank.SetFor`; again adds 750 XP. |
| `/rankdemo off` | Clears the example's rank: the bar goes back to rank 1 with the player's name. |
