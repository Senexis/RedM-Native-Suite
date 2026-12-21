# Needs scripts: answers (2026-12-01)

The questions the in-game runs of 2026-12-01 left for the game's scripts, looked up in the
installed game's scripts (build 1491) and data with the game closed. Each section gives the
question, the evidence, the answer and the change it suggests.

## 1. native-documents: no paper in the hands while reading a newspaper

**Question.** Which prop, attachment and animation the game's newspaper reading uses; the journal
shows its prop, the newspaper shows none.

**Evidence.**

- `doc_newspaper` func_66 starts the hold by the item's `tag_interaction_type` tag:
  `ci_tag_paper_newspaper` runs `START_TASK_ITEM_INTERACTION(PLAYER_PED_ID(), item,
  document_inspect@newspaper_intro, 1, …)`, then `document_inspect@newspaper_base`.
- The prop is the item's catalog model: `document_newspaper_ed_10` (and every
  `document_newspaper_ed_*`) has `<model>p_cs_newspaper_02x</model>` and the tag
  `ci_tag_paper_newspaper`. No script creates or requests `p_cs_newspaper_02x`
  (`doc_newspaper` never names it); `doc_newspaper` func_4/func_5 read the held prop back with
  `_GET_ITEM_INTERACTION_ENTITY_FROM_PED(ped, PrimaryItem)` and put the edition on it with
  `SET_CUSTOM_TEXTURES_ON_OBJECT`. `short_update` links the newspaper movie with
  `UI_MOVIEVIEW_SET_RENDER_TARGET(…, p_cs_newspaper_02x)`.

**Answer.** The engine spawns the prop from the item's catalog model through the item
interaction; the script never makes one. The game only reads newspapers it has in the satchel,
so the likely gap is that the player has no `document_newspaper_ed_*` item: the interaction plays
its pose with nothing to hold. The journal works because `document_player_journal` is in every
player's inventory.

**Suggested change (native-documents; its owner is editing it).** Either give the player the
edition's item before `StartTaskItemInteraction` (and take it back after), or create
`p_cs_newspaper_02x` and hold it with `_TASK_ITEM_INTERACTION_2` (`current.entity` path the
resource already has), then put the edition on it with `SET_CUSTOM_TEXTURES_ON_OBJECT`, as
`doc_newspaper` func_4 does. In-game check: opening a newspaper shows the paper in both hands.

