# native-tithing

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-tithing` shows the game's tithing panel: the small block at the top right that story mode
shows by a camp's tithing box. It has a line of text with the camp's supply levels as colored
icons, the camp's funds with a tent icon and the player's cash with a money icon. Any resource can
show it, for a gang camp, a posse fund, a church collection box or anything else with a shared
pot of money. No NUI: the game's own widget, filled through its datastore.

Sources: the widget `hud/tithing` (`GRD_Tithing`), the HUD context list on femga's
`rdr3_discoveries` (`databindings/hudcontexts`, written by Senexis), and the story mode scripts
that drive it (`init_all_sp` adds the datastore, every `camp_*` script fills it and turns it on).

## Contents

1. [At a glance](#at-a-glance)
2. [The panel](#the-panel)
3. [The panel object](#the-panel-object)
4. [Who owns the panel](#who-owns-the-panel)
5. [Events](#events)
6. [Config and debug](#config-and-debug)
7. [Core design](#core-design)
8. [The game's data](#the-games-data)
9. [Not in this resource](#not-in-this-resource)
10. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-tithing"
client_scripts {
    "@native-lib/client/init.lua",
    "@native-tithing/client/api.lua",
    "client/main.lua",
}
```

```lua
local panel = NativeTithing.Show({
    text = "Camp Supplies",
    supplies = { health = "COLOR_RED", ammo = true, food = "COLOR_YELLOW" },
    campFunds = 1680,
    playerCash = 50.27,
})

panel:SetCampFunds(1685.25)
panel:SetSupplies({ ammo = "COLOR_RED" })
panel:Hide()
```

## The panel

| Key | Value | Shows |
| --- | --- | --- |
| `text` | a string, a number or a text value (`NativeTithing.GetGameText`, the library's translated texts) | The top line's text. Left out, the line has only the icons |
| `supplies` | `{ health, ammo, food }`, each a color's name (`"COLOR_RED"`), `true` (white) or `false` | One icon for each supply given, after the text, in the game's order (health, ammo, food), in its color. The panel knows no levels (UI only, U5, U11): the resource colors them, as the game's camps do (up to 30 red, up to 75 white, above yellow; example-tithing shows it) |
| `campFunds` | dollars, 0 or more, such as `16.8` | The middle row, with the camp tent icon |
| `playerCash` | dollars, 0 or more | The bottom row, with the cash icon |
| `campFundsSign`, `playerCashSign` | a string, a number or a text value; `false` gives `$` back | What shows before that row's amount instead of `$` |

- Amounts round to the nearest cent. Anything that isn't a number of 0 or more warns and shows
  `$0.00`. The rows always show: the widget has no field to hide one, so a panel without
  `playerCash` shows `$0.00` there.
- Levels outside 0-100 are clamped. A supply the game doesn't have (anything but `health`,
  `ammo`, `food`) warns in debug mode and is left out.
- `Update` merges: keys left out keep their values, `false` clears a key (`text = false`
  empties the text, `supplies = false` hides every icon, `campFunds = false` shows `$0.00`).
  Supplies merge by supply, so `{ ammo = 25 }` changes ammo only and `{ ammo = false }` hides its
  icon.
- The panel shows no amount of its own: the resource tells it the player's cash, since a server's
  money lives in its framework, not in the game.

## The panel object

`NativeTithing.Show(definition)` replaces the panel on screen and gives back a panel object, or
nil when `native-tithing` isn't running.

| Call | Does |
| --- | --- |
| `NativeTithing.Show(definition)` | Shows a panel with the keys above |
| `NativeTithing.Hide()` | Hides the panel this resource showed; another resource's stays |
| `NativeTithing.IsShown()` | Whether any panel is on screen |
| `NativeTithing.GetGameText(key)` | A game text for `text` |
| `panel:Update(keys)` | Merges keys, as above; `NativeTithing.unset` or false clears one |
| `panel:Set(key, value)`, `panel:Set(table)` | The same; `Set(key, nil)` clears the key |
| `panel:Set<Key>(value)` | `SetText`, `SetSupplies` (merges colors; false hides every icon), `SetCampFunds`, `SetPlayerCash` |
| `panel:Get(key)`, `panel:Get<Key>()` | A key as the panel shows it |
| `panel:Hide()` | Hides it |
| `panel:IsShown()` | Whether it is the panel on screen |

Each method returns `false` once the panel was hidden or replaced, and does nothing.

## Who owns the panel

One panel shows at a time, as there is one widget. `Show` replaces the panel on screen, whoever
showed it, and the replaced panel's calls then return `false` (with a debug warning). A
resource's panel hides when the resource stops. When `native-tithing` stops, it turns its HUD
context off and removes the `Tithing` datastore.

## Events

Local client events, for resources that want to know when the panel changes hands:

| Event | Arguments |
| --- | --- |
| `native-tithing:shown` | the owner |
| `native-tithing:replaced` | the previous owner, the new owner (only when they differ) |
| `native-tithing:hidden` | the owner |

## Config and debug

`config.lua`:

| Setting | Default | |
| --- | --- | --- |
| `hudContext` | `"HUD_CTX_TITHING"` | The HUD context on while the panel shows. `HUD_CTX_TITHING` shows the panel's HUD slot (`CAMP_SUPPLY`) and fades out the game's own cash, which the panel shows itself. `HUD_CTX_IN_CAMP_WITH_SUPPLIES` hides the panel in RedM (TI19), so it isn't an option. `false` leaves it to the resource |

