# Total Completion

The story progress menu's Total Completion page (`pause_completion_detail`): a big percentage at
the top, rows on the right, and an info box on the left with a picture, a title and either a
description or a checklist. `NativeStats.SetCompletion` fills it, and `NativeStats.OpenCompletion` opens the
`progress_menu` app on its story entry, whose Total Completion tile shows the page.

```lua
NativeStats.SetCompletion({
    percent = 50,
    title = "Session Goals",
    image = { "pm_player_mp", "MULTIPLAYER_PLAYER" },
    tooltip = "Goals this session",
    checklist = {
        { label = "Play for an hour", done = true },
        { label = "Jump ten times" },
    },
    rows = {
        { group = "Goals" },
        { label = "Session Time", value = "1h 02m", accent = true },
        { label = "Jumps", value = "4", info = { description = "Every jump counts." } },
    },
})

CreateThread(function()
    local ok, reason = NativeStats.OpenCompletion()
end)
```

## The page

![The Total Completion page at 50%: the picture, the Session Goals checklist with two of four goals ticked, the Session Time, Distance Traveled and Times Jumped rows, and the tooltip](/screenshots/stats/total-completion.webp)

| Key | Meaning |
| --- | --- |
| `percent` | A number from 0 to 100, shown as `"50%"`, or a text shown as it is. |
| `title` | The info box's title. |
| `description` | The info box's text, shown when there is no checklist. |
| `image` | The info box's picture: `{ dict, texture }`, or a texture name in `pausemenu_completion`. |
| `tooltip` | The tooltip at the bottom. |
| `checklist` | A list of `{ label, done }`: ticked when `done`. It shows instead of the description. |
| `rows` | A list of rows: `{ group }` is a heading; a stat row has `label`, `value`, `active` (false dims it), `accent` (a red value), `image` (an icon after the value) and `info`. |

Texts are plain strings, `NativeStats.GetGameText(key)` or the library's texts.

The screen puts the checklist and the info box in the same cell, both at its top. The page
puts a blank first entry in the checklist: its box hides under the picture and its empty lines
push the goals below the title, so the info box reads picture, title, checklist. Give a checklist page an `image`: without one, the blank entry's box
shows in the empty picture frame. The description hides while a checklist shows.

When the player moves onto a row with `info`, the info box shows that row's `title`,
`description`, `image` and `checklist` over the page's.
Every move onto a row also raises the `native-stats:completionFocus` [event](/stats/reference/events)
with the row's place in `rows` and the row.

## Ownership

The last resource to call `SetCompletion` owns the page; `SetCompletion(nil)` clears it, and it
goes when that resource stops. It gives back `false` for a value that isn't a table or nil. A
change while the app is open is written at once. `NativeStats.GetCompletion()` gives back the
page set.

## Opening

`OpenCompletion()` gives back `true`, or `false` and why: `"noPage"` (nothing set), `"disabled"`
(the suite's UIs are off), an interrupt's reason, or `"busy"` (the game won't launch the app).
`NativeStats.CloseCompletion()` closes the app.

![The progress menu's story entry with the Story, Compendium, Challenges and Total Completion tiles](/screenshots/stats/progress-cards.webp)

*The `progress_menu` app as `OpenCompletion` opens it; its Total Completion tile shows the page.*
