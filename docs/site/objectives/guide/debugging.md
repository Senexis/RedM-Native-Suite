# Debugging

## Errors

`NativeObjectives.Show` takes a definition table. Anything else raises a Lua error in your
resource.

## Debug mode

`setr native_objectives_debug 1` also warns about things that work but are probably not meant:
unknown keys, texts, durations, `sound`, `fastFade` and `pauseMenu` of the wrong kind, an objective
with no text (nothing shows), more steps than the line shows, a step that doesn't exist, and calls
on an objective that was hidden or replaced.

## Tracing

`setr native_objectives_trace 1` prints each line posted on the feed, and what ended a timed
line, and each time the pause menu's cached objective is set or cleared.

## The state command

`/native_objectives state` prints which resource owns the objective on screen, its text, its
step, its duration, the feed message showing it, and the pause menu's cached objective
(unverified, see [the pause menu's objective](/objectives/objective/line#the-pause-menu-s-objective)).

## Common problems

| You see | It means |
| --- | --- |
| Nothing shows | The objective has no text (the dots only show with a line), or another resource showed an objective after yours. `/native_objectives state` says who owns it. |
| Fewer dots than steps | The line shows at most `Config.maxSteps` dots. Debug mode warns about it. |
| A text change doesn't fade in | The text is the same as the one on screen, so nothing is posted. |
