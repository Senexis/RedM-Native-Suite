# Documents Example

A tour of every Native Documents feature, written only against the public API: the player journal's spread of pictures with its gang take totals, and a newspaper edition with its dynamic articles, each laid at the player's feet with the camera looking down on it.

## Setup

```
ensure native-lib
ensure native-documents
ensure native-translate
ensure example-documents
```

## Commands

| Command | What it does |
| --- | --- |
| `/documents_example` | Takes the journal out on the story's take page: the key icon and twelve gang take rows (each job's name and share as the game draws them, with the savings so far), and a badger sketch and its notes on the right page. Extra Option ("Show Bank Debt") shows the bank debt ledger in its place, and again brings the take page back. |
| `/documents_example pages` | Takes out a journal of three pages to turn with the journal's page controls: the take page, the bank debt page and two sketches. F8 prints the page it is open on. |
| `/documents_example newspaper [paper] [edition]` | Puts a newspaper in the player's hands: The New Hanover Gazette's (`nh`) first edition with two dynamic articles and a fishing article, or the paper (`bl`, `nh` or `sd`) and edition (1 to 14) you name. |
| `/documents_example takes` | Takes the journal out, then adds to every gang take total every 2 seconds through the document's handle. |
| `/documents_example editions` | Puts the newspaper in the player's hands, then turns to the next edition every 2 seconds, from 1 to 14. |
| `/documents_example read` | Puts the New Hanover Gazette in the player's hands with the game's Flip and Read prompts. Flip turns the paper over; Read opens the translation overlay on the articles of the side up (three on the front, notices on the back), paged with Previous and Next Article. Back closes the articles and returns to the paper; Back again puts it away. |
| `/documents_example poster [kind]` | Spawns a wanted poster prop (`p_cs_wantedalive01x`) 1.5 metres in front of the player and draws each poster kind on it in turn, 8 seconds each: `chaingang`, `deadoralive`, `capture`, `lightning`, `blueprints`, `general`, or only the one you name. Each fills every text the kind has; the chain gang poster also shows Arthur Morgan's sketch. The prop is deleted afterwards. |
| `/documents_example prop` | Puts the newspaper in the player's hands without reading it: Back does nothing, and it is put away after 10 seconds. |

Back closes a document you read, and the F8 console says why it closed.
