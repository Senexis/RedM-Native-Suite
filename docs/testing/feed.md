# The feed messages, round 3

Round 1 (see [in-game-results.md](../notes/in-game-results.md), Feed 1) saw the shards, the
mission name, the reticle messages, the transactions, the plain and app toasts, `now`, the help
notice and the warning with its buttons. Round 2 (Feed 2 and 3) timed the alert's held buttons
(between 1.5 and 1.7 seconds) and passed the other alerts, the rank-up and dual-layer toasts,
`shard3`, a toast waiting behind the map and stopping the example mid-run. FD4 and FD46, which
failed in round 2 (id 0 each), passed after the fix (Feed 4). FD45 needs the game's voice chat
setting, by hand. The
round also tries the ticker line (FD55). The
second half still tries the parameters nobody has named, with `/test_feed` (removed after this
round).

## Setup

Update `native-lib` and `example-feed` from `main`, then:

```
ensure native-lib
ensure example-feed
```

`/feeddemo` lists the demos. Report each step's ID with what you saw; screenshots help (where it
sits, the icon, the font).

## Left from rounds 1 and 2

| ID | Do | Expect |
| --- | --- | --- |
| FD14 | `/feeddemo event`, then hold the interact key (F1) while it shows | The toast shows, marked high priority. Watch F8: a `UI event on example_feed` line means the prompt's event arrives (the shop never saw `FEED_MESSAGE_INTERACTED`). Note the event, int and hash printed. |
| FD13 | `/feeddemo app`, then hold F1 while the prompt shows | Holding opens the rewards app. Say if nothing opens. |
| FD16 | `/feeddemo collector`, then hold the interact key | A toast whose prompt opens the collector's bag at the weekly collection. Say what opens. |
| FD17 | `/feeddemo naturalist`, then hold the interact key | A toast; say whether the prompt opens the naturalist app, and what changes from FD12. |
| FD45 | `/feeddemo voice`; then turn on Settings, Audio, Voice Chat (if the setting shows) and again | With voice chat off: id 0 and a line saying to turn it on (the voice chat channel posts only while `audio.voice.voiceChatEnabled`). With it on: "Arthur Morgan" in blue with a speaker icon; note where it sits, and say whether the setting shows at all. |
| FD24 | `/feeddemo locked` | An alert with no button; nothing closes it, and it goes by itself after 5 seconds. Say whether the game's controls were blocked while it showed. |
| FD40 | Type `/feeddemo warning` and press Enter to send it | The alert stays: the Enter that sent the command comes in its first 250 ms and doesn't count. A second Enter answers it. |
| FD54 | `/feeddemo dual`, then `dual2` | "Dual Layer / An icon over a background"; after about 1.5 s the second line scrolls and still reads "An icon over a background", never empty. |
| FD1 | `/feeddemo shard`, `shard2` | How long each stays (FD2 says 5 seconds; `shard3` went between 6 and 10 seconds, with no icon space on either line). |

## The ticker

| ID | Do | Expect |
| --- | --- | --- |
| FD55 | `/feeddemo ticker` | "A ticker line at the bottom left" shows at the bottom left and goes by itself after about 5 seconds (the demo passes 5000 ms; the library's default is 3 seconds). F8 prints the ticker's id (not 0). `/feeddemo off` while it shows: say whether it goes off at once (taking a ticker off early is unverified). Say where it sits, how long it stays and whether it queues behind other messages. |

## Unknown parameters

`/test_feed <kind> [data|display|flag <slot> <value>]...` posts one message with any slot set
(slots counted from 1). Kinds: `toast`, `dual`, `tip`, `rankup`, `transaction`, `shard`,
`shard3`, `update`, `mission`, `reticle`, `warning`, `error`, `death`. Compare each with the plain one
(`/test_feed toast` and so on).

| ID | Do | Look for |
| --- | --- | --- |
| FD29 | `/test_feed transaction data 4 1` and `/test_feed shard data 4 1` | Any change from slot 4 on these. |
| FD30 | `/test_feed toast display 1 0`, then `/test_feed toast display 1 1` while other toasts queue (`/feeddemo all`) | Display slot 1 (1 only on invite toasts): does 1 jump the queue, stay longer or look different? |
| FD31 | `/test_feed toast display 8 0` and `/test_feed dual display 10 0` | Display slot 8 (10 on the dual toast; the scripts pass 0 with a ped headshot icon): does the icon go missing? |
| FD32 | `/test_feed rankup display 8 0` | The rank-up toast's last display slot (always 1): what changes? |
| FD33 | `/test_feed toast flag 1 0`, then `flag 2 0` | What each trailing boolean does on a toast. |
| FD34 | `/test_feed shard3 flag 1 0`, `flag 2 0`, `flag 3 0` | The three-text shard's booleans. |
| FD35 | `/test_feed reticle flag 1 0`, then `/test_feed mission flag 1 0` | Races pass 0 here: any change? |
| FD36 | `/test_feed toast data 8 1`, then `data 9 1` | Data slots 8 and 9 (never set in the scripts). |
| FD37 | `/test_feed warning data 3 4` | The alert's slot 3 (4 on the story's mission-fail screen). |
| FD38 | `/test_feed warning display 1 1`, then `display 2 1` | The warning's first two display slots. |
| FD43 | `/test_feed tip` | The shop robbery tip toast: say how it differs from `/test_feed toast`. |
| FD44 | `/test_feed warning display 2 2` | The warning's display slot 2 (2 on one jail warning): any change? |

## What to send back

- The IDs that didn't go as expected, with what you saw, and screenshots of FD16, FD17, FD24
  and FD45.
- FD14's printed event line, if any.
- For FD29-FD38, FD43 and FD44, what each slot or flag changed (or "no change").
- Any `SCRIPT ERROR` or `[ExampleFeed]` warning lines from F8.
