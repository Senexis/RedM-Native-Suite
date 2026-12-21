# Events

Listen with `NativeLedger.AddEventHandler(name, handler)`, which returns a function that stops
listening.

| Event | Fields | When |
| --- | --- | --- |
| `start` | none | native-ledger started again. Your API has given it the keys you set first. |

What the player does in the book goes to the callbacks you pass to `NativeLedger.Open`, so only
the resource that opened the book hears of it:

| Callback | Gets | When |
| --- | --- | --- |
| `onFocus` | `{ handle, page, mouse }` | The player points at another price. `mouse` is `true` when the pointer moved there. |
| `onSelect` | `{ handle, page, mouse }` | The player picks the price they point at. `mouse` is `true` for a click. |
| `onTurn` | `{ page }` | The player turned to another spread; `page` is its left page. |
| `onClose` | `{ reason, shown }` | The book closed. See [Closing](/ledger/display/reading#closing). |
