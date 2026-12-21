# Introduction

`native-translate` shows the game's translation overlay: a page of plain text laid over the
game. It shows any text you give it, such as a letter, a note, a wanted poster or a book page.
No NUI: only the game's UI files.

## How it works

- A **page** has a [layout](/translate/pages/layouts) and its rows of text, each with a style.
  The `minigame` layout is the poker hands page, whose text is fixed; you pick its
  [card set](/translate/pages/layouts#minigame).
- One page shows at a time, whichever resource opened it. The overlay closes on Back, and your
  `onClose` hears why.
- The suite's [interrupts](/lib/guide/interrupts) keep the overlay from opening and close it,
  as for any suite UI.
- [Native Catalog](/catalog/)'s Read opens its item pages with this resource.

## Where to go next

- [Installation](./installation) to get the overlay running.
- [Quick Start](./quick-start) for your first page.
- [Layouts & Rows](/translate/pages/layouts) for every layout and style.
