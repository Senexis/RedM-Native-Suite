# Feed Example

A tour of the game's feed messages through `NativeLib.Feed`: shards, game updates, mission names,
reticle messages, voice chat, notices, tickers, transactions, every toast kind, rank-up toasts, sticky
alerts and the channel calls. Each demo is
one call; read `client/demos.lua` for the options it uses.

## Setup

```
ensure native-lib
ensure example-feed
```

## Commands

| Command | What it does |
| --- | --- |
| `/feeddemo` | Lists the demos in the F8 console. |
| `/feeddemo <name>` | Posts one demo, such as `/feeddemo shard3` or `/feeddemo warning`. |
| `/feeddemo all` | Posts every demo but the alerts, one every 4 seconds. |
| `/feeddemo off` | Takes every message and alert it posted off the screen. |

| Demo | Message |
| --- | --- |
| `shard`, `shard2`, `shard3` | A shard with its heading alone, with one line and with two lines under it |
| `update` | A game update in red, over a native-hud timer it shows for 6 seconds (a game update shows only over a native-hud HUD; without native-hud it posts nothing) |
| `mission` | A mission's name |
| `reticle`, `reticle2` | A plain reticle message and one on its background |
| `voice` | Who is talking on voice chat (the game shows it only while Settings, Audio, Voice Chat is on) |
| `help` | A notice, found by its text with `Feed.FindHelp` and taken off after 3 seconds |
| `ticker` | A ticker line at the middle right, shown for about 3 seconds (it prints the ticker's id, and `/feeddemo off` takes it off early) |
| `clear` | Three toasts, then their channel cleared with `Feed.ClearChannel` |
| `cash`, `pelt`, `weapon`, `loss`, `long` | Transactions: a small icon, an inventory item's big icon with quality stars, a weapon's wide icon, a red loss, and a text that doesn't fit |
| `toast` | A plain toast with a gold icon and a second line |
| `app` | A toast whose prompt opens the rewards app |
| `event` | A toast whose prompt sends a UI event; the console prints what arrives for 15 seconds |
| `now` | A toast shown at once instead of queuing |
| `dual`, `dual2` | Dual-layer toasts: an ability card's icon on its tier's background, with the script's textures and with the `hud_toasts` ones |
| `collector` | A collector toast that opens the weekly collection |
| `naturalist` | A toast posted as the field guide's, opening the naturalist app |
| `rankup` | A rank-up toast with 5 on its badge |
| `warning` | A warning alert with Yes, No, and two held buttons (Retry, Exit); the console prints the one you press |
| `error` | An error alert with an OK button |
| `death` | A death alert with its sound |
| `countdown` | An error alert that counts down with `Feed.UpdateAlert`, then goes |
| `locked` | An alert with no button, taken off after 5 seconds |
