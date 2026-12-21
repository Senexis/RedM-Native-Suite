# Languages, round 3

The language checks rounds 1 and 2 left. Round 1 (Languages 1) passed picking a language and the
formats in every Latin and Cyrillic language; round 2 (Languages 2) walked the tour in German and
French, and the per-language tours (LG7-LG19) were marked passed without walking the rest; see
[in-game-results.md](../notes/in-game-results.md). Left: the reconnect, the steps below (C needs
the second player of [admin-menu.md](admin-menu.md)) and the open questions.

The core keeps its own texts in all 13 game languages (game text keys first, then our own
translations). Every other resource (the demos, the examples) ships only English, so their own
texts stay English in every language. The game's own texts (the Filter's All, Restore Default,
Loading) follow the game's language, not the one picked. The units, the clock among them, follow
the player's pick, else the server's, else the game's settings, never the language.

Setup as in the [README](README.md). Note every `[NativeShop] Warning` about a missing text key.

## B. Kept over a reconnect

| Id | Do | Question |
| --- | --- | --- |
| LG5 | pick French, then reconnect, `/demos`, Settings > General | Still French? |

## C. A few more

| Id | Do | Question |
| --- | --- | --- |
| LG21 | pick German, then open Slow Builder and change the language from somewhere that can while it shows (skip if nothing can) | Loading again, then the rows? |
| LG22 | in German, `/catalog_example`, then fade the screen (the admin menu's Teleport) | Closes with **no** notice? |
| LG23 | Game Language, the game in English: Admin menu > Players > yourself (second player optional) > Moderation, kick the second account with a reason | "Kicked by <you>: <reason>"? (Needs the second player of [admin-menu.md](admin-menu.md); skip otherwise.) |
| LG24 | `setr native_shop_language fr` in the server console, kick again | The kick message stays English (the admin menu ships only English)? |
| LG25 | Server > Closed to New Players on, have the second account join | Turned away with the closed message, in English? Turn it off and `setr native_shop_language en`. |
| LG26 | from the second account, `/report test` | The admin sees "New report #<n> from <name>." in English? |
| LG27 | anywhere in this file | Any text that is cut off, overlaps or shows boxes? Name the language and the text. (Round 1: German's Units row label is shrunk to fit; round 2 found nothing cut off in German.) |
| LG28 | the Search row's label in a few languages | Reads well? |

## Questions

- **Time of Day:** the clock's Default is the game's own setting, so German, Russian, Italian,
  Polish and Portuguese players whose game uses the 12-hour clock read "3:05 PM" (Spanish "3:05
  p. m."). Keep that, or should Default follow the language (24-hour for those languages) when
  the server and the player set nothing?
- **Loading:** the Slow Builder's Loading row label is the game's text (`UI_SCF_PENDING_MESSAGE`), so
  it follows the game's language: round 2 read "Loading..." in German with the game in English.
  Keep it, or switch to our own text so it follows the pick?
- **Thousands:** in Russian, Polish and French the thousands separator is a space. Does a
  long number ever break over two lines at that space in a description?
- **Duration form:** durations read "3 days 4 h" (days written out, hours, minutes and seconds
  short). Keep that, write them all out ("3 days 4 hours"), or shorten days too ("3 d 4 h")?
- **Filter label:** the game has `IB_FEED_FILTER` ("Filter") as a prompt text. Should the
  Filter row use it instead of our own text? Does it read as plain "Filter" in other languages?
- **Search label:** the core uses its own "Search" text because the game's `GENERIC_SEARCH` may
  mean searching a container in some languages. Keep it, or use the game key?
