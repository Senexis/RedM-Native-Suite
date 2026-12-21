# Debugging

## Debug mode

`setr native_playermenu_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`, and when a resource calls `Close` for a menu it didn't open. A refused value (an unknown page or key, or a value of the wrong
kind) always warns in the F8 console, naming your resource.

## Tracing

`setr native_playermenu_trace 1` prints every key a resource sets, every event the menu sends
(with its UI event, hash and datastore) and when it opens and closes (with the reason), to the F8 console.

## The state command

`/native_playermenu [page]` prints whether the menu is open and which resource opened it, and
every key of a page (or of every page) with the resource that set it.

## Common problems

| You see | It means |
| --- | --- |
| `Open` returns `false, "busy"` | Another UI app holds the screen, or the game can't launch the menu now. |
| `Open` returns `false, "open"` | The menu is already open. |
| `Open` returns `false, "disabled"` | The suite's menus are turned off. |
| `Open` returns `false, "stopped"` | native-playermenu isn't started. |
| `Open` returns `false, "page"` | `options.page` isn't a page the menu opens on. See [How it works](/playermenu/guide/introduction#how-it-works). |
| `Open` returns `false` and an interrupt's name | The player can't open a menu now, such as in cover. See [Configuration](/playermenu/reference/configuration). |
| `Close` returns `false` | This resource has no menu open. With debug mode on, a warning names the call. |
| `page:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| A row is grayed | Its `...Enabled` key is `false`. The rows of pages not built yet start disabled. |
| A stepper doesn't show | It has no `values`. |
| A picture stays blank | Its texture dictionary doesn't exist (the F8 console warns) or hasn't loaded yet; it shows once it loads. |
| A key shows another value than you set | Another resource set it after you: the last to set a key wins. |
