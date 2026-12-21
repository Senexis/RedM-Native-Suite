# Debugging

## Warnings

`NativeLeaderboard.Create` returns `nil` when it is called without a definition table.

## Debug mode

`setr native_leaderboard_debug 1`, or `NativeLeaderboard.SetDebug(true)` for your resource's
calls, also warns about things that work but are probably not meant: unknown parts and results
keys, rows that aren't tables, `stats` that aren't a list, more than five columns, `SetRow` for a
row the board doesn't have, a cursor sent to a row that isn't a player, and calls on a board that
was replaced or removed.

## Tracing

`setr native_leaderboard_trace 1` prints why holding the leaderboard key didn't open the
standings, and results events the board has no action for.

## The state command

`/native_leaderboard state` prints which resource owns the board, how many player, team and
blank rows it has, which screen is open (and whether the hold key opened it), the vote, and
whether the mini leaderboard shows.

## Common problems

| You see | It means |
| --- | --- |
| A screen doesn't open | `board:Open` returns why: `"open"` (another screen is open), `"busy"` (the game didn't allow the app), `"disabled"` (a resource turned the suite's UIs off), `"replaced"`, or an [interrupt](/lib/guide/interrupts)'s reason. |
| Your board is gone | Another resource made a board after yours; your `onAction` heard `"replaced"`. `/native_leaderboard state` says who owns it. |
| A row doesn't change | `SetRow` needs the row's `id`; rows without one can only change with `SetRows`. |
| The results never close | A prompt's `onAction` returned `false`, so its default (closing) was skipped; call `board:Close()` yourself. |
