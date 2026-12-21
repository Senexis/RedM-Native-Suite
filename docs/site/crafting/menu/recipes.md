# Recipes

`NativeCrafting.Open` takes the recipes, with every key the menu shows. The menu works nothing
out from an inventory: whether a recipe can be crafted, how many crafts, and each ingredient's
count are keys you set.

```lua
NativeCrafting.Open({
    title = "Campfire",
    categories = { "provisions", "tonics" },
    category = "provisions",
    recipes = { ... },
    onCraft = function(craft) ... end,
})
```

## Open options

| Key | What it is |
| --- | --- |
| `recipes` | The recipes, below. An open with none doesn't open (`"empty"`). |
| `title` | The header; the game's "Crafting" by default. |
| `categories` | The filter tabs, in order: ids of the game's six tabs (`provisions`, `tonics`, `ammo`, `weapons`, `hunting`, `horse_care`), or `{ id, label, visible }` tables for tabs of your own. The game's six by default. |
| `category` | The tab to open on; the first by default. |
| `craftableOnly` | Opens showing only the recipes set `craftable`, as Show Craftable does. |
| `emptyTip` | The tip while no recipe shows; the game's "You have no recipes available" by default. |
| `filterPrompt`, `effectsPrompt`, `quantityPrompt`, `variantsPrompt` | `false` hides that optional [prompt](./prompts); they show where they apply by default. |
| `interrupts` | Changes the [interrupts](/lib/guide/interrupts) for this open: a table of check to `true`, `"open"`, `"close"` or `false`, or `false` to turn them all off. |
| `onCraft` | Answers crafts. See [Crafting](./crafting). |

Texts anywhere (a title, a label, a tab, a reason) are plain strings, or the game's texts with
`NativeCrafting.GetGameText("TEXT_KEY")`. The game's tab titles are known by hash only, such as
`GetGameText(0x6B08D2D2)` for Provisions.

## A recipe

![Three recipe rows with effect icons; the last is locked and dimmed](/screenshots/crafting/recipes.webp)

| Key | What it is |
| --- | --- |
| `id` | Unique in the open; required. |
| `item` | The inventory id of what it makes, passed back in the craft. `id` by default. |
| `itemDatabase` | The game's item it makes, such as `"CONSUMABLE_COFFEE"`: gives the label, icon, description, effect icons and the core preview. |
| `label`, `image`, `description` | Override the item database's. `image` is `{ dict, texture }`. |
| `category` | The tab it shows under; `"provisions"` by default. A tab the open doesn't have puts it under the first. |
| `ingredients` | Up to four ingredients, below. |
| `variants` | Lists of ingredients the player cycles with Recipe (left and right). Replaces `ingredients`. |
| `craftable` | `false` dims the row and the Craft prompt (`true` by default). Show Craftable hides it. |
| `crafts` | How many crafts the player can make: the tip says "You can craft 3 of this item", `0` gives the game's "You do not have enough ingredients", and Change Quantity goes up to it. No tip without it. |
| `full`, `carrying`, `max` | `full = true` gives the game's "Carrying 5 of 5 Coffee" tip, with `carrying` and `max`. |
| `amount` | How many one craft makes (1), on the row's counter. |
| `amountVisible` | Shows or hides the row's counter; by default it shows above 1. |
| `variantVisible` | Shows or hides the variant counter; by default it shows for more than one variant. |
| `variantText` | The variant counter's text; the game's own counter by default. |
| `batch` | The most crafts at once with Change Quantity (1). |
| `verb` | `"craft"` (default), `"cook"` or `"brew"`: the prompt and the tip use the game's texts for it, such as Cook x3 and "You can brew 2 pots of this item". |
| `locked` | Not known yet: the lock shows and the tip is the game's "Recipe not known". Set `craftable = false` too to dim it. |
| `disabled` | A text the tip shows, such as `GetGameText("CRFT_ING_FIRE")` ("Requires a camp fire to craft"). Set `craftable = false` too to dim it. |
| `tip` | A text that replaces the tip. |
| `effects` | The row's effect icons, as the shop's [details](/shop/menus/details#effects) take them; the item database's by default. |
| `preview` | `"player"`, `"horse"` or `false`: which core meters the Effects page fills. Needs `itemDatabase`; `"player"` by default for an item database item with effects. |
| `overpower` | `true` gives the row's icon a gold tint. |
| `order` | Lower first; the list order otherwise. |

## An ingredient

![Three ingredient icons with counts, their lines and the tip under them](/screenshots/crafting/recipe-ingredients.webp)

| Key | What it is |
| --- | --- |
| `item` | The inventory id; required. |
| `count` | How many one craft takes (1). |
| `itemDatabase` | The game's item, for its label and icon. |
| `label`, `image` | Override the item database's. |
| `have` | The count its icon shows: how many the player has (0). |
| `enough` | `false` dims its icon and line (`true` by default). |
| `text` | The ingredient's line. |

The line reads "Prime Beef x 3" with the count for the crafts chosen, unless `text` sets it.

## Changing an open menu

Every recipe of the menu your resource opened is a handle with a setter for each key above, and
the menu shows a change at once:

```lua
local recipe = NativeCrafting.GetRecipe("coffee")
recipe:SetCraftable(false)                         -- Set<Key>(value)
recipe:Set("crafts", 0)                            -- Set(key, value)
recipe:Set({ full = true, carrying = 5, max = 5 }) -- Set(table)
recipe:Update({ tip = NativeCrafting.unset })      -- Update(table); unset clears a key
print(recipe:GetCrafts(), recipe:Get("craftable")) -- Get<Key>(), Get(key)

NativeCrafting.GetRecipes()                        -- every recipe's handle, in order
NativeCrafting.GetMenu():SetTitle("Cookfire")      -- the header
NativeCrafting.GetMenu():SetEmptyTip("Learn a recipe first")
NativeCrafting.SetRecipes(recipes)                 -- new recipes
```

A setter returns `false` when the menu isn't open, another resource opened it, or the key was
refused; the id can't change. Events (`focus`, `variant`, `crafted`) and the craft carry the
recipe's handle. When the player shows another variant, the `variant` event says which, so you
can set what its ingredients allow.
