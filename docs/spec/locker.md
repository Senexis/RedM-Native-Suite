# native-locker

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-locker` lets any resource show the game's own weapon locker: the Red Dead Online
screen where the player equips their guns and bows to a slot, stores them in the locker or stows
them on their horse. The resource owns the weapons (it says which the player has and where each
one is); the locker shows them as the game does, works out each move by the game's rules, and
sends it to the resource (or the server) as an event with the game's plan. It moves nothing
itself ([ui-only.md](../notes/ui-only.md), U6, 2026-10-25): the handler moves the weapons with
the `ApplyMoves` helper or each weapon's handle, or refuses with a reason. It is new in the suite (no old
resource), built on [native-lib](lib.md) in v2's style, and needs no NUI.

Sources: the game's UI files (`weapon_locker_launcher_flow`, the `weapon_locker` app and its
`weapons_page`) and the game's own script for it (`weapon_locker` in `script_mp_rel`, which
doesn't run on RedM), both in the shared reference copy. Nothing from them is committed.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [The game's rules](#the-games-rules)
4. [Client API](#client-api)
5. [Server API](#server-api)
6. [Config](#config)
7. [Resource layout](#resource-layout)
8. [Simplifications](#simplifications)
9. [Testing](#testing)
10. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua of the server's own resource
dependency "native-locker"
client_script "@native-locker/client/api.lua"
```

```lua
CreateThread(function()
    NativeLocker.Open({
        weapons = {
            { id = 1, weapon = "WEAPON_REVOLVER_CATTLEMAN", place = "equipped", slot = "sidearm" },
            { id = 2, weapon = "WEAPON_REPEATER_CARBINE", place = "locker" },
            { id = 3, weapon = "WEAPON_BOW", place = "horse" },
        },
    })
end)

NativeLocker.AddEventHandler("move", function(event)
    for _, move in ipairs(event.moves) do
        MyInventory.SetWeaponPlace(move.id, move.place, move.slot)
    end
end)
```

## The game UI

- App `weapon_locker` (launched by hash), channel `WEAPON_LOCKER_MENU`.
- Datastore `weapon_locker`: `header_text` (a string), `footer_text`, `footer_color`.
- Datastore `weapon_locker.weapons_page`: `weapon_list` (a UI item list with the
  `pm_dynamic_text_and_end_image` template: label, end icon, stat values), the empty hint
  (`weapon_list_hint_visible`, `weapon_list_hint_label`, a text hash), `weapon_stat_visible`, the
  five stat bars (`WeaponPowerNew`, `WeaponRangeNew`, `WeaponAccuracyNew`, `WeaponFireRateNew`,
  `WeaponReloadNew`) and the filter tabs (`tabCount`, `tabName`, `tabIndex`, `tabStartIndex`).
- The tab events (`TAB_PAGE_INCREMENT` and `_DECREMENT`) come with
  `WEAPON_LOCKER_UI_EVENT_WEAPONS_FILTER`; focus and prompts come as the usual item events.
- Texts: `WL_HEADER`, `WL_FILTER_ALL/LOCKER/HORSE/EQUIPPED`, `WL_NUMBER_STORED_IN_WL`,
  `WL_NUMBER_STOWED_ON_HORSE`, `WL_NUMBER_EQUIPPED`, `WL_FOOTER_ALWAYS_SIDEARMS`,
  `WL_TICKER_EQUIPPED_TO` ("~1p~ equipped to ~2p~"), `WL_STORE_IN_LOCKER`, `WL_STOW_ON_HORSE`.
  The equip prompts, slot names and empty hints only exist as hashes in the script (equip sidearm
  `1588146127`, off-hand `-327947319`, shoulder `108789798`, back `297513196`; slots sidearm
  `258571561`, off-hand `-2078679563`, shoulder `-1522249011`, back `1282885388`; empty locker
  `-2012945523`, empty horse `-1705332461`); each has an English fallback in `en.lua`.
- End icons `MENU_ICON_HOLSTER`, `MENU_ICON_ON_HORSE`, `MENU_ICON_WEAPON_LOCKER`; copies of one
  weapon are marked with the club and diamond the game uses.

## The game's rules

Read from the script and kept:

- Four tabs: All, Locker, Horse, Equipped. Only guns and bows are listed, in the order pistols,
  revolvers, shotguns, repeaters, rifles, bows, then anything else.
- Each row has an equip prompt for each of its two slots, Store in Locker and Stow on your horse.
- One-handed guns take the sidearm (attach point 2) or off-hand (3); long arms the shoulder (10)
  or back (9); bows their own shoulder (8) and back (7).
- The off-hand needs the off-hand holster upgrade and two or more one-handed guns.
- The sidearm can't be moved, stored or stowed; the footer says so on that row.
- The footer counts what is stored, stowed and equipped, for the tab shown.
- An equip posts the ticker "&lt;weapon&gt; equipped to &lt;slot&gt;".
- The player's weapons are holstered when it opens.

