# Screens

## Opening

```lua
CreateThread(function()
    local ok, reason = board:Open("standings") -- or "results"
end)
```

`board:Open` waits for the game to launch the leaderboard, so call it from a thread. It returns
`false` and why when it can't: `"open"` (a screen is already open), `"busy"` (the game didn't
allow the app), `"disabled"` (a resource turned the suite's UIs off), `"replaced"`,
`"unknownScreen"` (a screen other than `"standings"` or `"results"`) or an
[interrupt](#interrupts)'s reason. `board:Close()` closes the screen and keeps the board;
`board:IsOpen()` says whether one of its screens is open, and which.

The standings show the title row and the list over the middle of the screen. The list doesn't
scroll, so rows past the bottom of the screen aren't seen. The standings have no Back of their own,
so Backspace, Esc and the controller's Back close them (`Config.closeControls`, with reason
`"back"`) instead of opening the pause menu. A screen a script opened keeps the pause menu, the map, the satchel and the wheel from opening over it
(`Config.blockedControls`). Standings shown by holding the key don't: letting go closes them.
The results are on the [Results](./results) page.

## Holding to look

```lua
board:Update({ hold = true })
```

With `hold`, the standings show while the player holds the leaderboard key
(`Config.holdControl`) and close when they let go. A held
key on a keyboard reads pressed only now and then, so the standings close a moment (up to about
0.7 seconds) after the key goes up.

## The cursor

```lua
local board = NativeLeaderboard.Create({
    ...,
    cursor = true,
    onAction = function(action, board, row)
        if action == "focus" then print("The cursor is on row " .. tostring(row)) end
    end,
})
board:SetFocused("p4") -- put the cursor on a player row, by id
board:GetFocused()     -- the id of the row it is on
```

With `cursor`, the highlight is a cursor the player moves over the player rows while the
standings show, or the results with their list revealed. The
game's scoreboard scroll (`INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD`) and the frontend up and
down controls (the arrow keys on PC) move it (`Config.cursorControls`); the weapon wheel, weapon
switching and the wheel's scope zoom are off meanwhile (`Config.cursorBlocks`). The mouse wheel doesn't move it: while the leaderboard
app runs, no control a script reads sees the wheel. It moves one row a step,
stopping at the first and last player and skipping team and blank rows. Each move plays
`Config.sounds.move` and tells the board's `onAction` `"focus"` with the row's id (and
`native-leaderboard:action`). The cursor starts on the first `highlighted` row, else the first
player, and moves on when its row goes. While a board has a cursor, only the row it is on is
highlighted; [`mini`](#the-mini-leaderboard) still follows the rows set `highlighted`. The list
doesn't scroll to follow the cursor. `focused = id` in a definition or `board:Update` puts the
cursor on a row the same way as `board:SetFocused(id)`.

## The mini leaderboard

```lua
board:Update({ mini = true })               -- the first column
board:Update({ mini = { column = 3 } })     -- the third column
board:Update({ mini = { rows = { "p1", "p4", false, "p2" } } }) -- these rows, by id
```

`mini` shows the small leaderboard at the top left of the HUD while the board exists: the leader,
then the three players around the highlighted row (or the second to fourth when it is among
them), with one column's value. `rows` names the four rows by id instead (`false` leaves one empty). It
hides while the results are open.

## One board at a time

The game has one leaderboard, so there is one board. `NativeLeaderboard.Create` replaces the
board before it, whichever resource made it: the old board's `onAction` hears `"replaced"`, and
its calls do nothing from then on and return `false`. A board also goes when the resource that
made it stops. `board:Remove()` (or `NativeLeaderboard.Remove()`) takes yours away.

## Interrupts

The screens close and refuse to open on the suite's [interrupts](/lib/guide/interrupts). Most checks are off by default in
[the config](/leaderboard/reference/configuration); `interrupts` on the board, or in
`board:Open`'s options, turns checks on or off for it:

```lua
NativeLeaderboard.Create({ ..., interrupts = { combat = "open" } })
board:Open("results", { interrupts = false }) -- no checks for this open
```
