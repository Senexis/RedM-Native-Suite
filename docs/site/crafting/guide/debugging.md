# Debugging

## Warnings

These print a warning in the F8 console:

- A recipe without an `id`, or with an `id` used twice, is left out. An open with no recipes left
  doesn't open (`"empty"`).
- `onCraft` didn't answer within `Config.craftTimeoutMs`. The craft counts as failed.

## Debug mode

`setr native_crafting_debug 1` (or `NativeCrafting.SetDebug(true)`) also warns about things that
work but are probably not meant: unknown recipe keys, an ingredient without an `item` (left out),
more than four ingredients (the rest are left out), an open without `onCraft` (every craft is
refused), pictures or the game's crafting texts that didn't load in time, and an `OpenFor` the
menu refused.

## Tracing

`setr native_crafting_trace 1` prints the library's trace lines to the F8 console.

## Common problems

| You see | It means |
| --- | --- |
| `Open` returns `"busy"` | The game didn't allow the crafting app in `NativeLib.SetLaunchWaitMs`, such as while another UI app runs. |
| `Open` returns `"open"` | A crafting menu is already open, yours or another resource's. |
| `Open` returns `"empty"` | No recipe is left to show: none given, or each was left out with a warning. |
| `Open` returns `"canceled"` | A `before` handler of the `open` event canceled it. |
| Every craft fails at once | The menu was opened without `onCraft`, or by the server's `OpenFor`, which has none. |
| A craft fails after a long wait | `onCraft` didn't answer within `Config.craftTimeoutMs`. |
| A tab is missing | The open's `categories` leaves it out, or gives it `visible = false`. |
| A row has no icon | The recipe has no `image` and no `itemDatabase`, or its texture dictionary didn't load. |
