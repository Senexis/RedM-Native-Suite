# Introduction

`native-documents` puts the game's documents in the player's hands: the player journal
(`s_playerjournal01x`), whose pages are pictures and gang take totals, and a newspaper
(`p_cs_newspaper_02x`), whose edition carries dynamic articles. A wanted poster is drawn on a
poster prop of yours. No NUI: only the game's UI files.

## How it works

- A **document** has a kind, `"journal"`, `"newspaper"` or `"poster"`, and that kind's keys: see
  [The Journal](/documents/display/journal), [The Newspaper](/documents/display/newspaper) and
  [The Wanted Poster](/documents/display/poster).
- The player takes a journal or newspaper out through the game's item interaction,
  or holds a prop of yours; the resource can also just draw on your prop. Back puts it
  away. A poster is drawn on your prop in the world.
- One document shows at a time, whichever resource opened it. Your `onClose` hears why it closed.
- The suite's [interrupts](/lib/guide/interrupts) keep a document from opening and close it while
  the player reads.
- The text a player reads in another language is [Native Translate](/translate/)'s journal and
  newspaper pages; this resource draws the documents themselves.

## Where to go next

- [Installation](./installation) to get it running.
- [Quick Start](./quick-start) for your first document.
- [Opening & Closing](/documents/display/opening) for props, reasons and changes.
