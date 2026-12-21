# Introduction

`native-leaderboard` shows the game's own match leaderboard: the standings players look at during
a match, the results screen after it (winner, MVP, gold, cash and XP, the like and dislike vote,
prompts), and the small leaderboard at the top left of the HUD. No NUI: only the game's UI files.

![The results screen: the winner over the Showdown list of eight players with their awards, kills, deaths and score, the gold, cash and XP rewards, the MVP, the Next match in timer and the vote and other prompts](/screenshots/leaderboard/results.webp)

## How it works

- There is one board at a time, because the game has one leaderboard. Making a board replaces the
  one before, whichever resource made it. See [Screens](/leaderboard/board/screens#one-board-at-a-time).
- A board is data first. `NativeLeaderboard.Create` writes it; it shows when you
  [open](/leaderboard/board/screens) one of its screens, while the player
  [holds the leaderboard key](/leaderboard/board/screens#holding-to-look), or in the
  [HUD](/leaderboard/board/screens#the-mini-leaderboard).
- [Rows](/leaderboard/board/rows) are teams, players and blanks, in the order you give them; give
  them ids to change one later with `board:SetRow`.
- The board only writes what changed, and fills the game's list again only when its rows' order
  changes, so updating a score every second is cheap.

## Parts

| Part | Is | Page |
| --- | --- | --- |
| `title`, `titleColor` | The heading above the list. | [Rows](/leaderboard/board/rows#title-columns) |
| `columns` | Up to five column titles. | [Rows](/leaderboard/board/rows#title-columns) |
| `rows` | Teams, players and blanks. | [Rows](/leaderboard/board/rows) |
| `results` | The results screen's winner, MVP, rewards, vote and prompts. | [Results](/leaderboard/board/results) |
| `mini` | The HUD's mini leaderboard. | [Screens](/leaderboard/board/screens#the-mini-leaderboard) |
| `hold` | The standings show while the player holds the leaderboard key. | [Screens](/leaderboard/board/screens#holding-to-look) |
| `cursor`, `focused` | A highlight the player moves over the player rows, and the row it is on. | [Screens](/leaderboard/board/screens#the-cursor) |
| `interrupts` | Checks that keep its screens from opening, or close them. | [Screens](/leaderboard/board/screens#interrupts) |
| `onAction` | A function that hears the results' prompts and the cursor's moves. | [Results](/leaderboard/board/results#actions) |

Texts are plain strings, numbers, or a game text from `NativeLeaderboard.GetGameText(key)`.
Colors are names from the game's palette (`"COLOR_BLUE"`, `"COLOR_NET_PLAYER4"`, ...) or their
hashes.

## Where to go next

- [Installation](./installation) to get it running.
- [Quick Start](./quick-start) for your first board.
