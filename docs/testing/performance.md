# Performance

What the core costs per frame, read from `resmon`, and that nothing broke when its loops were
merged: an open shop now runs one loop a frame (it used to run three), and a closed one only a
check every 50 ms for the bound key and the catalog item (it used to run a loop every frame). An
idle open shop makes no garbage, so its memory should stay flat. The player's state for the
interrupts is checked every 100 ms instead of every frame (damage still every frame), and store
polls run only while a menu of their resource shows.

Setup as in the [README](README.md). Trace off for this file (`setr native_shop_trace 0`), as
printing costs time too. Stand somewhere quiet (no NPCs fighting nearby) and don't touch the
mouse or keys while reading a number. In F8, `resmon 1` shows the resource monitor (if no window
shows, open it from the F8 Tools menu, which takes a mouse click: this file is by hand); read the
**CPU msec** and **Memory** columns of the rows named. Give each number about 10 seconds to
settle before you read it. "Before" numbers are yours from before this change: 0.02 ms closed,
0.19 ms open on `/demos`.

## A. Closed

| Id | Do | Question |
| --- | --- | --- |
| PF1 | every resource of the README started, no shop open, 30 s idle | `native-shop` CPU msec: what does it read (hoped: 0.00, at most 0.01)? |
| PF2 | the same | `base-demos` and each `example-*` row: what do they read? Any above 0.00? |
| PF3 | server console `stop base-demos` (then no key is bound and no catalog is handheld), 30 s | `native-shop` reads 0.00? Then `start base-demos`. |
| PF4 | closed, watch `native-shop` Memory for 60 s | Does it stay flat (note the start and end values)? |

## B. Open & idle

Settings (`/demos settings`): Walking and Camera off unless a step says otherwise.

| Id | Do | Question |
| --- | --- | --- |
| PF5 | `/demos`, 30 s without input | `native-shop` CPU msec (hoped: well below 0.19)? |
| PF6 | the same, watch Memory for 60 s | Does `native-shop` memory stay flat now, or still climb (note start and end, and whether it drops back now and then)? |
| PF7 | `/demos prompts`, row Key Prompts, 30 s | CPU msec with the Offers, Zoom Out and Zoom In prompts showing? |
| PF8 | `/demos lists` and any long list under it, 30 s | CPU msec? |
| PF9 | Settings: Walking **on**, then `/demos`, stand still 30 s | CPU msec with walking (the interrupt checks run then)? Then walk around for 10 s: does it change much? Walking off again. |
| PF10 | Settings: Camera **on**, then `/demos`, 30 s | CPU msec with the orbit camera? Camera off again. |
| PF11 | `/demos bound` (Live & Bound), 30 s | `native-shop` and `base-demos` CPU msec? The speed row still follows you when you walk (with Walking on)? |
| PF12 | close the shop, 30 s | `base-demos` back to 0.00, and `native-shop` back to the PF1 value? |
| PF13 | `/native_shop state` with `/demos` open, then closed | The Loop line reads "running" while open and "stopped" once closed? |

## C. Key binding & catalog item

The demos bind the photo mode key (hold it for the Shop Demos prompt) and claim the game's
catalog item.

| Id | Do | Question |
| --- | --- | --- |
| PF14 | tap the photo mode key | The Shop Demos prompt flashes and photo mode opens, as before? |
| PF15 | hold the photo mode key | The prompt shows at once (no lag you notice) and fills as before; `/demos` opens? |
| PF16 | with `/demos` opened by the key, keep holding the key and press Back until it closes | No new prompt shows while you keep holding; let go and hold again: the prompt shows? |
| PF17 | only if you set `Config.openControl` in the admin menu's config: hold that key | Same as PF15? |
| PF18 | take the catalog out of the satchel | The handheld catalog opens on it, as before? Close it. |
| PF19 | right after PF18 with the catalog still in hand | It doesn't open again until you put it away and take it out again? |
| PF20 | open and close `/demos`, then take the catalog out | It opens? |

If PF15 feels slower than before: in `native-shop/client/config.lua` set
`NativeLib.SetWatchIntervalMs(16)`, restart `native-shop`, and hold the key again. Tell me whether that
feels different, and what PF1 reads with it, then set it back to 50.

## D. Nothing else changed

| Id | Do | Question |
| --- | --- | --- |
| PF21 | `/demos prompts`, rows Key Prompts and Held Key Prompts | Offers, Zoom Out and Zoom In show on both; on Key Prompts each works on a press, on Held Key Prompts each must be held and works twice in a row? |
| PF22 | the same row, then any row with a Type prompt in `/demos values` and Type | The extra prompts hide while the keyboard is up and come back after? Moving between pages: do they hide during the page turn and come back? |
| PF25 | Settings: Walking on, `/demos`, walk into water deeper than your chest (riding no longer closes it) | The shop closes within a moment, with its notice, as in closing 1 (CL18)? Walking off again. |
| PF26 | `/demos steps`, Walk Away to Close, walk four meters | It closes with "You walked away from the shop."? |
| PF27 | `/demos steps`, Close When Idle, wait | It closes after 10 seconds, as before? |
| PF28 | get hurt with `/demos` open (Walking on) | It closes at once (damage is still read every frame)? |

