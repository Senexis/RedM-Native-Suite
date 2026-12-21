# Quick Join, Emotes & Styles

The pages behind Online Options' Emotes, Walking Style and Gun Spinning rows, and Quick Join's
matchmaking page, are lists your resource fills. Turn their rows on with the options page's
`emotesEnabled`, `walkStylesEnabled` and `gunSpinningEnabled`.

## Rows

The walk styles, the tricks and the emotes are rows:

```lua
{ id = "casual", label = "Casual", checked = true, enabled = true }
```

`id` is yours: events about the row carry it. `label` is any text, such as
`NativeLib.Text.GetGameText("PLAYER_WALK_TYPES_CASUAL")` for the game's own name. `checked`
shows the tick at the right; `enabled = false` grays the row. Changing a row's label or tick
writes in place; changing which ids the list holds builds it again.

## Quick Join

`NativePlayerMenu.GetPage("matchmaking")`. There is no Quick Join screen to open, so
`Open({ page = "matchmaking" })` opens the root page. The lines below don't show anywhere; matchmaking
shows on the root page only, through the Jobs row and the Exit Matchmaking prompt.

| Key | Default | What it shows |
| --- | --- | --- |
| `active` | `false` | Matchmaking runs: the root page's Jobs row reads the game's **Quick Join [Matchmaking]** and its Exit Matchmaking prompt shows, unless the root page's `jobsText` or `cancelMatchmakingVisible` is set |
| `lines` | none | The matchmaking lines, `{ text, ... }` |

```lua
-- A playlist picked on Jobs: matchmaking starts
NativePlayerMenu.GetPage("matchmaking"):Update({
    active = true,
    lines = { "Showdown Series", "Matched Players: 1" },
})
```

Exit Matchmaking on the root page sends `select` with `page` `"main"` and `item`
`"cancelMatchmaking"` (on the Quick Join screen, `page` `"matchmaking"` and `item` `"cancel"`);
set `active` back to `false` there.

![The root page with the Jobs row reading Quick Join [Matchmaking] and the Exit Matchmaking prompt over Select and Back](/screenshots/playermenu/matchmaking.webp)

## Walking Style

`NativePlayerMenu.GetPage("walkStyles")`

| Key | Default | What it shows |
| --- | --- | --- |
| `styles` | none | The walk styles, as rows |

Picking one sends `select` with `item` `"style"` and its `id`. The menu ticks nothing by itself:
set the picked row's `checked`.

## Gun Spinning

`NativePlayerMenu.GetPage("gunSpinning")`

| Key | Default | What it shows |
| --- | --- | --- |
| `tricks` | none | The tricks, as rows |
| `previewEnabled` | `false` | The Preview prompt |

Picking a trick sends `select` with `item` `"trick"` and its `id`; the Preview prompt sends
`select` with `item` `"preview"`. The tricks are the game's six twirls (`KIT_EMOTE_TWIRL_GUN_VAR_A`
to `_F`, the trick numbers 0 to 5 that `example-emotes` equips).

## Emotes

`NativePlayerMenu.GetPage("emotes")`; `Open({ page = "emotes" })` opens on the emote types.

![The Greets emote list with Flying Kiss equipped and its picture in the details panel](/screenshots/playermenu/emotes.webp)

| Key | Default | What it shows |
| --- | --- | --- |
| `greets` | none | Greets' emotes |
| `taunts` | none | Taunts' emotes |
| `actions` | none | Actions' emotes |
| `reactions` | none | Reactions' emotes |
| `showingEquipped` | `false` | The rows' Show All prompt instead of Show Equipped |

The emote types page is the game's: picking a type sends `select` with `item` the type (such as
`"greets"`), and the list shows that type's emotes under its name. An emote row also takes:

| Field | What it shows |
| --- | --- |
| `equipped` | The tick, and Unequip instead of Equip |
| `favorite` | The favorite mark, and Unfavor instead of Favor; Favor is usable on equipped emotes only |
| `image` | The details panel's picture while the emote is focused, `{ "multiwheel_emotes", texture }` |
| `description` | The details panel's text while the emote is focused |

The panel shows only the texture: its dictionary is always `multiwheel_emotes`, as the emote
wheel's pictures. Rows have the same shape as `native-emotes`' emote images, so a resource can
build both from one list.

An emote row's events carry `category` (the type) and `id`, with `item`:

| `item` | When |
| --- | --- |
| `"emote"` | Equip / Unequip, or the row focused |
| `"favorite"` | Favor / Unfavor |
| `"filter"` | Show All / Show Equipped |

The menu changes nothing by itself: set `equipped`, `favorite` and `showingEquipped`, and leave
unequipped emotes out of the lists while `showingEquipped` is on.
