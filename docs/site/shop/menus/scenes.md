# Scenes & Views

A menu's `scene` is its page layout. It decides which [details](./details) show for the focused
item and whether the menu has a tab bar. The `tooltip` shows on every scene but `horse_infobox`.

| Scene | Tabs | Details |
| --- | --- | --- |
| `menu` | | `description`, `info1` (icon only), `business` |
| `horse_menu` | | horse (stats or info), `price` |
| `weapon_menu` | | `weaponStats` |
| `weapon_tabs` | yes | `weaponStats` |
| `price_list` | yes | `price` |
| `stat_list` | yes | stat rows (saddle or stirrup), `price` |
| `description` | yes | `description`, `info1`, `info2`, `warmth`, `climate`, `price` |
| `description_no_tabs` | | as `description` |
| `description_no_price` | | `description`, `info1`, `info2`, `warmth`, `climate` |
| `description_price` | | `description`, `price` |
| `image_description` | yes | `description`, `info1` (icon only) |
| `effects` | yes | `description`, `price`, and effects or info (`info1`, `info2`, `warmth`, `climate`) |
| `recipes` | yes | recipe (entries or buyers) or info (`description`, `info1`, `info2`, `warmth`, `climate`) |
| `slider` | yes | `slider`, `price` |
| `palette` | | palette strip, stat rows (saddle or stirrup), `price` |
| `grid` | yes | `description`, `info1`, `info2`, `warmth`, `climate`, `price` (tiles only) |
| `horse` | | horse (stats or info), `price` |
| `horse_sell` | | horse (stats or info), `price` |
| `horse_manage` | | horse (stats or info), `price` |
| `vehicle` | | vehicle (stats or description), `price` |
| `vehicle_manage` | | vehicle (stats or description), `price` |
| `weapon` | yes | `description`, `info1`, `info2`, `warmth`, `climate`, `weaponStats`, `price` |
| `saddle` | | `info2`, stat rows (saddle or stirrup), `price` |
| `outfit_infobox` | | no list; `infoBoxTitle`, `climate`, `price` |
| `horse_infobox` | | no list; `infoBoxTitle`, horse (stats or info), `price` |

- The `menu` scene has no price.
- The three horse scenes and the two vehicle scenes show the same details, and their frames differ a little.
- The two info-box scenes have no list: their content is the menu's `details`.

The `base-demos` resource has a demo for every scene, with a toggle for each panel it shows
(`/demos scene_grid`, and so on).

## Gallery

The shots are from those demos, `/demos scene_<name>`. Tabbed scenes show their Panels tab, with
a row per panel, or their Sample Rows tab.

