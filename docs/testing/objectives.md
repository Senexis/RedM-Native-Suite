# The objective line: native-objectives and example-objectives, pause menu key

The objective line at the bottom of the screen. `native-objectives`' `pauseMenu` key stores each
posted text as the pause menu's cached objective through the UILOG natives. Nothing in UILOG has
been checked in game, so this set checks whether the natives exist at all, and whether the pause
menu's Log tab shows the text. See [spec/objectives.md](../spec/objectives.md) and
[notes/ui-natives/uilog.md](../notes/ui-natives/uilog.md).

## Setup

1. Copy in `resources/native-objectives` and `resources/[examples]/example-objectives` fresh.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-objectives
   ensure example-objectives
   ```
3. In the F8 console: `setr native_objectives_debug 1` and `setr native_objectives_trace 1`.

Report each step's ID with what you saw, and any F8 error (a nil native shows as `attempt to call
a nil value`).

## The pause menu's objective

| ID | Do | Expect |
| --- | --- | --- |
| PO1 | `/test_objectives pausemenu` | The line **Cached text one** shows, and F8 prints a trace that the cached objective was set. No script error. |
| PO2 | While it shows, `/native_objectives state` | **Pause menu: true** and **Cached objective: Cached text one**. |
| PO3 | Open the pause menu, then its Log tab, while the line shows | Say whether the objective text shows anywhere in the Log tab (and where). |
| PO4 | Wait 5 s for **Cached text two**, then `/native_objectives state` | **Cached objective: Cached text two**. |
| PO5 | Wait 5 s more (the key is turned off), then `/native_objectives state` | The line still shows, **Pause menu: false** and **Cached objective: none**, and F8 traces that it was cleared. |
| PO6 | `/test_objectives text`, then `/native_objectives state` | **Cached objective: none**: an objective without the key leaves the cache alone. |
| PO7 | `/objectivesdemo pausemenu`, then `/objectivesdemo off` after the first text, then `/native_objectives state` | **No objective is shown** and **Cached objective: none**. |
