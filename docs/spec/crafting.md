# native-crafting

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-crafting` shows the game's own crafting menu (the side menu a player gets at a campfire
or in camp: a filter of categories, a list of recipes, the ingredients of the focused recipe with
how many the player has, a tip line, and an Effects page with the item's description and the
core preview) for any resource, on [native-lib](lib.md).

The menu is a view with one decision point. It shows the recipes a resource gives it, each a
handle with a setter for every key the menu shows (whether it can be crafted, how many crafts,
each ingredient's count and whether it is enough), and when the player crafts, asks the resource
that opened it (its `onCraft` handler). That handler decides, on the server if it wants to, and
answers ok or a reason, then sets what changed. The menu works nothing out from an inventory and
changes nothing on its own answer ([ui-only.md](../notes/ui-only.md), U5 and U6, 2026-10-25);
`example-crafting` keeps the player's items and sets every key from them.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Recipes and ingredients](#recipes-and-ingredients)
4. [Crafting](#crafting)
5. [Prompts](#prompts)
6. [Client API](#client-api)
7. [Server API](#server-api)
8. [Config](#config)
9. [Resource layout](#resource-layout)
10. [Testing](#testing)
11. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua of the server's own resource
dependency "native-crafting"
client_script "@native-crafting/client/api.lua"
```

```lua
CreateThread(function()
    NativeCrafting.Open({
        title = "Workbench",
        recipes = {
            {
                id = "stew",
                itemDatabase = "CONSUMABLE_MEAT_STEW",
                category = "provisions",
                verb = "cook",
                crafts = 1,
                ingredients = {
                    { item = "venison", count = 1, itemDatabase = "PROVISION_MEAT_VENISON", have = 1 },
                    { item = "salt", count = 1, label = "Salt", have = 3 },
                },
            },
        },
        onCraft = function(craft)
            -- craft.recipe (the handle), craft.count, craft.ingredients: let the inventory decide
            local ok, reason = MyInventory.Craft(craft)
            craft.recipe:Update(MyInventory.GetKeys("stew")) -- craftable, crafts, ingredients
            return ok, reason
        end,
    })
end)
```

## The game UI

The UI is the game's `CRAFTING` UI app (flow block `crafting_flow`, from
`crafting_launcher_flow`), read from its UI files (`sidemenus/host_crafting`,
`sidemenus/crafting/sidemenu_crafting`, the `sidemenu/crafting/*` widgets) and the game's own
script (`simple_crafting`, MP and SP; `player_camp` uses the same app for the stew pot):

- **Flow**: the menu sits in the left-hand side menu host with slow motion, the `WheelHUDIn`
  post effect and the `crafting_menu` audio scene. The state machine `CRAFTING` has two
  transitions: `FOCUS_CAMERA` hides the menu (input context `CRAFTING_NO_MENU`) while the craft
  plays, and `RESTORE_MENU` brings it back. Closing is `_CLOSE_UIAPP_BY_HASH`.