## Client API

`NativeLocker` (from `@native-locker/client/api.lua`): `GetGameText`, `Open`,
`Close`, `IsOpen`, `SetWeapons`, `GetWeapon(id)` (a handle with every U12 form for `label`,
`place`, `slot`, `stats` and `mark`; `unset`), `UpdateWeapon`, `ApplyMoves(moves)` (the helper
that moves weapons as a plan says, with the game's sound and ticker; nothing calls it by default),
`ShowReason(reason)`, `SetTab`, `GetWeapons`, `SetDebug`, `AddEventHandler(name, handler,
options)` with the events `open` (with a `before` phase that can cancel), `close`, `focus`, `tab`
and `move` (`weapon` as its handle, `action`, `slot`, `moves`, and `Refuse(reason)`). The docs site has the full
reference (`/locker/`).

## Server API

`NativeLocker` (from `@native-locker/server/api.lua`): `GetGameText`,
`OpenFor(player, definition)`, `CloseFor(player)`, `SetMoveHandler(handler)`,
`ApplyMovesFor(player, moves)`, `UpdateWeaponFor(player, id, patch)`. A locker the server opens
sends each move to the server (shape check, rate limit, queue); the handler moves what it allows
with `ApplyMovesFor`, and its `false, reason` shows the reason in the footer.

## Config

`native-locker/config.lua`: `reasonMs`, `notifyDurationMs` and `sounds`.
It also sets the `"menu"` interrupts preset with melee,
riding, cover and the cinematic camera on.

## Resource layout

```
native-locker/
    fxmanifest.lua
    config.lua
    locales/en.lua
    client/
        api.lua       the consumer side (NativeLocker)
        weapons.lua   classifying weapons, slots, order, marks, prompts and planning moves
        render.lua    the datastores: header, footer, tabs, rows, stat bars
        locker.lua    the open locker: events, moves, ticker, interrupts
        bridge.lua    exports and the server's open and close events
        commands.lua  /native_locker state
    server/
        api.lua       OpenFor, CloseFor, SetMoveHandler
        main.lua      the move callback and the opened and closed events
[examples]/example-locker/
    /locker [nohorse|nooffhand|equipped|server], a before handler, a server move handler
tests/native-locker/            the offline tests (tests/example-locker/ for the example)
docs/site/locker/
```

## Simplifications

- **Moving a displaced weapon.** The game's script reshuffles the whole loadout when a slot is
  taken. The locker uses one short rule instead: the two weapons swap when the moving one was in
  the other slot, else the displaced one takes its free second slot, else it goes on the horse (or
  in the locker without a horse). Every weapon that moves is in the event.
- **The ped.** The locker doesn't give, take or attach weapons on the player's ped; the resource
  does that from the `move` event, as it owns the inventory.
- **Off-hand upgrade.** The game reads the upgrade from the player's stats; here it is
  the definition's `offhand` (on by default).

## Testing

`tests/native-locker/` and `tests/example-locker/` run native-locker and
example-locker on the real library with the app mocked. Both in-game rounds are answered (see
[in-game-results.md](../notes/in-game-results.md)).

## Open questions

None left. Answered:

- Name: `native-locker` (Senexis, 2026-10-29), formerly `native-weapon-locker`.
- Weapons on the ped: the locker moves nothing itself (the UI-only rule, see
  [ui-only.md](../notes/ui-only.md));
  the resource moves its weapons from the `move` event.
- Ticker (WL16, 2026-10-29): with native-playstyle's struct layout and
  `NativeLib.Feed.PostTicker`, it shows and goes away, with no crash.
- Texts (WL1): every text key and hash-only label resolves in RedM.
- Weapon natives (WL35): every group sorts right, so the natives work.
- Off-hand default: `Config.offhandHolster` became the locker's `offhand` key in the config
  audit.
- Server API: `ApplyMovesFor` and `UpdateWeaponFor` were added in the UI-only rework.
- In-game findings (2026-10-29): the footer shows color tags as text and ignores
  `footer_color` (the game's script never changes it either), so a refusal's reason is white
  (WL20, WL30, WL38, WL39, and a probe of five ways to color it); `horse = false` hides Stow on your horse instead of
  turning it off (WL24); an interrupt that closes the locker says why at the top left (WL32);
  the All tab has no count in the footer, as in the game's script (WL19).
- Core cleanup run (2026-11-29, CU22, CU23): with a gun drawn, `/locker` puts it away as the
  locker opens; focusing the equipped Cattleman grays Store in Locker, Stow on your Horse, Equip
  Sidearm and Equip Off-Hand Sidearm, and the footer reads "You always need a Sidearm equipped".
  The Schofield swap (CU24) is still open.
