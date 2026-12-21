# Honor Example

A tour of every Native Honor feature, written only against the public API: levels, held and timed shows, a walk along the bar, and honor points kept on the server.

## Setup

```
ensure native-lib
ensure native-honor
ensure example-honor
```

## Commands

| Command | What it does |
| --- | --- |
| `/honor` | Lists the commands in the F8 console. |
| `/honor <1-16>` | Sets the level: the icon moves there and the bar shows for a few seconds. |
| `/honor quiet <1-16>` | Sets the level without showing the bar. |
| `/honor value <points>` | Turns points from -100 to 100 into a level, prints it and sets it. |
| `/honor walk` | Holds the bar up and walks the icon from 1 to 16 and back. |
| `/honor show [ms]` | Shows the bar for `ms`, or until `/honor hide`. |
| `/honor hide` | Hides the bar this example showed. |
| `/honor clear` | Clears the level back to the game's own. |
| `/honor_points <points>` | Adds honor points on the server (from -100 to 100 in all), which sets your level through the server API. |
