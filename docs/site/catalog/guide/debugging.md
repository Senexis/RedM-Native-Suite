# Debugging

## Warnings

What the book can't use prints a warning in the F8 console and is left out: a layout that doesn't
exist (`grid4` is used), more items than a page holds, ids used twice, sections inside a
sub-section, an item, section or page to open or turn to that doesn't exist, an item that
`opens` or `customizes` with a menu that doesn't exist (or `native-shop` isn't running), an
`itemDatabase` item with no catalog picture of a slot's size (another size shows, which may look
stretched), or the game's flow block, textures or counter scene not loading. A second catalog
with `handheld = true` warns that it takes the game's catalog item over. `NativeCatalog.Create` returns `nil` for a
definition it can't use at all. `book:Open` returns `ok, reason`, and `reason` says why it didn't open;
see [Opening & the Counter](/catalog/book/opening).

## Debug mode

`setr native_catalog_debug 1`, or `NativeCatalog.SetDebug(true)` for your own catalogs, also
warns about things that work but are probably not meant: an `itemDatabase` key the game has no
item for (and prints what the game gave for each item), extra prompts without a control, and
handlers that hold up the game for longer than `NativeLib.SetSlowWarningMs` before their first `Wait`.

## Tracing

`setr native_catalog_trace 1` prints the book's own steps to the F8 console: opening, page
turns, the counter's camera and closing.

## Common problems

| You see | It means |
| --- | --- |
| `reason = "busy"` | A shop, a card or another book is open. |
| `reason = "blocked"` | One of the [interrupts](/catalog/reference/configuration#library-settings) holds, and the player is told which. |
| `reason = "no book"` | A counter book with neither a valid `at` nor a shopkeeper in the game's catalog scenario. |
| Select on an item with `opens` or `customize` does nothing | `native-shop` isn't running, or the menu doesn't exist. Debug mode names it. |
| The game's catalog item opens the game's own book | No catalog was made with `handheld = true`. |
