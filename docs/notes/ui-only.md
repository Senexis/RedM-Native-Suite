# UI-only resources

The rule every suite resource (`native-*`) follows, set by Senexis on 2026-10-25. A suite resource
facilitates a game UI and as little else as possible. Whatever the UI shows means something only
to the server that uses it: the example resources (`[examples]/`) show how a server applies it.

> We don't care how actual UI progress is saved, we just want to facilitate the UI, as little
> else as possible. (...) It is paramount that our library provides as much freedom as possible
> (other than UI limitations like overlapping UI elements) while the example actually applies
> that. (Senexis)

## The rules

| Id | Rule |
| --- | --- |
| U1 | **No economy.** No buying, charging, refunding, wallets, prices checked against money, or "can afford" decisions. A price is a value the UI shows. |
| U2 | **No player progress.** No stores of player state (KVP, database, `load`/`save` hooks), no XP or rank ladders, no rank-ups, no unlock rules, no rewards handed out, no claims recorded. |
| U3 | **No decisions.** No server-decided actions, no rule checks that say what a player may do (rank too low, already owned, not enough XP). The game's own UI disables a prompt only when the server set the property that disables it. |
| U4 | **Handles with one setter per UI property.** Everything the UI shows is a handle (an item, a card, a slot, a rank, a reward, a page) with a setter for each property the game's UI reads: `card:SetOwned(true)`, `card:SetTier(2)`, `bar:SetMin(0)`, `bar:SetMax(100)`, `bar:SetValue(40)`, as the shop's `item:SetOwned(true)`. Each setter has its getter, and `Set(key, value)` sets any key by name. |
| U5 | **No derived properties.** The resource never works one property out from another: not locked from a rank, not owned from a claim, not a bar's maximum from an XP table, not "upgradeable" from XP. Progress is a value with a minimum and a maximum, so a server can base it on XP, medals, waves or anything else. |
| U6 | **Actions are events with handles.** Every player action sends an event that carries the handles it is about: a claim sends `claim` with the reward, and the server answers by setting what changed: `function(event) event.item:SetOwned(true) end`. The resource never applies an action's result itself; when nothing answers, nothing changes. |
| U7 | **A refusal is shown, not decided.** An event handler may say why nothing happened (`event:Refuse(text)`, or the row result the shop has), and the resource shows it where the game shows such text. |
| U8 | **Defaults are data, not behavior.** A resource may ship the game's own look as default data (card textures and text keys, slot titles), and any of it can be changed through the setters. |
| U9 | **Examples apply it.** Buying, saving, rules, XP and rewards live in the examples, written plainly for a server to copy. Example code is never moved into `native-lib` (it isn't UI plumbing), and examples may repeat each other. |
| U10 | **Only real UI limits.** The API limits only what the game's UI can't do: how many slots or rows fit, which elements overlap, which fields exist. Anything else the UI can show, the API lets a server set. |
| U11 | **Every data binding has a method.** Every field the game's UI files bind (including ones only the UI reads, such as the catalog's "Debug" section) is changeable through a setter. A color is a property of its own, never worked out from a level or a state. Only the resource's own bookkeeping (the page shown, the focus, a list's rows) stays inside. (Senexis 2026-10-25: "The end goal is that every single databinding exposed from UI (...) is changeable using a method.") |
| U12 | **One way to set, everywhere.** Every handle takes `handle:Set(key, value)`, `handle:Set<Key>(value)`, `handle:Set({ key = value, ... })` and `handle:Update({ ... })`, with `handle:Get(key)` and `handle:Get<Key>()`. A resource with one handle (a bar, a panel) takes the same forms on it. |
| U13 | **No game behavior by default.** A resource doesn't play, equip, switch or time anything in the game on its own (an emote, a playstyle, a cooldown): it sends the event, and the example calls the game. A helper the example can call (`AddToInventory`, `Equip`) is fine, when nothing calls it by default. |

## What a resource may still do

- Read the game's UI events and turn them into the resource's events (`claim`, `buy`, `equip`,
  `focus`, `open`, `close`).
- Write each property to the datastore field the game's UI reads, and pick the game's own text
  for a state (a footer for an empty slot) from the properties a server set.
- Navigation inside the UI that needs no answer (opening a page, changing a category tab).
- Per-player UI preferences on the client (favorites, a remembered tab), as UI settings.
- Relay calls from the server to the player's client (`OpenFor`, `CloseFor`, a `...For`
  setter), keeping nothing beyond the call.

## Checking a resource

A resource follows the rule when:

1. It has no `server/store.lua`, no `SetHooks`, no `charge`, `refund`, `give`, `load` or `save`
   hook, and no KVP of player progress.
2. Every UI property (every data binding of its UI files) has its own setter on a handle, in all
   of U12's forms, and nothing sets one property because of another.
3. Every player action reaches the server's code as an event with handles, and changes nothing
   until a handler sets it.
4. Its example does the buying, saving and rules, and the docs site shows the example's way.

Every suite resource passed this check in the audits of 2026-10-25 and 2026-10-26 (their notes
are in git history; [history.md](history.md) sums them up).

## Config

A resource's `config.lua` may set how it drives the game (a HUD context, a control, sounds, a
timeout, a camera) but never what a data binding shows: that is a setter. native-fasttravel's trip and
native-locker's holstering moved to their examples for that reason (2026-10-31).

## Senexis's decisions on the borderline resources (2026-10-25)

- **Emotes**: the wheel doesn't play emotes in native-emotes. It may offer helpers that add an
  emote to the inventory and equip it with the game's native, but never by default: the example
  calls them.
- **Playstyle**: UI only. The switch's timing and the attack cancel go to the example.
- **Colors go by property** (honor, tithing and the rest): U11.
- **Setters**: U12, checked in every resource (native-rank too).
