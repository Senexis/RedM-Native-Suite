# Shop prompt keys

Which keys a script prompt can use over native-shop's menu, besides the seven prompts the shop's
UI draws through `GenericShop.Prompts`. Sources: the game's control files (`settings.meta`,
`common.meta`), the shop's UI files and the game's shop scripts, then the in-game check below
(2026-12-02, keyboard and Xbox pad).

## How a script prompt draws over a UI app

- A script prompt hides while its control is disabled (admin menu AD7: the fly loop disabled the
  controls its prompts showed). native-shop disables only the controls in `input.lua`'s lists;
  none of the candidates below is in them, but `MENU_OFF` while the keyboard is up.
- While a UI app runs, a prompt draws only on a control the active control contexts reach. In the
  satchel, `INPUT_GAME_MENU_TAB_LEFT_SECONDARY` and `_RIGHT_SECONDARY` draw although the
  `Satchel` context doesn't list them, and `INPUT_GAME_MENU_LS` never does: the UI's input context
  name (`SATCHEL`) isn't a one-to-one copy of a `settings.meta` context, so the contexts below are
  evidence, not proof.
- native-shop lets only prompts of type 0 show while it is open
  (`UiPromptEnablePromptTypeThisFrame(0)`, `input.lua`).

## The two modes

| Mode | What sets the controls |
| --- | --- |
| Standing still (default) | `shops/generic_shop_ui_flow` switches the UI's input context to `SHOP_MENU` (`StateSetInputContext`, also its feedback context); native-shop sets no control context. |
| Walking (`allowWalking`, `NativeShop.AllowWalking(true)`) | As above, plus `SetControlContext(9, "OnlinePlayerMenu")` and `SetControlContext(10, 0)` every frame (`input.lua`), and the on-foot controls stay on but `WALK_OFF`. |

## The seven prompts' controls

From [game-ui.md](game-ui.md#prompts) and the shop's UI files (`fwuiInputMessage*` messages of
`uiScreenHotkeyBehavior` in `sidemenu/shops/*`):

| Prompt | Message | Control |
| --- | --- | --- |
| Select | `fwuiInputMessageAccept` / `MenuAcceptHold` | `INPUT_GAME_MENU_ACCEPT` |
| Option | `fwuiInputMessageMenuOption` / `MenuOptionHold` | `INPUT_GAME_MENU_OPTION` |
| Toggle | `fwuiInputMessageToggle` / `MenuToggleHold` | `INPUT_GAME_MENU_EXTRA_OPTION` |
| Info | `uiInputMessageToggleExtraInfo` | `INPUT_GAME_MENU_RS` |
| Modify, tabs | `_SELECT_MODIFY`, the tab bar (`menu_filter`) | `INPUT_GAME_MENU_TAB_LEFT`, `_RIGHT` |
| Adjust | `DATA_ADJUSTABLE_CHANGED` | `INPUT_GAME_MENU_LEFT`, `_RIGHT` |
| Back | `fwuiInputMessageBack` | `INPUT_GAME_MENU_CANCEL` |
| (the list) | | `INPUT_GAME_MENU_UP`, `_DOWN` |

## Standing still

`SHOP_MENU`'s control set isn't in the control files; the shop contexts there
(`settings.meta`) are:

| Context (line) | Controls |
| --- | --- |
| `GameMenu` (1519) | STICK_UP/DOWN/LEFT/RIGHT, ACCEPT, CANCEL, OPTION, EXTRA_OPTION, UP, DOWN, LEFT, RIGHT, TAB_LEFT, TAB_RIGHT, TAB_LEFT_SECONDARY, TAB_RIGHT_SECONDARY, SCROLL_FORWARD, SCROLL_BACKWARD, FRONTEND_PAUSE(_ALTERNATE), RS, LS, INSPECT_ZOOM, LEFT_AXIS_X/Y, SHOP_CHANGE_CURRENCY |
| `HorseShopMenu` (1618) | as `GameMenu` without LS, INSPECT_ZOOM and the axes |
| `ShopBrowsing` (1921) | UP, DOWN, LEFT, RIGHT only |
| `WildernessSuppliesShop` (2034) | STICK_*, ACCEPT, CANCEL, UP, DOWN, LEFT, RIGHT, TAB_LEFT, TAB_RIGHT, LOOK_LR/UD, SHOP_CHANGE_CURRENCY |
| `ShopCatalogue` (2308) | as `GameMenu` without STICK_* and the axes, plus LOOK_LR/UD; the game's shops set it at slot 4 while the catalog's item shows (`shop_general` `_SET_CONTROL_CONTEXT(4, SHOPCATALOGUE)`) |
| `OnlinePhotoStudioShop` (3664) | CONTEXT_LT, UP, DOWN, LEFT, RIGHT, TAB_LEFT, TAB_RIGHT, CANCEL, EXTRA_OPTION, INSPECT_ZOOM, MOVE_*, emotes |

The game's shop scripts draw their own script prompts over `shop_menu` on these controls:

