# Translate Example

A tour of every Native Translate feature, written only against the public API: the game's translation overlay with each of its page layouts, a letter, a catalog item, a journal page, a newspaper and the poker hands.

## Setup

```
ensure native-lib
ensure native-translate
ensure example-translate
```

## Commands

| Command | What it does |
| --- | --- |
| `/translate_example` | Opens a letter: a heading, body rows, a struck-through line and a centered sign-off. |
| `/translate_example catalog` | Opens a catalog item's page: brand, name and price with their dividers, then its text. |
| `/translate_example journal` | Opens a journal page. |
| `/translate_example newspaper` | Opens a newspaper article: a heading, a sub-heading and paragraphs. |
| `/translate_example update` | Opens the letter, then changes its rows after 3 seconds through the page's handle. |
| `/translate_example minigame [deck]` | Opens the poker hands, drawn from card set 1, or from the card set (1 to 9) or texture dictionary you name. |
| `/translate_example decks` | Opens the poker hands and changes the card set every 2 seconds, from 1 to 9. |

Back closes the overlay, and the F8 console says why it closed.
