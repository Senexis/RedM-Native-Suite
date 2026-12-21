# Catalog Example

A tour of every Native Catalog feature, written only against the public API: the game's catalog book with every page layout and kind of stamp, opened in the hand, on a counter in front of you, or in a shopkeeper's hands. Its items open and customize with native-shop menus.

## Setup

```
ensure native-lib
ensure native-shop
ensure native-catalog
ensure example-catalog
```

## Commands

| Command | What it does |
| --- | --- |
| `/catalog_example [section]` | Opens the catalog in the hand, at a section when given. |
| `/catalog_example counter [section]` | Lays the catalog on a counter in front of you, under the game's counter camera. |
| `/catalog_example shopkeeper [section]` | Opens the book of the nearest shopkeeper in the game's catalog scenario; one is stood in front of you when none is near. |

The Catalog row in the demos' Examples menu opens the same three ways.

`/catalog_example prices` opens the Prices section: one item for each kind of price. Rank Locked has a rank 12 badge (`price.rank`), and Mail Order a rank 5 badge with the item panel's mailbox line (`mail`).
