# Debugging

## Warnings

A value the panel can't show prints a warning in the F8 console and the panel shows what it can:
an amount that isn't a number of 0 or more shows `$0.00`, and a text or supply color of the wrong
kind keeps what was there.

## Debug mode

`setr native_tithing_debug 1` also warns about things that work but are probably not meant:
unknown keys, supplies the game doesn't have, and calls on a panel that was hidden or replaced.

## The state command

`/native_tithing state` prints which resource owns the panel on screen, its line as written, the
supply colors, both amounts and the HUD context.

## Common problems

| You see | It means |
| --- | --- |
| Nothing shows | Another resource showed a panel after yours, `Config.hudContext` is `false`, or the HUD is hidden there. `/native_tithing state` says who owns it. |
| The player's cash shows `$0.00` | Your resource didn't give `playerCash`. The panel never reads the game's own cash. |
| An icon has the wrong color | The panel shows the color you gave: check your level-to-color mapping. |
