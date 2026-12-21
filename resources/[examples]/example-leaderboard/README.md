# Leaderboard Example

A tour of every Native Leaderboard feature, written only against the public API: free-for-all and team standings, a live match that keeps the board and the HUD's mini leaderboard current, and the results screen with its vote and prompts.

## Setup

```
ensure native-lib
ensure native-leaderboard
ensure example-leaderboard
```

## Commands

| Command | What it does |
| --- | --- |
| `/leaderboard_example` | Lists the demos in the F8 console. |
| `/leaderboard_example showdown` | Free-for-all standings of eight players, open for ten seconds. Your row is highlighted, the leader has a crown blip and one player has a headset. The Up and Down arrow keys move the highlight over the players, and each move prints the row in the F8 console. |
| `/leaderboard_example teams` | Two teams, each with a team row that shows its totals, open for ten seconds. The highlight moves over the players as in showdown, skipping the team rows. |
| `/leaderboard_example live` | A minute-long match: scores change every two seconds, the mini leaderboard at the top left follows them, and holding the leaderboard key shows the standings. Players who died six times are crossed out. |
| `/leaderboard_example results` | The results screen: winner, MVP, gold, cash and XP, the like and dislike vote, and Play Again and Details prompts. Each prompt prints what it did in the F8 console. |
| `/leaderboard_example off` | Removes the board. |
