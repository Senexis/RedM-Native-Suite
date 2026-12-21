# Closing & stalls, round 3

What closes a menu or the catalog book by itself, round 2. Round 1 and the retests of its fixes
(the admin menu staying open through its own teleports and Golden Cores, closing in combat, the
counter's section warning: CL25, CL66-CL68), round 2's first steps (CL20, CL33's kneel, CL34,
CL40 by command) and round 3 (CL29, CL56, CL65, CL64's punching) are logged in
[in-game-results.md](../notes/in-game-results.md) (Closing 1 to 4). This round has the steps not
run yet (the satchel's catalog item, mounting by hand, brushing a horse, a mounted gun, a chair,
looting, spectating, throwing, a hurt with damage off).

- A shop closes on interrupts when the player can walk in it (`Config.closeOnInterrupt =
  "walking"`). The admin menu walks, but opens with `interrupts = { fade = false, damage = false }`:
  its own teleports' black screens and a hurt don't close it; combat, death, water and the rest
  still do.
- Riding (`mounted`) is off by default: menus and the book open and stay open on a horse.
- The handheld book keeps the player from walking, and the game itself puts it away when the
  player catches fire, swims or is teleported.

Setup as in the [README](README.md), with `setr native_shop_trace 1` the whole time (every close
prints a Trace line with its reason, every notice a `Telling the player why` line). Have
something that fights you: an aggressive NPC, a wolf, or the admin menu's wild-animal troll. Get
your own horse (whistle for it), not one the admin menu spawns: round 1 couldn't get off that one.

## A. The catalog book

| Id | Do | Question |
| --- | --- | --- |
| CL11 | use the game's catalog item from the satchel with Golden Cores on, then off | Stays open both times? |
| CL24 | By hand: `/catalog_example` next to your horse, then press the mount key while reading (skip if the book keeps you from mounting). Round 3 warped the player onto the horse by script, and the book was put away (`closed (player)`), as the game does on a teleport | Stays open (riding is off by default)? |

## B. Other interrupts

Turn on `/demos` > Settings > Demos > **Walking** unless a step says off.

| Id | Do | Question |
| --- | --- | --- |
| CL64 | Walking **off**, `/demos`, then try to throw (a throwing knife or a bottle in hand), on foot and on your horse | Nothing is thrown while the menu is open? Close it: throwing works again? (Punching passed both ways.) |
| CL22 | `/demos`, walk up to your horse and brush it | Closes with "...while caring for a horse."? |

## C. Refusing to open the catalog

Each with `/catalog_example`. The texts are the core's own.

| Id | Do | Question |
| --- | --- | --- |
| CL32 | on a mounted gun (Gatling or cannon) | "You can't use this while on a mounted gun." (not the riding one)? |
| CL33 | sitting on a chair | It opens? (Kneeling passed.) |
| CL35 | while a ransack loot prompt is up (skip if you can't time it) | "You can't use this while looting."? |
| CL36 | brushing your horse | "You can't use this while caring for a horse."? |
| CL37 | with `/demos` open, use the catalog item from the satchel | The item is put away with "This isn't ready yet. Try again in a moment."? |
| CL38 | only with a spectate tool (the admin menu's Spectate, needs a second player): spectate, then `/catalog_example` | "You can't use this while spectating."? Skip otherwise. |
| CL40 | `/demos disable Closed for the night`, then use the catalog item from the satchel; `/demos enable` after | Put away with "Closed for the night"? (`/catalog_example` passed.) |

## D. Turning single interrupts off

Edit `native-catalog/config.lua` on the server and restart `native-catalog` (then
`example-catalog`), then put it back and restart again.

| Id | Do | Question |
| --- | --- | --- |
| CL47 | `NativeLib.SetInterrupt("damage", false)`; `/catalog_example`, then a small hurt the game doesn't put the book away for: drop off a step about 2 m high. Not fire: the game puts the book away itself when you burn. If the drop closes it as `moving` or `player`, say which | The book stays open? |

## When a menu breaks

CL56 passed in round 3: no stall warning over every menu used that session.

Do these in order as soon as you notice, without closing the shop (here or anywhere in the run).

| Id | Do | Report |
| --- | --- | --- |
| CL57 | `/native_shop state` in F8 | The whole block. |
| CL58 | look at the menu | Which is true: rows blank, rows shown but scrolling does nothing, scrolling works but Select does nothing, Back does nothing, the extra prompts gone, the prompts grayed, the title or rows belong to another menu? |
| CL59 | wait 6 s without touching anything, then try again | Did it recover? Any new `[NativeShop]` lines? Run `/native_shop state` again and send that too. |
| CL60 | `setr native_shop_trace 1`, press Down once, Select once, Back once | Every Trace line that appears. |
| CL61 | hold Back to close, open the same menu again | Does it work again? |
| CL62 | think back | What you did in the few seconds before (a select, Back, a tab switch, a keyboard, a menu that updates by itself, another script opening something). |

## Questions

- Do the "You can't use this while ..." notices read well when a shop closes, and for the book?
- Should the admin menu also stay open in combat (CL67 closed it), or is closing right for an
  admin tool?