**Follow-up (2026-12-02): the printed page.** With the prop held the paper was blank.
`SET_CUSTOM_TEXTURES_ON_OBJECT` is not how the game prints an edition: `doc_newspaper` calls it
(func_186) only with the streamed TXD of the item's `UI_ITEMVIEWER` texture (func_39 / func_185),
and `short_update` func_182 skips that path for items tagged `ci_tag_paper_newspaper` (func_828).
For those it requests the edition's screen as a UI scene, `UI_REQUEST_SCENE(func_830(item), -2)`
(`NEWSPAPERS/NEWSPAPER_NH_01` for `document_newspaper_ed_01_nh`), and points the scene's movie
view at the prop's model, `UI_MOVIEVIEW_SET_RENDER_TARGET(UI_GET_SCENE_UIOBJECT(scene),
P_CS_NEWSPAPER_02X)`, every frame until that is done while `IS_PED_RUNNING_INSPECTION_TASK`
holds (func_831); a new item or the put-away releases it with `_0xF1E6979C0B779985(&scene)`. No
script registers `p_newpaper01x` or loads `<PAPER>_E<NN>_MAIN`: the screen's
`uiRenderTargetModelBehavior` and `Resources` do. native-documents now does the same and drops its
own render target, dictionaries and `SET_CUSTOM_TEXTURES_ON_OBJECT`.

## 2. example-gunsmith: prices

**Question.** Real prices of `WEAPON_REVOLVER_CATTLEMAN_MEXICAN` (Flaco's) and
`WEAPON_PISTOL_M1899`; which other weapons have no price; metal swatch prices.

**Evidence (catalog_sp / catalog_mp).**

| Item | catalog_sp | catalog_mp |
| --- | --- | --- |
| `weapon_revolver_cattleman_mexican` | no acquire cost (`ci_category_weapon_unique`, `ITEM_FLAG_LEGENDARY`) | none |
| `weapon_pistol_m1899` | `COST_SHOP_DEFAULT` $350.00 | `COST_SHOP_DEFAULT` $999.99 (coupons $699.99 / $499.99) |

Weapons on the example's tabs with no cash price:

- catalog_mp: `weapon_revolver_cattleman_mexican`, `weapon_thrown_bolas_hawkmoth`,
  `weapon_thrown_bolas_intertwined`, `weapon_thrown_bolas_ironspiked`,
  `weapon_melee_davy_lantern`, `weapon_lasso`, `weapon_melee_knife`, `weapon_melee_lantern`;
  gold only: `weapon_melee_machete_collector` (6 gold), `weapon_melee_knife_trader` (5 gold).
- catalog_sp has no entry at all for the Online weapons (Navy, Elephant Rifle, bolas, the
  improved kits and so on) and no price for the bow, lasso, kits, lanterns and knife.

Metal swatches (`weapon_mod_metals_menu`, pages of `component_shortarm_*_material_N`):
catalog_sp sells them for cash (`COST_SHOP_DEFAULT`; barrel 1-8: $4.00, $4.50, $4.75, $5.50,
$6.00, $6.50, $8.00 (7), $7.25 (8); frame 1-8: $6.00, $6.50, $7.25, $8.50, $9.00, $9.50,
$12.00 (7), $10.75 (8)). catalog_mp has no cash price: gold 1-5 (`COST_GOLD`) for 1-8 and
`COST_FREE` for 9 and 10. native-lib's price reader takes `COST_SHOP_DEFAULT`, then `COST_GOLD`,
then `COST_FREE`, so in Online data the swatches show gold prices.

**Answer / implemented.** Flaco's Revolver has no game price anywhere; the example keeps its own
$150. The M1899's fallback is now catalog_sp's $350 (was $125); it is used only when the item
database gives none.

## 3. native-map: what the player card's subheading shows

**Evidence.** `map_app_event_handler` (mp) func_50 builds the `map_card_player` item:
`name` = the player's name, `description` = hash `0xE5FAADBB`, `description_title` = hash 0,
`imageTXD` = the headshot, `hint_name` = `0xE2FEED12` ("Player Rank"), `hint_value` = the rank
(func_98: `_NETWORK_GET_RANK` for the local player, else a global per player). func_56, the only
later write to the same slots, fills a job card's UGC description (`UGC_GET_CACHED_DESCRIPTION`).

**Answer.** The game writes nothing in the player card's subheading (hash 0): no posse name,
title or rank. The rank goes in the hint row ("Player Rank" and the number). Spec open question
answered in `docs/spec/map.md`.

**Suggested change.** None: no UI file binds `hint_name` or `hint_value` (`map_card_player` binds
only `name`, `description_title`, `imageTX` / `imageTXD` and `description`; checked 2026-12-02), so
the game's rank write shows nothing and a `rank` key would write fields no card draws.

## 4. native-leaderboard: the scroll axis

**Evidence.** PC `data/control/default.meta` (update_4): `INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD`
→ `INPUT_DOCUMENT_SCROLL`, which reads `MOUSE_WHEEL_DOWN` (source) / `MOUSE_WHEEL_UP` (secondary)
and the axis `KEY_UP`, `KEY_DOWN`. Controller layouts map it to `INPUT_RADIAL_MENU_NAV_UD`.

**Answer.** On keyboard and mouse it is the mouse wheel and the Up/Down arrow keys; positive is
down (wheel down, Down arrow). native-leaderboard's `Config.cursorControls.axes` reads it with
positive = down (78c2f386).

**In game (12-02).** `/leaderboard_example showdown`: Down twice moved to row 3, but wheel-down
notches left the highlight on row 1. The app's input contexts set the action context
`MidGameOnlineLeaderboardOverride` (ICS_OVERRIDE; `OnlineLeaderboardEndScreen` for the results),
and `settings.meta` gives that context `DisallowedActions` `INPUT_NEXT_WEAPON` and
`INPUT_PREV_WEAPON`, the wheel's on-foot controls, so reading those does nothing while the app runs.
Reading `INPUT_FRONTEND_RIGHT_AXIS_Y` (the frontend's wheel axis) didn't help either. The input
probe (`native_leaderboard_input_probe 1`, every wheel-mapped control of `default.meta`, enabled
and disabled reads, pads 0 and 2) showed a Down arrow on `INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD`
only (disabled just pressed, normal 1.0; `INPUT_FRONTEND_DOWN` read nothing), and wheel notches
on no control at all; `native_leaderboard_trace 1` printed nothing for them, though the screen
then dropped events other than `ITEM_SELECTED` untraced (it traces them now). While the
`leaderboards` app runs, a script can't read the wheel on a control: the cursor moves with the
arrow keys only.

## 5. native-fishing: Keep and Throw Back

**Evidence.** `fishing_core` (mp) func_282: case 5 `MGFSH_CTX_THROW_BACK` ("Throw Back") on
`INPUT_MINIGAME_FISHING_RELEASE_FISH`; case 6 `MGFSH_CTX_KEEP` ("Keep") on
`INPUT_MINIGAME_FISHING_KEEP_FISH`, both short timed-event press prompts. PC default.meta:
`KEEP_FISH` → `INPUT_CONTEXT_Y` (E), `RELEASE_FISH` → `INPUT_CONTEXT_B` (F).

**Implemented.** example-fishing's `Config.controls` now uses the game's two controls (were
`INPUT_ATTACK` / `INPUT_AIM`); the texts already matched. The labels live in the `mgfsh`
database, which only loads with fishing, so the example keeps its own locale strings. In-game
check: `/fish`, the prompts read **E Keep** and **F Throw Back**, E keeps and F throws back. If the
minigame controls do not read outside fishing, use `INPUT_CONTEXT_Y` / `INPUT_CONTEXT_B` (same
keys).

## 6. native-minigames: what opens the poker rules

**Evidence.** The player menu's Rules row (`root_minigame_options`, `RULES_LINK`) and the landing's
`rulesLink` (hint `NET_MG_CONTEXT_RULES` "Poker Rules", `uiInputMessageToggleExtraInfo`) both send
`PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_RULES_EVENT` (`0xA74F87E3`) on channel `PLAYER_MENU`;
`player_menu` func_87 gives the row the footer `MINIGAME_RULES_FOOTER`. The poker script `tg_p`
(func_993) launches the UI app `translation_overlay` with entry `minigame`
(`LAUNCH_UIAPP_BY_HASH_WITH_ENTRY`); no script opens `minigames_menu_flow`.

**Answer (partly open).** The rules come from the minigame script, not the player menu: the event
reaches the running game script, which opens the `translation_overlay` app's `minigame` entry. The
switch case that turns the event into the launch is not indexed, so the exact link is unconfirmed.

**Suggested change.** example-playermenu: on the `minigame` page's `rules` select (and the
landing's), toggle example-minigames' rules menu when a table is open (the same
`toggleRules` its `/poker rules` runs).

## 7. native-ledger: mouse and the camp cash slot

**Evidence.** No game script contains `LedgerEntityIndex` (`ledger_root` binds it). The camp
scripts (`camp_*`) register render target `ledger_ct`, fill the `Ledger` container and drive it
with prompts and `Ledger_Sounds`. They enable `hud_ctx_in_camp`,
`hud_ctx_in_camp_with_supplies` and `hud_ctx_tithing` around the ledger and camp.

**Answer.** Camps do not write `LedgerEntityIndex`; mouse picking on the book is the UI's own (the
model render target), as the f17c9eda in-game run showed. The camp cash slot is the HUD's
tithing / camp-supplies context: `_ENABLE_HUD_CONTEXT(hud_ctx_tithing)` and
`hud_ctx_in_camp_with_supplies`, not a ledger field.

**Suggested change.** native-ledger could enable `hud_ctx_tithing` (option) while the book is
open; in-game check that the camp cash slot then shows over it.

## 8. Player menu: Quit to Free Roam, access, infighting

**Evidence.** `flow_mp` state `choose_alert_screen_exit_event` sends
`PLAYER_MENU_CHOOSE_EXIT_ALERT_SCREEN`; `player_menu` func_29 answers with
`to_verify_exit_posse_member` (`0x8DEB9ACF`) when the player is in an active posse and is not its
leader alone in it (`NETWORK_IS_GANG_ACTIVE`, `NETWORK_GET_GANG_LEADER`,
`NETWORK_GET_NUM_GANG_MEMBERS == 1`), else `to_verify_exit_solo` (`0x39647898`). Bodies:
`NM_MW_VERIFY_EXIT_SOLO` "Are you sure you want to quit to Free Roam?",
`NM_MW_VERIFY_EXIT_POSSE_MEMBER` adds "You will be leaving your current Posse behind."
Access rows: footers `HORSE_ACCESS_FOOTER` / `HORSE_ACCESS_OVERRIDDEN_FOOTER`,
`CARGO_ACCESS_FOOTER`, `VEHICLE_ACCESS_FOOTER` / `VEHICLE_ACCESS_OVERRIDDEN_FOOTER` (func_499-501).
Infighting (func_517): `POSSE_VERSUS_INFIGHTING_FOOTER` / `POSSE_VERSUS_FFA_INFIGHTING_FOOTER`,
or a reason: `PV_TEAM_INFIGHTING_TOO_FEW`, `PV_TEAM_INFIGHTING_TOO_FEW_AVAILABLE`,
`PV_INFIGHTING_TOO_FEW`, `PV_INFIGHTING_TOO_FEW_AVAILABLE`,
`PV_TEAM_INFIGHTING_CANNOT_FIGHT_HERE`.

**Answer.** native-playermenu always links `to_verify_exit_solo`; the game picks the posse alert
for a posse member. The access and infighting rows pick their footer from state (overridden
access; too few members, too few available, cannot fight here).

**Done (2026-12-02).** native-playermenu's `main` page takes `quitAlert` (`"solo"` or
`"posseMember"`) and links the wrapper by it; example-playermenu passes it from its posse state.
The access and infighting footers depend on game state, so they stay with the owner (the rows
send `focus`; `main`'s `footer` is the line).

## 9. Group D leftovers

- **D1** `0xED148226` (`centred_scoreboard`): no script pushes the hash, `0x34344E03` or
  `MP_SCOREBOARD`: dead (C).
- **D3** wanted posters: target `script_rt_posterWantedAliveDocWormwood_ct` is sampled by
  `p_cs_wantedalive01x` (and `_copy`) and `p_cs_poster2horfold`; `bounty_poster` and
  `fm_mission_controller` func_5126 name the model. native-bounties renders on its own props.
- **D21** `fivefingerfillet_rt`: model `p_fivefingerfillet_rt` (`script_rt_fivefingerfillet`);
  `fillet_sp` drives the game with the MGM system `FiveFingerFillet`. Next: native-minigames.
- **D7** `shop_catalog` (`0x35DE91D2`) and `shop_collectibles_main_flow` (`0x2C3B6D56`): no
  script pushes either: dead (C).

## 10. Dividers: what the game writes

Questions left by the divider audit (`tests/support/dividers.lua`): does the game hide or fill
the fields that sit between two stacked dividers, and what it writes in the fast travel row
backgrounds and the Quick Join lines.

**Online Options price (`options_data.price_details`).** `net_main_offline` func_4206 adds
`price_details.visible` false. `player_menu` (mp) writes it true only in func_29's focus case
`0xA0FBD836` (Change Appearance, with the details text `NM_FR_CHARACTER_DETAILS_INFO`; func_973 →
func_1680 fills the reroll fee: free, gold or cash). On focus change func_86 → func_459 runs
func_367 when the row left is Change Appearance, Hostility (`0xBF97FE75`) or Passive
(`0x04531F7A`); func_367 empties the text (func_1065), the picture (func_1066) and writes
`visible` false (func_1067). Passive (func_67, func_68) and Hostility (func_93) write a picture
and text but no price. **Answer:** the price shows only on Change Appearance; every other row
shows the unbound `HorizontalDivider` right over `pm_footer_divider`, in the base game too.
Nothing to change.

**Lobby Starting Inventory (`lobby_starting_inventory_data`).** `net_mc_vs_mission_intro`
func_1658 builds the list (Default, Gamble, then the kits) with `item_info_visible` false; the
focus handler (func_423, `net_ugc_lobby_ui_event_starting_inventory_select`) calls func_299:
Default writes `item_info_visible`, `item_use_gold_price` and `item_use_cash_price` false;
Gamble writes info and cash true, title `MP_STARTING_WEAPON_OPTION_GAMBLE`, contents
`MP_LOBBY_GAMBLE_DESCRIPTION`, $5.00 (`l5 = 500` cents); a kit writes info and gold true, title
`MP_STARTING_WEAPON_CONTENTS` ("Contents") and the kit's gold price. **Answer:** the panel
never shows without a price; with it, `Price_Separator_Bottom` always sits on the footer
divider (stacked in the base game). **Changed:** example-lobby's Default has no title or
contents (no panel, as the game) and Gamble costs $5.00 (was free, which showed $0.00).

**Lobby Purchases (`lobby_purchases_data`).** func_1284 adds
`lobby_purchase_refill_price_visible` true. func_423 on focus: ammo rows (func_595) hide the
description and icons and show the price; provisions and consumables (func_596) show the
description and effect icons and hide the price; Restock all and Clean all show the
description and price, no icons. **Answer:** the unbound `Separator_Bottom` sits on the footer
divider for every row, in the base game too. native-lobby already writes the three cases from
the keys; nothing to change.

**Trader Materials (`TraderMenu.Info.Price`).** `shop_camp_butchertable` (mp) func_316 adds
`Price.visible` false; func_767 (Materials) writes it false, func_1238 (Production) true only
while func_1847 offers a quick resupply, func_1239 (Goods) true only while func_774 (goods) is
above 0. **Answer:** Materials always stacks `GRD_INFO`'s divider on the footer divider, and
Production and Goods do when their price is hidden; the base game draws the same.

**Fast travel row backgrounds.** `net_fast_travel_barker` (mp) func_282 builds each
`Fast_Travel_Location_<n>` (`ft_dynamic_text_and_price`) with func_337 (enabled, visible, main
color, link, channel, select and focus hashes, the prompt fields) and func_330
(`dynamic_list_item_raw_text_entry`, `extra_int_field_one_value`, `_two_value`). No game script
contains the string `dynamic_list_item_background_visible`. **Answer:** the game never writes
it, so its rows show the `BACKGROUND_IMAGE` box as ours do. Nothing to change.

**Quick Join lines (`match_data`, native-playermenu `matchmaking`).** `net_main_offline`
func_4203 adds the container, `cancel_matchmaking_visible` false and (func_5817) eight rows
holding placeholder names (`Match_Making_Title`, `_Players`, `_Seats`, `_Game_Type`, `_Cap`,
`_Buy_In`, `_Blinds`, `_Rake`). func_900, when matchmaking starts, writes row 1: the playlist's
label (func_2615: `NET_PLAYLIST_FEATURED_SERIES_001`, `NET_PLAYLIST_ELIMINATION_*`,
`NET_PLAYLIST_ADVERSARY_SERIES_*`, `NM_BUCKET_*`, ...), a UGC mission's name or func_2616's
label; row 2: `NM_PLAYLIST_MATCHMADE_PLAYERS` with 1 ("Matched Players: 1"); then removes the
other six rows. It is the only writer in `net_main_offline`. `player_menu` func_372 shows Exit
Matchmaking (`cancel_matchmaking_visible`) and the root row `MATCHMAKING_ACTIVE_LINK` ("Quick
Join [Matchmaking]") while the matchmaking state (`g1572887.f_72.f_40`) is 2 to 15.
**Answer:** two lines, the series and the matched players, while matchmaking runs.
**Changed:** example-playermenu writes "Showdown Series" and "Matched Players: 3" (was "Looking
for a Showdown Series" and "Players: 3/8").

In-game checks:

- `/lobby`, Starting Inventory: Default shows no panel (only the lines), Gamble shows its text and
  $5.00, the kit its contents and $25.00.
- `/playermenu join`: the two lines read "Showdown Series" and "Matched Players: 3". Failed
  2026-12-02: no update_4 flow loads the Quick Join screen (`sidemenus/player_menu/mp/matchmaking`
  is only in data_0's unused `pm_flow_matchmaking`), so no line shows, the game's own included.
  native-playermenu's `matchmaking.active` now shows matchmaking where the game does, on the root
  page (player-menu spec checks 19 and 21).

## Still open

- 6: the exact `player_menu` / `tg_p` link from the rules event to the overlay launch.
- D16 (lobby transition card textures and order) and the lobby spec's nominated-playlist
  questions: not researched here (native-hud and native-lobby are being edited).