- **Event channel** `CRAFTING_MENU`: `TAB_PAGE_INCREMENT`/`TAB_PAGE_DECREMENT` (a new filter tab;
  the index is read back from `filterIndex`, which the UI writes), `ITEM_FOCUSED` (the row's
  datastore id in the event), and `ITEM_SELECTED` with the hash `CRAFTING_MENU_ITEM_EVENT` (the
  row's accept, which the game treats as Craft).
- **Datastore** `CraftingDatastore`: `headerText` (label hash; the screen's default is the
  `CRAFTING` text), `filter` (the current tab's label hash), `filterCount`, `filterIndex`,
  `tipText` (raw, rich text), `variantVisible`, `variantIndex`, `variantCount` (the "1 of 3"
  under the ingredients header), `ShowIngredients`, `ShowRpgDescription` with `RPGDescription`
  (label hash), `ShowRpgPlayer`/`ShowRpgHorse` (the core meters of the game's item preview,
  `playerInfo.*`, which `_START_ITEM_PREVIEW` fills), the four ingredient icons `ingredient0..3`
  (`visible`, `inUse`, `texture`, `textureDictionary`, `count`, `enabled` 0/1 for the dimmed
  look) and the four ingredient lines `tip0..3` (`Text` raw, `Enabled`) inserted into the
  `recipes_lines` list under `CRAFTING_RECIPE_LINE`.
- **Recipe rows**: containers in the `recipes` UI item list under `CRAFTING_LIST_ITEM`: `name`
  (label hash), `texture`/`textureDictionary` (strings, as the game writes them), `count` (string)
  and `visible` (its counter), `enabled` (0 dims the row), `lockVisible` (the lock), `overpower`
  (the gold icon tint) and the RPG effect icons (`menu_item_effects_container`, the same fields
  native-lib's `NativeLib.Details.WriteEffects` writes for the shop).
- **Texts**: the game's: `CRAFTING`, the filter tabs (Provisions, Tonics, Ammo, Weapons, Hunting,
  Horse Care, known by hash), `CAMP_REC_MAKE`/`_COOK`/`_BREW`/`_COOK_MLT`/`_QUIT`/`_BATCH`/
  `_ALL`/`_AVL`, `RECIPE`, `INFO`, `INGREDIENTS`, `CRFT_ING_LIST` ("~1~ x ~2~"),
  `CRFT_ING_HAVE`, `COOK_ING_HAVE`, `BREW_ING_HAVE`/`_HAVE1`, `CRFT_ING_NEED`, `CRFT_ING_MAX`,
  `CRFT_ING_LOCK`, `CRFT_NO_REC_TIP`, and requirement tips such as `CRFT_ING_FIRE`.
- **Sounds**: `SSCRFT_Sounds`: `Craft_Items_Enter`, `Exit`, `Nav_Left`, `Nav_Right`,
  `toggle_craftable_all`, `toggle_ingredients_effects`.

## Recipes and ingredients

A recipe:

| Key | What it is |
| --- | --- |
| `id` | Unique in the open; required. |
| `item` | The inventory id of what it makes, passed back in the craft. `id` by default. |
| `itemDatabase` | The game's item it makes: gives the label, image, description, effects and the core preview. |
| `label`, `image`, `description` | Override the item database's. `image` is `{ dict, texture }`. |
| `category` | The filter tab it shows under; `"provisions"` by default. |
| `ingredients` | Up to 4 `{ item, count, label?, image?, itemDatabase?, have?, enough? }`: `have` is the icon's count (0), `enough = false` dims the icon and line. |
| `variants` | Lists of ingredients the player cycles with Recipe (left/right), as the game's cost variants. Replaces `ingredients`. |
| `craftable` | `false` dims the row and the Craft prompt (`true` by default); Show Craftable hides it. Row `enabled`. |
| `crafts` | How many crafts the player can make: the tip's number, `0` the game's need tip, and Change Quantity's limit. No tip without it. |
| `full`, `carrying`, `max` | `full = true` picks the game's "Carrying 10 of 10 ..." tip, with `carrying` and `max`. |
| `amount` | How many one craft makes (1), on the row's counter. |
| `amountVisible` | The row's counter `visible`; by default it shows above 1. |
| `batch` | The most crafts at once with Change Quantity (1). The game cooks up to 3. |
| `verb` | `"craft"` (default), `"cook"` or `"brew"`: the prompt and the tip use the game's texts for it. |
| `locked` | Not known yet: the lock shows and the tip is the game's "Recipe not known". |
| `disabled` | A text the tip shows, such as `GetGameText("CRFT_ING_FIRE")`. |
| `tip` | A text that replaces the tip. |
| `effects` | The row's effect icons; the item database's by default. |
| `preview` | `"player"`, `"horse"` or `false`: the Effects page's core preview. Player for an item database item with effects. |
| `overpower` | The gold icon tint. |
| `order` | Lower first; the list order otherwise. |

The menu only picks the game's tip text from the keys set (the recipe's own `tip`, then
`locked`, `disabled`, `full`, `crafts`); nothing is worked out from an inventory. Each recipe of
the open menu is a handle, `NativeCrafting.GetRecipe(id)`, with every U12 form (`Set(key,
value)`, `Set<Key>`, `Set(table)`, `Update`, `Get`, `Get<Key>`; `NativeCrafting.unset` clears a
key; the id can't change), and the menu shows a change at once. `NativeCrafting.GetMenu()` has
the header's `title`. The player showing another variant raises `variant`, so the resource sets
what its ingredients allow.

## Crafting

Craft (or accept on the row) with a craftable recipe:

1. The `FOCUS_CAMERA` transition hides the menu, as the game does while the craft plays.
2. The owner's `onCraft` runs (in its own thread, so it may wait for the server or play an
   animation) with `{ recipe, variant, count, amount, item, ingredients }`: the recipe's
   handle, `count` crafts, `amount` items made, the ingredients totals.
3. It answers `true` (or nothing), or `false` and a reason. With no answer in
   `Config.craftTimeoutMs` it counts as failed.
4. On success the `crafted` event tells listeners. The menu changes nothing: the handler sets
   what the craft changed through the recipes' handles.
5. `RESTORE_MENU` brings the menu back with the keys set meanwhile; a refusal shows its reason
   in the tip in the game's error color.

An open with no `onCraft` shows the menu but refuses every craft (with a debug warning).

## Prompts

As the game's `simple_crafting`, script prompts on the game's menu controls:

| Prompt | Control | When |
| --- | --- | --- |
| Craft / Cook / Brew / Cook x3 | `INPUT_GAME_MENU_ACCEPT` | Always; disabled when the focused recipe can't be crafted. |
| Leave | `INPUT_GAME_MENU_CANCEL` | Always. |
| Recipe | `INPUT_GAME_MENU_LEFT`/`RIGHT` | The focused recipe has more than one variant. |
| Effects / Ingredients | `INPUT_GAME_MENU_OPTION` | The focused recipe has a description or a preview. |
| Show Craftable / Show All | `INPUT_GAME_MENU_EXTRA_OPTION` | Always, unless the menu's `filterPrompt` is `false`. |
| Change Quantity | `INPUT_GAME_MENU_LS` | The recipe's `batch` is above 1 and its `crafts`, when set, is above 1. |

## Client API

`NativeCrafting` from `@native-crafting/client/api.lua`:

- `Open(options)`: `title`, `recipes`, `categories` (ids of the game's six tabs or
  `{ id, label, visible }` tables), `category` (the tab to start on), `craftableOnly`,
  `emptyTip`, `filterPrompt`, `effectsPrompt`, `quantityPrompt`, `variantsPrompt` (`false`
  hides one), `interrupts`, `onCraft`. Returns ok and a reason (`open`, `disabled`, `empty`, `canceled`, `busy` or an
  interrupt's reason). Call it from a thread.
- `Close()`, `IsOpen()`.
- `GetRecipe(id)`, `GetRecipes()`, `GetMenu()`: the handles; `SetRecipes(recipes)` replaces the
  open menu's recipes (this resource's own). `unset` clears a key in a patch.
- `AddEventHandler(name, handler, options)`: `open` (also `before`, cancelable), `close`,
  `category`, `focus`, `variant`, `crafted`; `allResources` to hear other resources' menus
  (their recipes come as ids, this resource's as handles).
- `GetGameText(key)`, `SetDebug(on)`.

## Server API

`NativeCrafting.OpenFor(player, options)` and `CloseFor(player)` from
`@native-crafting/server/api.lua`. `onCraft` can't travel from the server, so a menu the server
opens refuses every craft (a menu to look at, such as a recipe book). A server that decides
crafts sends the recipes to its own client script, which opens the menu and asks the server in
`onCraft`.

## Config

`config.lua` sets the library settings the menu changes (the `"menu"` interrupts preset with
melee, riding, cover and the cinematic camera on) and holds the menu's own:
`craftTimeoutMs`, `blockControls`, `sounds`. The title, the tabs (the game's six are in code)
and the optional prompts are open options and menu keys.

## Resource layout

```
native-crafting/
  fxmanifest.lua
  config.lua
  client/
    api.lua         -- NativeCrafting for other resources
    recipes.lua     -- recipes and their keys: what each row, line and tip shows
    render.lua      -- CraftingDatastore and its lists
    prompts.lua     -- the menu's script prompts
    crafting.lua    -- opening, closing, the UI events, crafting
    bridge.lua      -- exports, the server's open and close, stopping
  server/
    api.lua         -- OpenFor, CloseFor (loaded by other resources)
[examples]/example-crafting/   -- a campfire with every kind of recipe, /crafting_example
```

## Testing

`tests/native-crafting/menu_test.lua` and `tests/example-crafting/crafting_command_test.lua`
(CI step "Unit tests") run `native-crafting` and `example-crafting` on the mock with the real
library and check the datastore, rows, ingredients, tips, prompts, variants, batches and the
craft round trip. In game: tested, see [in-game-results.md](../notes/in-game-results.md).

## In-game answers

From the in-game set of 2026-10-28 (CR1-CR47):

- The menu opens, closes, follows the focus, crafts on a click, counts ingredients and variants
  and closes on damage, a stop or a mount, as the game's does. Online there is no slow motion.
- The tabs had no titles, only Cook showed among the prompts, and every tip showed only its number
  or nothing: the menu's texts (`CAMP_REC_*`, `CRFT_ING_*`, `COOK_ING_HAVE`, `BREW_ING_*`) live in
  the `CAMP` text block, which the game's crafting script loads before it opens the menu. The core
  now loads it on open. The Effects page, Show Craftable and Change Quantity wait for round 2.
- Senexis: the kneel, its length and the camera while a craft plays are the example's, not the
  core's (open question 1 stays the consumer's).
- The item database's names are the game's: "Plain Prime Beef" and "Plain Game" for the cooked
  meats.

From round 2 (CR48-CR64, 2026-10-28):

- With the `CAMP` block loaded, the tab titles, every prompt and every tip show the game's words.
  The prompts read top to bottom Change Quantity, Show Craftable, Effects, Cook, Leave. The
  "Recipe not known" tip is white; the others are red where the game's are.
- Change Quantity, the Effects page (player and horse cores), Show Craftable, the sounds and the
  controller's buttons and bumpers all work as the game's.
- Cook x3 took 3 of the example's 4 beef, so 1 was left and the row stayed bright; the fourth cook
  dimmed it. That is the example counting right, not a fault.
- Switching tabs hid the Effects prompt for one frame before the new tab focused its first recipe,
  which made Show Craftable jump. The menu now keeps the prompts as they are until that focus
  arrives.

## Open questions

1. A built-in `animation` option? Senexis's answers point to no: the animation belongs to
   `onCraft` in the consumer.
2. The game hides the row counter (`visible` false). The resource shows it for recipes that make
   more than one (`amount`). Keep, or always hide as the game does?
3. The core shows the tabs an open gives (all six of the game's by default, as the game does);
   example-crafting gives only the tabs its recipes use.
4. The game's stew pot mode (`headerText` "STEW POT", one tab, Add To Log, Make Stew) isn't a
   separate mode; a stew pot is an open with one category, a title and `verb`. Fine?
5. No Back prompt to cancel a craft while it plays (the game has one for its anim scene).
6. `/crafting_example` (Campfire, Provisions): no recipe row shows the focus highlight while the
   Recipe block follows the focused recipe, and the prompts show a frame before the menu. The
   highlight (`crafting_highlight`) is a flow resource, not a row field; `CRAFTING_LIST_ITEM` has
   no divider or highlight binding to write. Needs in-game check: does the list hold the UI
   focus, and is the prompt group shown before the screen attaches?
7. Queued in-game check: the panel's Recipe header and its underline (`crafting_recipe_filter`'s
   `GRD_RecipeHeader`) show while `CraftingDatastore.ingredients.Size` is above 0; the resource
   now keeps `ingredients` as a list of the icons in use, so on a tab with no rows (craftable
   only, after crafting the last Herbivore Bait) the header and underline hide. Expected: no
   lines with nothing between them above the footer. The whole block also hides on
   `SV_Recipes.navigable.ItemCount` 0 (engine). The header's text is fixed
   (`SHOP_INGREDIENTS_TITLE`, "Recipe") with no field, so the Effects view keeps it, as the
   screen is written. `PAN_Icons` and `PAN_Descriptions` (the effects too) also follow
   `ingredients.Size`, so a recipe without ingredients shows no Effects page.
