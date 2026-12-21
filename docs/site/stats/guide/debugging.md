# Debugging

## Warnings

A builder for a page that doesn't exist prints a warning in the F8 console and isn't added. A
builder that raises an error prints it with the resource and page, and the page shows as the
builders before it left it. A pause menu flag that isn't one there is, or whose value isn't a
boolean, and a benchmark overlay whose flow block doesn't load, print warnings too.

## Debug mode

`setr native_stats_debug 1` also warns when the server's `OpenFor` couldn't open the screen and
when the game launched the stats app itself while it can't show (it closes again).

## Tracing

`setr native_stats_trace 1` prints the library's traces, such as how long a launch waited for the
game.

## The state command

- `/native_stats state` prints whether the screen is open, the page it shows, how many builders
  each page has, the pause menu flags set, whether a Total Completion page is set and whether the
  benchmark overlay shows.
- `/native_stats page <page>` prints a page as the builders leave it, such as
  `/native_stats page health`.

## Common problems

| You see | It means |
| --- | --- |
| No General Stats card | No builder gives General Stats rows, or the page's `hidden` key is `true`. |
| The horse's tile can't be picked | A builder set the horse page's `hidden` key, or the index's `horseEnabled`, to stop it. |
| `Open` gives back `"hidden"` | A builder set `hidden = true` on the page asked for, or it is the `stats` page (General Stats) and has no rows. |
| `Open` gives back `"busy"` | Another UI app runs that the game won't run beside the stats app. |
| A builder's change doesn't show | Builders run when a page is built. Call `NativeStats.Refresh()` after your values change, or wait for the next refresh (`Config.refreshIntervalMs`). |
