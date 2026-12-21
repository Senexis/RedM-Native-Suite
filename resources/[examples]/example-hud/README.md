# HUD Example

A tour of every Native HUD feature, written only against the public API: every layout of the game's match HUD with sample parts, short plays that change the HUD over time, the countdown circle, the capitale counter, the bait counter you see while fishing, the score stack, and the match screens: the countdown splash, the transition screens and the corona's title card.

## Setup

```
ensure native-lib
ensure native-hud
ensure example-hud
```

## Commands

| Command | What it does |
| --- | --- |
| `/huddemo` | Lists the layouts and the plays in the F8 console. |
| `/huddemo <layout>` | Shows a layout with every part it has filled in, such as `/huddemo timerAvatars`. |
| `/huddemo race` | A race: the 3-2-1 countdown, then a stopwatch with hundredths, a lap meter that fills, and the wrong-way warning for a few seconds. |
| `/huddemo match` | A team match: a two-minute countdown that turns red under 30 seconds, scores that go up, and "Overtime" when time runs out. |
| `/huddemo tug` | A tug of war: the tug bar swings between the two sides. |
| `/huddemo duel` | A duel with no central block: "You" and "Rival" count up in the top right corner until one reaches 10. |
| `/huddemo circle` | The HUD's countdown circle: 5 down to 1 and "GO", a second each, as free roam events count down while a player is out of the area. |
| `/huddemo splash` | The countdown splash: 3, 2, 1 and Go in a white circle in the upper middle of the screen, a second each. |
| `/huddemo capitale` | The capitale counter: the game's capitale icon with a count that goes from 0/10 to 10/10, one a second, then goes away. |
| `/huddemo transitions` | Every transition screen in turn (loading card, player intro, team intro, player outro, winner, MVP, match completion, then the lobby's game mode card, ready card, countdown and match completion), each fading its text in, holding it and fading it out. |
| `/huddemo transition <screen>` | One transition screen, such as `/huddemo transition winner` or `/huddemo transition gameMode` (the game mode card: title, map, description and icon, then a dark background over them). |
| `/huddemo corona` | Places the game's corona prop six meters ahead and shows a series title on it, with a player count that goes up. |
| `/huddemo stack` | The score stack at the bottom right with one row of each kind: a posse score (two texts), a lap time and a stamina meter, each with its own colors. |
| `/huddemo standings` | A 30-second race in the score stack alone: four riders whose places change as they overtake, a lap time that counts up, and a stamina meter that drains, turns red when low and fills again. |
| `/huddemo bait` | Shows the bait counter with the tackle on the line: Bread Bait and how many are left. |
| `/huddemo bait next` | Puts the next bait or lure you have on the line. A lure shows no count and the lure icon. |
| `/huddemo bait cast` | Casts once: one bait is used up, and when it runs out the next tackle goes on the line. |
| `/huddemo bait refill` | Fills the tackle box back up. |
| `/huddemo bait rod` | Shows the counter only while you hold a fishing rod, as in the game. |
| `/huddemo bait hide` | Hides the bait counter. |
| `/huddemo off` | Hides the HUD, the score stack and the bait counter, and removes the corona prop. |
