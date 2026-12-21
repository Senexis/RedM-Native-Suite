# Debugging

## Warnings

`NativeHud.Show` prints a warning in the F8 console and returns `nil` for an unknown `layout`.
`Hud:SetLayout` warns and returns `false` for an unknown one.

A flow that fails to load or enter prints a warning too, but the call still succeeds and the
screen stays off: a flow block that didn't load within `Config.flowTimeoutMs`, a layout or
[match screen](/hud/parts/match-screens) the game refused to enter, or a transition screen whose
link the game didn't take.

## Debug mode

`setr native_hud_debug 1` also warns about things that work but are probably not meant: unknown
keys and values of the wrong kind, parts, meters and avatars the layout doesn't have, a countdown
on a layout without one, texture dictionaries that don't exist, and calls on a HUD that was
hidden or replaced. It also warns when a game text label has no text loaded (the label shows
instead), and when a countdown circle and a splash are set together (they share one text).

## Tracing

`setr native_hud_trace 1` prints the HUD's flow steps to the F8 console: how long the HUD's state
machine took to exit, and each bait counter key that is set.

## The state command

`/native_hud state` prints which resource owns the HUD on screen, its layout, whether the flow is
entered, the parts it shows, the timer's mode and which match screens are on screen.
`/native_hud bait` prints the [bait counter](/hud/parts/bait-counter)'s keys, which resource set
each one, and which resource showed it.

## Common problems

| You see | It means |
| --- | --- |
| Nothing shows | Another resource showed a HUD after yours, or the game hides the HUD where it hides other HUD parts. `/native_hud state` says who owns it. |
| A part doesn't show | The layout doesn't have it; see [Layouts](/hud/parts/layouts). Debug mode warns about it. |
| An icon is missing | Its texture dictionary doesn't exist or didn't load in time. Debug mode names it. |
| A meter's `text` doesn't show | It only shows without an `icon` or `alternateIcon`. |
| A transition screen shows nothing | It needs `screen`; without it the fields are filled but no screen shows. |
| The corona title doesn't show | It is drawn on the game's corona prop, not on the screen: place one. |
| The bait counter doesn't show | Another HUD context hides it (a menu, photo mode, a cutscene), or `Config.baitHudContext` is `false` and no context that shows it is on. |
| The ammo, cash and honor go while the bait counter shows | The fishing HUD context hides them. |