It sets no library settings (each keeps its default, so every interrupt check is off). The panel is information only: like native-hud it
never closes for the player's state, and the game hides it wherever it hides the HUD.

Debug and trace come from the library: convars `native_tithing_debug` and `native_tithing_trace`,
log prefix `[NativeTithing]`. `/native_tithing state` prints the owner, the line, the supplies,
both amounts and the HUD context.

## Core design

```
native-tithing/
  fxmanifest.lua
  config.lua
  client/
    api.lua       consumers' include: NativeTithing and panel objects
    panel.lua     the one panel: owner, values, merge and checks, fields, the HUD context
    bridge.lua    exports behind api.lua, resource stop
    commands.lua  /native_tithing state
```

- **Fields.** Written with `NativeLib.Bind` under `Tithing`, by dotted path, so a field is only
  written when it changed. Hiding leaves the fields as they are (story mode keeps its datastore
  for the whole session); the next `Show` writes every field again.
- **Loops.** None: the panel only writes when a resource calls it.
- **Library.** `Util`, `Bind` and `Text` by local alias. Nothing here is repeated by another
  resource, so nothing moved into the library.
- **Tests.** `tests/native-tithing/panel_test.lua` and
  `tests/example-tithing/tithing_command_test.lua` (CI step "Unit tests"), on the library's mocks
  with the real `native-lib`: every field, the supply line and its colors at each edge, rounding,
  merging and clearing, bad values, that an unchanged update writes nothing, ownership (replace,
  stale calls, hide by another resource, resource stop), `hudContext = false`, the core's stop,
  then every `/tithing` command of the example.
- **Example.** `[examples]/example-tithing`: `/tithing` shows a sample camp, `/tithing donate
  <dollars>` moves cash into the funds, `/tithing supplies <health> <ammo> <food>`, `/tithing text
  <words>`, `/tithing sign [sign]` (both rows' sign; none gives `$` back), `/tithing box` marks a spot where the panel shows within 3 m (as the game shows its own
  by a camp's box), `/tithing off`.

## The game's data

`ScriptDatastoreRoot.Tithing`, as `init_all_sp` adds it:

| Field | Type | Read by |
| --- | --- | --- |
| `Supplies` | string | `TXT_Supplies` (rich text, one line, right aligned) |
| `CampFunds.dollars`, `CampFunds.cents` | int | `PAN_CampFunds` (`money_value` template), next to `HUD_TEXTURES` / `CAMP_TENT` |
| `PlayerCash.dollars`, `PlayerCash.cents` | int | `PAN_PlayerCash` (`money_value` template), next to `HUD_TEXTURES` / `CASH_ARTHUR` |
| `CampFunds.sign`, `PlayerCash.sign` | string | `money_value`'s `TXTSign` `RawText` (fixed `$` until written); the core writes `$` by default |

The grid has the HUD visibility slot `HUD_VISIBILITY_SLOT_CAMP_SUPPLY`, which `HUD_CTX_TITHING`
and `HUD_CTX_IN_CAMP_WITH_SUPPLIES` show. The camps enable `HUD_CTX_IN_CAMP_WITH_SUPPLIES` in camp
and `HUD_CTX_TITHING` near the box, and write the line as each supply's color tag and icon
(`~COLOR_RED~~BLIP_SUPPLY_ICON_HEALTH~`, then `_AMMO`, then `_FOOD`, no text), the camp's cash and
`MONEY::_MONEY_GET_CASH_BALANCE()`, each split with `floor(cents / 100)` and `cents % 100`.

## Not in this resource

- `HUD_CTX_TITHING_NOGANG_CASH` hides the `CAMP_CASH` slot, which is the story mode ledger's camp
  money (`SP_CAMP_CASH`, `Ledger.CampMoneyLevel` in `hud/money_ammo`), not this panel.
- The tithing box's prompts, the ledger and its donation menus: those are game scripts and a
  shop-style menu, which a resource can build with native-shop.

## In-game answers

From the in-game run (TI1-TI24, 2026-10-28):

- The panel shows at the top right at once, with no fade, and the game's cash fades out while it
  shows (`HUD_CTX_TITHING`). It hides with the HUD while paused and stays while riding or aiming.
- The supply icons (`BLIP_SUPPLY_ICON_*` tags) and both money icons draw in RedM, in their colors;
  the blips draw too. Text and icons sit on one line, text first.
- Amounts jump to a new value (no count up). Large amounts show in full with no thousands
  separators (the game's widget), and the panel grows to the left; a long line grows to the left
  and doesn't wrap. Cents show as "$0.05" and "$0.50".
- `sign` (2026-12-01, D18) replaces the `$` with what is written: `-` showed `-1680.00`.
- `HUD_CTX_IN_CAMP_WITH_SUPPLIES` hides the panel instead of keeping the cash on screen, so it was
  taken out of the config's options.

## Open questions

For Senexis; the build uses the first answer until told otherwise.

1. **Own resource.** The panel is small enough to be a part of native-hud, like the corner lines;
   it is its own resource because it has its own widget, slot and context, and nothing to share
   with the match HUD. Keep it apart, or fold it into native-hud?
2. **Player cash.** The panel never reads the game's cash (`_MONEY_GET_CASH_BALANCE`), since
   servers keep money in their framework. Should `playerCash = "game"` read it anyway?
3. **The icons in RedM.** Answered: they draw (see In-game answers).