| Control | Pad (`common.meta`) | The game's prompt |
| --- | --- | --- |
| `INPUT_GAME_MENU_TAB_LEFT_SECONDARY` | LT | `AUTH_ZOOM_OUT` (`shop_horse_shop` 40960) |
| `INPUT_GAME_MENU_TAB_RIGHT_SECONDARY` | RT | `AUTH_ZOOM_IN` (`shop_horse_shop` 40959) |
| `INPUT_GAME_MENU_LS` | L3 | "Offers & Rewards", "Pay Bounty", "Cripps Trading Co." (online `shop_general` 8161, `shop_bait`, `shop_tailor`, ...) |
| `INPUT_SHOP_CHANGE_CURRENCY` | | Use Gold, held `SHORT_TIMED_EVENT` (online `shop_bait` 8121, `shop_butcher`, ...) |
| `INPUT_INSPECT_ZOOM` | | the wardrobe's View (`WARDROBE_INSPECT_PROMPT`, online `shop_general` 13115), Flourish |

Free candidates standing still, so: TAB_LEFT_SECONDARY (Z), TAB_RIGHT_SECONDARY (X), LS,
SHOP_CHANGE_CURRENCY and INSPECT_ZOOM; and SCROLL_FORWARD / SCROLL_BACKWARD, which `GameMenu` maps
but no game shop prompt uses. `common.meta` maps no pad button to the scroll pair. Not candidates: the seven's controls, the
sticks and axes (no button), FRONTEND_PAUSE (the pause menu, which native-shop turns off).

## Walking

`OnlinePlayerMenu` (1780) maps ACCEPT, CANCEL, OPTION, EXTRA_OPTION, UP, DOWN, LEFT, RIGHT,
TAB_LEFT, TAB_RIGHT, SCROLL_FORWARD, SCROLL_BACKWARD and RS, and disallows INTERACT_LOCKON,
OPEN_JOURNAL, OPEN_SATCHEL_MENU, GAME_MENU_STICK_*, the poker controls, MINIGAME_QUIT and
CONTEXT_X/Y/A/B. Every menu control it maps but SCROLL_FORWARD / SCROLL_BACKWARD is one of the
seven's; it maps none of the key prompts' controls, which fits core test 27 (an extra prompt
didn't show while walking). Since the player is on foot, the on-foot controls native-shop leaves
on are candidates too: INPUT_WHISTLE, INPUT_RELOAD, INPUT_INTERACT_OPTION1.

## In-game check

`/demos prompt_keys` (standing still) and `/demos prompt_keys_walk` (walking) open a menu whose
Key Prompts row shows the key prompts and whose Other Keys row shows extras on SCROLL_FORWARD,
SCROLL_BACKWARD, WHISTLE, RELOAD and INTERACT_OPTION1, each labeled with its control; a press
shows "You used <name>" on the row. Tested on native-shop 16682ca9, when the Key Prompts row
also had SHOP_CHANGE_CURRENCY and INSPECT_ZOOM. Every key that drew also fired its prompt.

| Control | Keyboard / pad | Standing still | Walking |
| --- | --- | --- | --- |
| `INPUT_GAME_MENU_TAB_LEFT_SECONDARY` | Z / LT | draws | draws |
| `INPUT_GAME_MENU_TAB_RIGHT_SECONDARY` | X / RT | draws | draws |
| `INPUT_GAME_MENU_LS` | Left Ctrl / LS (L3) | draws | doesn't draw |
| `INPUT_SHOP_CHANGE_CURRENCY` | | doesn't draw | doesn't draw |
| `INPUT_INSPECT_ZOOM` | | doesn't draw | doesn't draw |
| `INPUT_GAME_MENU_SCROLL_FORWARD` | wheel up / none | draws (keyboard) | draws (keyboard) |
| `INPUT_GAME_MENU_SCROLL_BACKWARD` | wheel down / none | draws (keyboard) | draws (keyboard) |
| `INPUT_WHISTLE` | H | doesn't draw | draws (keyboard only) |
| `INPUT_RELOAD` | R | doesn't draw | draws (keyboard only) |
| `INPUT_INTERACT_OPTION1` | | doesn't draw | doesn't draw |

`/demos prompts` has the three key prompts as presses (row Key Prompts) and as holds (row Held
Key Prompts). On keyboard and pad, each works as a press and as a hold (a hold works once full),
and each plays the shop's `SELECT` when it works.

So the key prompts are `secondaryLeft`, `secondaryRight` and `stick` (standing still only);
`currency` and `inspect` left `Prompts.keys`. Not key prompts:

- The mouse wheel draws in both modes but scrolls a long menu's list (the 2-row test menu had
  nothing to scroll), and has no pad button.
- WHISTLE and RELOAD draw only while walking, on keyboard only, and aren't in `input.lua`'s
  walk-mode disable lists, so a press also whistles or reloads.

## Sound of a press

The game plays no sound for a script prompt: its scripts play one where they take the press. The
shops play `SELECT` in `HUD_SHOP_SOUNDSET` for a press they act on (`shop_general` 14832,
`shop_horse_shop` 15322), so
native-shop plays `SELECT` for a key or extra prompt it takes. A grayed out prompt never
completes, and a press while busy is ignored, both silently.
