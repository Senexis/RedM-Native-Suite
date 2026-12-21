# Debugging

## Validation

Every definition and change is checked, always. An unknown key, a wrong type or a value out of
range logs one warning naming the menu, item and key, and that key is ignored. Nothing fails
silently, and nothing stops working because of a typo elsewhere.

Lines start with `[NativeShop]` and their level, with where it happened on indented lines under
them:

```
[NativeShop] Warning: Key 'price' has an invalid value. Ignoring it.
  Menu: shop:store
  Item: beans
  Expected: a table
```

## Debug mode

`NativeShop.SetDebug(true)` in your resource, or `setr native_shop_debug 1`, adds warnings for
things that work but are probably not meant:

- a detail the scene does not show, two details that draw over each other, or more text panels
  than the scene has room for;
- row keys that share a spot, and short and tall rows mixed in one list;
- a row whose Select says Buy with no price and not owned, as with a game item the item database
  has no price for;
- `modify` on a scene with tabs, more than 4 recipe entries, a tip on a card without a horse;
- a builder or handler that holds up the game, and a menu with very many rows (see
  [Performance](#performance));
- `NativeShop.Notify` or `NativeShop.ShowToast` while a shop is open, which the game shows only
  once the shop closes (see [Notices](/shop/features/extras#notices)).

With debug mode on, entering a menu also logs what the game's item database gave for each of its
[game items](/shop/menus/game-items).

## Tracing

`setr native_shop_trace 1` prints the core's own steps (the shop's app stopping, cards, the
keyboard, extra prompts, scene transitions, list row requests) to the F8 console, to follow what
happened in which order.

## A menu that stopped responding

Run `/native_shop state` in the F8 console. It prints what the shop is doing right now: the menu on
screen, a page asked for and not shown yet, the stack, running handlers, the keyboard, the list
and whether the core's loops run. Include its output when you report a problem. `/native_shop help`
lists the core's subcommands.

## Performance

With the shop closed the core runs nothing each frame, so `resmon` shows it at 0.00 ms. The only
work left while closed is a check every `NativeLib.SetWatchIntervalMs` (50 ms) for a
[bound key](/shop/menus/navigation#opening-with-a-key) being pressed, and only while a key is bound. While a shop is open, the core
runs one loop a frame, which reads the UI's events, writes what changed and keeps the shop's
controls off, and makes no garbage while the player only looks. The player's state (for the
[interrupts](/shop/reference/configuration#library-settings)) is checked every 100 ms, damage every frame.

Scrolling, stepping a value and switching tabs cost the most, as each one writes rows to the UI
and tells the menu's resource what happened. The core writes only the rows that changed, keeps a
[lazy list's](/shop/menus/menus#where-items-come-from) rows while they stay in view, and sends an event
to a resource only when it handles it or [listens](/shop/reference/events) to it, so a fast scroll
through a long list stays cheap.

Every update a resource makes is a call into the core and shows in its time, open or not: update
menus over time from `onTick`, which runs only while the menu shows. A
[poll](/shop/menus/bound#polling-game-state) runs only while a menu of its resource is on screen.

With debug mode on, the core warns once per builder or handler that holds up the game for more
than 5 ms, with the time it took:

```
[NativeShop] Debug: A handler held up the game for more than 5 ms. Every frame waits for it, so move slow work out of it or spread it over frames.
  Menu: store
  Item: beans
  Handler: onSelect
  Time: 12.5 ms
```

- A lazy list's `item` builder and [before handlers](/shop/reference/events#before-events) are timed
  whole, since they must not `Wait`.
- Items builders, handlers, `onTick` and event handlers are timed up to their first `Wait`, the
  part that runs in the frame they start in. Waiting on a server answer does not count.
- A menu with more than 250 rows gets a warning too: each build copies every row. A
  [lazy list](/shop/menus/menus#where-items-come-from) builds only the rows on screen, and can search,
  filter and sort too.

`NativeLib.SetSlowWarningMs` and `Config.rowWarningCount` set the limits.

## Damage & combat checks

The convar `native_shop_damage_check` picks how damage is noticed for interrupts: `event`
(default, the game's damage event), `natives` (the entity damage natives) or `health` (any drop
in health, which also reads a golden core running out as damage).

The convar `native_shop_combat_check` picks what counts as combat: `enemies` (default, someone
within 30 m is in combat with the player), `game` (the game's own catalog check, which also needs
the player to be in combat themselves, and often misses a player standing in a menu) or `either`
(the player is in combat, or someone near fights them).
