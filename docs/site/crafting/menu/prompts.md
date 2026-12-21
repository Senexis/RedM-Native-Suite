# Prompts & Tabs

## Prompts

The menu's prompts are the game's, on the game's menu controls:

| Prompt | Control | When |
| --- | --- | --- |
| Craft, Cook, Brew or Cook x3 | Accept | Always; disabled when the focused recipe can't be made. |
| Leave | Cancel | Always. |
| Recipe | Left and right | The focused recipe has more than one variant. |
| Effects or Ingredients | Option | The focused recipe has a description or a core preview. |
| Show Craftable or Show All | Extra option | Always, unless the menu's `filterPrompt` is `false`. |
| Change Quantity | Left stick | The recipe's `batch` is above 1 and the player can make more than one. |

The menu keys `filterPrompt`, `effectsPrompt`, `quantityPrompt` and `variantsPrompt` turn the
optional ones off: `false` hides one, and `nil` shows it where it applies. Set them as open options
or on the menu's handle (`NativeCrafting.GetMenu():SetFilterPrompt(false)`).

![The Campfire menu on Provisions with Plain Prime Beef focused, and the prompts Change Quantity, Show Craftable, Effects, Cook and Leave at the bottom right](/screenshots/crafting/prompts.webp)

## The tip

The line under the ingredients says, for the focused recipe, in this order:

- the reason of a craft that was just refused;
- its `tip`;
- "Recipe not known" when it is `locked`;
- its `disabled` text;
- "Carrying 5 of 5 Coffee" when it is `full`;
- "You do not have enough ingredients" when `crafts` is `0`;
- or how many the player can make, as "You can cook 4 of this item", when `crafts` is set.

With none of these the tip is empty. While a tab shows no recipe, the tip is the menu's
`emptyTip`, the game's "You have no recipes available" by default.

## Tabs

The tabs are the game's six by default: Provisions, Tonics, Ammo, Weapons, Hunting and Horse
Care. An open's `categories` picks some by id, or adds tabs of your own as `{ id, label }`
tables; a table with `visible = false` is left out. A recipe whose `category` is not among the
tabs shows under the first:

```lua
categories = {
    "provisions",
    { id = "stew", label = "Stew" },
},
```

With no tab left, the menu has one tab, "Recipes".

The player moves between tabs with the game's tab controls; the `category` event says which
tab they moved to.
