# Debugging

## Warnings

A key the pages can't show (one that isn't a key, or a value of the wrong type) is refused: the
setter returns `false` and `AddCoupon` returns `nil`, with a warning in the F8 console that names
the key and what it takes. A coupon that was removed refuses its setters, and `coupon:Get` gives
`nil`.

## Debug mode

`setr native_hub_debug 1`, or `NativeHub.SetDebug(true)`, also warns when the game launches a
page while the suite's UIs are off or an interrupt applies (the page closes), and about slow event
handlers.

## Tracing

`setr native_hub_trace 1` prints every UI event the pages send (focus, the hold prompt, the coupons
list asking for rows) and each window of rows written.

## The state command

`/native_hub state` prints the open pages, the rewards tile's `text`, `image`, `vip` and `enabled`
keys and which resource set it last, the coupons with their owners, the focused coupon and the
coupons list's collection.

## Common problems

| You see | It means |
| --- | --- |
| `Open` answers `false` and a reason | `"open"` (that page is open already), `"disabled"` (the suite's UIs are off), `"unknownPage"`, `"busy"` (the game didn't let the app launch), `"stopped"` (`native-hub` isn't running) or an [interrupt's](/lib/guide/interrupts) reason. |
| The rewards tile is dark and its prompt does nothing | The game locks it from its own progress data. See [What the Game Keeps](/hub/pages/limits). |
| A tile briefly shows the game's text, then yours | The game's own script for the page wrote it first; `native-hub` writes its fields again. |
| Holding a coupon's prompt does nothing | Its `prompt` is `false` or its `promptEnabled` is `false`, or no handler listens to `use`. |
| A picture is blank | Its texture dictionary doesn't exist or hasn't loaded; check the dictionary and texture names. |
