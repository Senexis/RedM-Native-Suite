# Rows

Round 3 of the Rows group (`/demos`, Rows). Rounds 1 and 2 passed almost everything, the Busy tab
and Slow Row included (see [in-game-results.md](../notes/in-game-results.md), Rows 1 and 2); what is
left are the steps that need a hand: the game's own settings, a reconnect, the server console, a
config change, and two halves not seen.

Setup as in the [README](README.md). C needs the server console in view.

## A. Not seen yet

| Id | Do | Question |
| --- | --- | --- |
| RD16 | Start the companion's audio recording, then `/demos checks`, On the Server, row Counter, Count 4 times quickly | The recording has the error sound at the refusal (a sound onset right after the fourth Count)? (The red countdown and the row's own tooltip after it passed.) |
| AR21 | Settings > General > Language, pick Deutsch | Back on General, every row's label **and** the focused row's description (Language: "Die Sprache der eigenen Texte der Menüs ...") switch to German in place? The title **SETTINGS** and Hold to Close's **On** stay English (the game's own texts, in the game's language)? Pick Game Language again: the description goes back to English the same way? |

## B. Value Rows (`/demos values`)

| Id | Do | Question |
| --- | --- | --- |
| RC16 | close the shop, change the game's own distance units (in the game's settings, by hand), reopen Value Rows | Radius follows (meters or feet)? (Round 1 passed it through Settings > General > Units.) |
| RM7 | Remember & Reset: Lantern On, Speed **2.0x**, Horse Name `Silver`; disconnect, connect again, open Remember & Reset | Speed still **2.0x** (saved in KVP); Lantern **Off** and Horse Name **Buttercup** (the session ones are gone)? |

## C. Checks & Results (`/demos checks`)

| Id | Do | Question |
| --- | --- | --- |
| RD15 | server console `add_ace identifier.license:<your license> basedemos.staff allow` (or for your group), then row Staff Door, Open right away without reopening | "Staff door opened" (the server checks the ace on every call)? Then `remove_ace` it again. (An `add_ace` run from a resource is refused silently, so it needs the console.) |

## D. Texts & Formats (`/demos texts`)

Note what the game's own settings menu has for units (distance, weight, temperature, clock).
Round 1 found the game keeps temperature apart from distances (Celsius on a game set to feet).

| Id | Do | Question |
| --- | --- | --- |
| RF12 | close the shop, switch the game to metric and the 24-hour clock in its own settings, reopen | Short Distance **150 m**, Long Distance **12.4 km**, Speed **36 kph**, Weight **2.5 kg**, Temperature **21 °C**, Time of Day **15:05**? Note which game setting changed which row. |
| RF13 | with the shop open on Texts & Formats, try to reach the game's settings and change one | If you can: does the menu follow right away, or only after reopening? |
| RF20 | stop the server, set `NativeLib.SetUnit("measurements", true)` in native-shop/client/config.lua, start it | Distances in meters while the game is on imperial, and the Default tooltip "Metric, the server's setting"? Picking Imperial still wins (492 ft)? Set it back to `nil` afterward. |

## Questions

- **RD3:** does the grayed stepper text on an otherwise enabled row look right, or would you
  rather the whole row grays out while an option can't be used?
- **RC1:** do On and Off read well in the stepper, and do the arrows look right on a two-value
  row? Is "Enable" / "Disable" on Select what you want, or keep the game's "Select" there?
- **RC8:** does "Edit" read well on input rows? On PC the keyboard shows no hint, so an input's
  rules only show once a text is refused: should the core put them in the row's tooltip?
- **RC15:** a disabled stepper row now stops stepping (before, its arrows grayed but it still
  moved). Should it?
- **RD18:** a server callback that fails the same way twice warns once (native-lib prints
  identical warnings once). Keep that, or print every callback failure?
- **RD22, RD24:** while a cooldown runs, its countdown takes the tooltip and the row's result
  shows only once it ends. Would you rather see the result first?
- **RD22:** the countdown uses the core's "Wait 5 s before trying again." (the same text as the
  server's rate limit). Does it read well, or would a shorter one fit better, such as the game's
  "Available in 5 s" (its text key is a posse versus one, so it's not used now)?
- **RD18, RD19, RD34:** is the game's "Retry" the right word?
- **RD17, RD19:** is 10 seconds a good time to wait for an answer?
- **RB8:** is $25 the right point for both holding and offering gold, and is the gold amount
  rounded the way you want?
- **RF6:** if you can set the game itself (not the demos' Language) to German or French, how does
  the game write the Money row?
- **AR10:** is **Type** the right word for the prompt, or would you rather "Enter"?
- **AR19:** Type moves to Option when Select does something else on the row. Is that a good spot,
  or should rows like Travel have no Type at all?
- **RS1 to RS8:** every press in the Server Menu goes to the server and back. Does it feel as quick
  as the client demos, or is there a delay you notice?
- **RS7:** a server menu can't change a row after an answer, so Reward's right side shows the
  pick only once the menu is sent again. Is that enough, or should server handlers get a way to
  update their row?