## E. Scrolling, steppers & tabs

These read the core while the player is busy. Scrolling, stepping a value and switching tabs now
write only the rows that changed, keep a long list's rows while they stay in view, and send an
event to a resource only when it handles or listens to it. Your number from before this change:
about 0.80 ms on `native-shop` while scrolling `/demos long` with the mouse wheel.

| Id | Do | Question |
| --- | --- | --- |
| PF29 | `/demos long`, scroll down fast with the mouse wheel for about 10 s | The highest CPU msec of `native-shop` while scrolling? (before: about 0.80) |
| PF30 | the same, and watch `native-shop`'s Memory while you scroll | Does it climb fast and drop back often, or rise slowly? Its value before and after 10 s of scrolling? |
| PF31 | stop scrolling, wait 10 s | `native-shop` back to the PF4 value, and its memory flat again? |
| PF32 | `/demos long`, Pick row 3, scroll down one row and back up | Row 3 still reads Picked and its tooltip says "Select again to unpick it"? |
| PF33 | Pick row 3 again | It unpicks at once? |
| PF34 | scroll down to about row 200, then back up to row 3 | Rows show their right labels all the way (no blank or repeated rows), and row 3 is still as you left it? |
| PF35 | `/demos values`, Volume, press right then left over and over for about 10 s | The highest CPU msec of `native-shop` while it steps? |
| PF36 | `/demos tabs`, switch tabs as fast as you can for about 10 s | The highest CPU msec of `native-shop` while switching? Every tab shows its own rows? |
| PF37 | `/demos events`, focus A Row, Select it, change A Row with Options, open A Row That Opens a Menu and go back | Each reports in the tooltip, as before? |
| PF38 | Before tab, Select Locked Door, then Option to unlock and Select again | Locked it stays put; unlocked it opens the room? |
| PF39 | `/demos checks`, Server tab, Server Menu, then Back | The server's menu opens, and Back comes back here? |
| PF40 | close the shop, `/demos server`, then Back | The server's menu opens on its own and Back closes it cleanly; `/demos` opens again after? |

## F. Lazy lists with search, filter and sort

Lazy lists (rows built only as they come on screen) can now have a Search, Filter and Sort row.
The world states example's Online Defaults, Story Start, Endless Summer, place and group lists
are lazy lists now (no more kept rows), and `/demos long` has all three rows. With
`setr native_shop_debug 1` a built menu warns from 250 rows instead of 1000.

| Id | Do | Question |
| --- | --- | --- |
| PF49 | `/world_states`, open Online Defaults, Back, open it again, five times | The highest CPU msec of `native-shop` and `example-world-states` on the first open and on the second to fifth? Does memory still climb by 1 to 2 MB each time? |
| PF50 | the same for Story Start, then Endless Summer | The same numbers? Each shows its own rows (Endless Summer isn't Story Start's)? |
| PF51 | Online Defaults, scroll all the way down and back up | Search and Filter rows on top, every row has its right label, no blank or repeated rows? |
| PF52 | Search `saloon` | Only matching rows, best first? Clear (Option on Search) brings every row back? |
| PF53 | Select a row to change it, then Filter: Changed, then On, then Off | Changed shows just that row; On and Off only rows in that state? |
| PF54 | clear the filter, Info on a row, then Info again | The rows show their details, then their summaries again? |
| PF55 | change a row, Back, open Online Defaults again | The row shows its new state? |
| PF56 | the main menu, open a place with many rows (such as Saint Denis), then one of its group rows | Both open, the group shows its own rows with Search and Filter on top? |
| PF57 | `/demos long`, Search `12`, then Filter Even, then Sort Number, Direction High to Low | Only rows with 12 in them; then only even ones; then the highest first? |
| PF58 | Back, Straight to Row 5000 | The list opens on Row 5000? |
| PF59 | with `setr native_shop_debug 1`, open the world states lists of PF49 to PF56 | No `more than 250 rows` warning? |
| PF60 | `/world_states`, open Online Defaults, focus the fifth state, Back, open it again, three times | It opens on that same state each time (no jump down by 2)? |
| PF61 | Online Defaults with nothing changed, on the Filter row step through Changed, On, Off and back to All, then change a row so the list refreshes, back on the Filter row | The Search row stays on top and the Filter row second the whole time (Changed shows No Results under it), and the focus stays on the Filter row? |
| PF62 | `/demos goods`, step the Filter row through every choice and back to All, then Sort a few times, then search `an` and Clear | After each step every good still shows its price and the Filter and Sort rows their steppers (each change may flash the list once)? |

## What to send back

- The numbers of PF1 to PF12, PF29, PF30, PF35, PF36, PF49 and PF50, and PF4 and PF6's memory start and end.
- The step ids answered **no**, with what you saw.
- Every `[NativeShop] Warning`, `[NativeShop] Error` or `SCRIPT ERROR` line, with the step.
