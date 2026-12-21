# Weapon Locker Example

A tour of every Native Locker feature, written only against the public API: the game's weapon locker with a sample set of guns and bows, every move printed to the F8 console, a "before" handler that cancels a move, and a locker the server opens and decides.

## Setup

```
ensure native-lib
ensure native-locker
ensure example-locker
```

## Commands

| Command | What it does |
| --- | --- |
| `/locker` | Opens the locker with eight weapons: a Cattleman as your sidearm, a Carbine on your shoulder and a bow on your back, two on your horse and three in the locker (a second Cattleman among them, so both show the club and diamond marks). Each move prints to the F8 console and is kept for the next open. Storing your last long arm out of the locker is canceled. |
| `/locker nohorse` | The same, with no horse nearby: Stow on your horse is off. |
| `/locker nooffhand` | The same, without the off-hand holster: no Equip Off-Hand Sidearm prompt. |
| `/locker equipped` | Opens on the Equipped tab. |
| `/locker server` | The server opens the locker with its own set of weapons and decides each move. It refuses to store the Varmint Rifle, and the footer says why. |
