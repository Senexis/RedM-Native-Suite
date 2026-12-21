# Introduction

`native-catalog` drives a shop catalog book, read in the hand (handheld) or lying on a shop
counter (countertop). You describe the book in plain Lua,
and the game draws it with its own page templates, animations, sounds and input. No NUI: only the
game's UI files.

![The handheld catalog open on a grocery page, with the item panel at the left and the prompts at the right](/screenshots/catalog/item-page.webp)

## How it works

- A **catalog** is one book: a cover, an index page, then its [sections](/catalog/book/sections),
  each with pages of [items](/catalog/book/items). Its pages are laid out for you from a
  `layout`, or by hand.
- One book is open at a time, and never together with a shop menu.
- The book [opens](/catalog/book/opening) in the hand, by code or when the player uses the game's
  catalog item, or on a counter in front of a shopkeeper.
- Every press runs a handler in your resource: Select, Buy, View, Read and your own
  [prompts](/catalog/book/prompts). Anything can change while the book is open.
- Items can open [Native Suite](/shop/) menus, and a weapon on the counter can be customized in
  one. Both need `native-shop` running; the book itself doesn't.

## Where to go next

- [Installation](./installation) to get the book running.
- [Quick Start](./quick-start) for your first catalog.
- [Overview](/catalog/book/overview) for the whole definition.
