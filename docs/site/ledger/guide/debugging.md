# Debugging

## Debug mode

`setr native_ledger_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, or a value of the wrong kind) always
warns in the F8 console, naming your resource.

## Tracing

`setr native_ledger_trace 1` prints every key a resource sets, with its handle, value and
resource, to the F8 console. It also prints when the book starts to open, when it is open (the
camera is over the book and the prompts are made), when it starts to close and why, and when it
has closed. Each page turn prints three lines: when the turn's anim starts (how long it took to
load, and the phase before it), when the turning page gets the new spread (the phase, whether the
anim started and whether its playlist plays) and when the player can read again. Each price the
mouse points at prints its handle's id.

## The state command

`/native_ledger` prints whether the book is open (and who opened it, and its state), the spread
that shows, the price the player points at, the book's page count and the flow block's hash.

## Common problems

| You see | It means |
| --- | --- |
| `handle:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| `Open` returns `"bad place"` | `coords` is missing, or isn't a vector3 (or a table with numeric `x`, `y` and `z`). |
| `Open` returns `"busy"` | A book is open already, maybe another resource's. |
| `onClose` gets `"error"` with `shown` false | An asset (the flow block, the book's model, the anim scene or the sounds) didn't load in time, or the open anim didn't reach the book within `Config.openTimeoutMs`. The F8 console says which. |
| The book opens with blank pages | The flow block or the render target didn't take in this session. |
| The keys work but no prompts show | Another resource turned off the page, Accept or Back controls, or set another control context in slot 4, while the book is open. A turned-off control can hide its prompt. |
| The pointer shows but never points at a price | The UI didn't mark a price as `Hovered`: the book's entity in `Ledger.LedgerEntityIndex` or its render target didn't take, or the price doesn't show (an empty price, or its part hidden). |
| A part shows another text than you set | Another resource set the key after you: the last to set a key wins. |