::: details menu
![The menu scene's panel toggles, with a tick icon and the description under the list](/screenshots/shop/scenes/menu.webp)
:::

::: details horse_menu
![The horse_menu scene: horse icons, speed and acceleration bars, handling and the price](/screenshots/shop/scenes/horse_menu.webp)
:::

::: details weapon_menu
![The weapon_menu scene: five weapon stat bars under the list](/screenshots/shop/scenes/weapon_menu.webp)
:::

::: details weapon_tabs
![The weapon_tabs scene's Sample Rows tab: two weapon rows over the five stat bars](/screenshots/shop/scenes/weapon_tabs.webp)
:::

::: details price_list
![The price_list scene's Sample Rows tab: two hat rows with prices, and the price panel](/screenshots/shop/scenes/price_list.webp)
:::

::: details stat_list
![The stat_list scene's Sample Rows tab: two saddle rows, three saddle stat rows and the price](/screenshots/shop/scenes/stat_list.webp)
:::

::: details description
![The description scene's Panels tab: the description, two info lines, the warmth snowflake text and the price](/screenshots/shop/scenes/description.webp)
:::

::: details description_no_tabs
![The description_no_tabs scene: the same panels as description, with no tab bar](/screenshots/shop/scenes/description_no_tabs.webp)
:::

::: details description_no_price
![The description_no_price scene: description, info lines and warmth text, with no price](/screenshots/shop/scenes/description_no_price.webp)
:::

::: details description_price
![The description_price scene: the description over the price](/screenshots/shop/scenes/description_price.webp)
:::

::: details image_description
![The image_description scene's Sample Rows tab: a tick icon over the description](/screenshots/shop/scenes/image_description.webp)
:::

::: details effects
![The effects scene's Sample Rows tab: three priced rows, three effect icons with level badges, the description and the price](/screenshots/shop/scenes/effects.webp)
:::

::: details recipes
![The recipes scene's Sample Rows tab: the Recipe heading over three ingredient pictures with counts and their names](/screenshots/shop/scenes/recipes.webp)
:::

::: details slider
![The slider scene's Sample Rows tab: a Length slider at 3 of 10 over the price](/screenshots/shop/scenes/slider.webp)
:::

::: details palette
![The palette scene: a strip of six numbered swatches with the first chosen, over the price](/screenshots/shop/scenes/palette.webp)
:::

::: details grid
![The grid scene's Sample Rows tab: three color tiles, with the description, info lines and price under them](/screenshots/shop/scenes/grid.webp)
:::

::: details horse
![The horse scene: horse icons, speed and acceleration bars, handling and the price](/screenshots/shop/scenes/horse.webp)
:::

::: details horse_sell
![The horse_sell scene: horse icons, speed and acceleration bars, handling and the price](/screenshots/shop/scenes/horse_sell.webp)
:::

::: details horse_manage
![The horse_manage scene: horse icons, speed and acceleration bars, handling and the price](/screenshots/shop/scenes/horse_manage.webp)
:::

::: details vehicle
![The vehicle scene: max speed, acceleration and steering labels over the price](/screenshots/shop/scenes/vehicle.webp)
:::

::: details vehicle_manage
![The vehicle_manage scene: max speed, acceleration and steering labels over the price](/screenshots/shop/scenes/vehicle_manage.webp)
:::

::: details weapon
![The weapon scene's Sample Rows tab: two priced weapon rows, the five stat bars and the price](/screenshots/shop/scenes/weapon.webp)
:::

::: details saddle
![The saddle scene: weight, comfort and durability stat rows over the price](/screenshots/shop/scenes/saddle.webp)
:::

::: details outfit_infobox
![The outfit_infobox scene: a Winter Coat info box with a snowflake, its climate text and the price](/screenshots/shop/scenes/outfit_infobox.webp)
:::

## Views

Some panels share one spot on screen and show one of two things. Each such pair is a **view
group**; the item says which view it shows, and switching is one method call.

![The horse info view: type, breed, coat and gender labels under the horse icons](/screenshots/shop/horse-info.webp)

*The `horse` group's `"info"` view.*

| Group | Views | Scenes |
| --- | --- | --- |
| `horse` | `"stats"` (`horseStats` bars) / `"info"` (`horseInfo` labels) | the horse scenes and `horse_infobox` |
| `vehicle` | `"stats"` (`vehicleStats`) / `"description"` (`vehicleDescription`) | `vehicle`, `vehicle_manage` |
| `effects` | `"effects"` / `"info"` (`info1`, `info2`, `warmth`, `climate`) | `effects` |
| `stats` | `"saddle"` (`saddleStats`) / `"stirrup"` (`stirrupStats` and `horseStats` bars) | `stat_list`, `palette`, `saddle` |
| `recipe` | `"recipe"` / `"info"` (`description`, `info1`, `info2`, `warmth`, `climate`) | `recipes` |
| `recipeList` | `"entries"` / `"buyers"` | `recipes` |

### Switching views

**Info and Option switch views by themselves**. On a focused item that has
data for both views of a group, Info toggles `horse`, `vehicle`, `effects` and `recipe`, and
Option toggles `recipeList` while the recipe shows. The prompt shows by itself, labeled with the
game's name for the view a press switches to ("Info", "Stats", "Recipe", "Buyers").

- A label of your own in `prompts`, or hiding the prompt, wins.
- An `onInfo` or `onOption` handler on the item or menu turns this off for that prompt, and
  `autoToggle = false` on the menu turns it off for the whole menu.
- `stats` has no game prompt, so it only switches from your own handler.

From code:

- Set it in the definition with `views = { vehicle = "description" }` on an item, or on the menu
  for every item. Without it, the first view that has data shows.
- Switch it with `item:SetView("vehicle", "description")` or `item:ToggleView("vehicle")`, and
  read it with `item:GetView("vehicle")`. The menu has the same methods, for items that do not
  choose their own.
- `NativeShop.CreateViewToggle(group)` returns a ready-made handler that toggles the focused item:

```lua
prompts = { toggle = "Description" },
onToggle = NativeShop.CreateViewToggle("vehicle"),
onChange = function(event) -- also runs for views, with event.group and event.view
    if event.group == "vehicle" then
        event.item:SetPrompts({ toggle = event.view == "stats" and "Description" or "Stats" })
    end
end,
```
