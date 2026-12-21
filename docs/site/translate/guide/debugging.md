# Debugging

## Warnings

A page the overlay can't use prints a warning in the F8 console: a layout that doesn't exist or a
page that isn't a table (`NativeTranslate.Open` returns `false, "bad page"`), a key the layout
doesn't show, rows past what the layout has (they are left out), an overlay the game didn't launch,
or an `onClose` that failed.

## Debug mode

`setr native_translate_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`, and when `page:Update` has a key the page's layout doesn't take.

## Tracing

`setr native_translate_trace 1` prints the overlay's steps to the F8 console: each page that
opens and why it closed.

## The state command

`/native_translate state` prints which resource's page is open, its layout, whether the
overlay has shown, and whether it is closing.

## Common problems

| You see | It means |
| --- | --- |
| `reason = "busy"` | Another page is open, the game's own overlay is, or the game refused the launch. |
| `reason = "disabled"` | A resource turned the suite's UIs [off](/lib/guide/interrupts#turning-every-ui-off). |
| An interrupt's name as `reason` | The player can't read now; see [Configuration](/translate/reference/configuration#library-settings). |
| The page closes at once with `"error"` | The overlay didn't show within `Config.showTimeoutMs`. |
