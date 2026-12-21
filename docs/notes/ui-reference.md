# Shop UI reference

Every field the game's UI files read for the shop menu, scene by scene, panel by panel and row by
row, with what each did in-game. How the app, events and list work is in [game-ui.md](game-ui.md);
which API key writes which field is in [`docs/reference/fields.md`](../reference/fields.md).

The field lists come from Senexis's UI library (`Flows/shops/generic_shop_ui_flow_ymt.xml` and the
screens and widgets it pulls in), followed through template instancing and binding contexts. The
copies of those files and the generator that resolves them per scene are in the project's shared
files (`reference/ui-files/`, `resolve.py` and `gen_ui_files_note.py`); the files are game data and
are never committed.

**Bindings.** `Text` takes a label key; `RawText` any string; `Visible`, `Enabled`, `Alpha` and
`Style` (gray or not) booleans; `Texture` and `TextureDictionary` texture names; `Value`,
`Minimum`, `Maximum` numbers. A field no UI file reads is script-side: its name and type are ours,
or it is not needed. All paths are under `GenericShop` unless they say otherwise.

## Every scene

| Field | Binding | Notes |
| --- | --- | --- |
| `Title` | Text | The header |
| `PageFilterCurrentPageLabel` | Text | The subtitle, or the tab's name |
| `ItemListEntryIndex` | | Focus before the list exists ([The list](game-ui.md#the-list)) |
| `Scene.ItemTooltip` / `ItemTooltipVisible` | RawText / Visible | The line under the list; hidden unless `ItemTooltipVisible` is set |
| `Scene.SplitterVisible` | Visible | The divider, drawn above and below the price |
| `Scene.FooterVisible` | Visible | The footer area. Without it `ITEM_LIST`, `SADDLE_MANAGEMENT`, `HORSE_MANAGEMENT` and `VEHICLE_MANAGEMENT` show no price, stat rows, horse bars or vehicle panel. Inverted on `ITEM_LIST_RPG_STATS` and the recipe view (see [RPG effects](#rpg-effects)). |
| `Prompts.*` | | See [Prompts](game-ui.md#prompts) |

Read by no UI file: `ShavingSplitterVisible`, `GenericShop.ItemList`, every row's `ItemIndex`,
`MenuIndex`, `uiItemID`, `uiItemType` and `uiItemGsui`, `uiItemStepperMax`, `uiItemStepperValue`,
`OutfitWeather.Opacity`, and the palette swatches' `itemEnabled` and `itemName`.

## Scenes

The scene key is what `RequestUiappTransitionByHash` takes. The flow file accepts 28 keys for 25
screens: `ITEM_LIST_COLOUR_PALETTE_COMBO` opens the `ITEM_LIST_COLOUR_PALETTE` screen,
`REGION_LIST` and `RECEIVE_MAIL_MANAGEMENT` open `ITEM_LIST_DESCRIPTION`'s, and
`COUPON_MANAGEMENT` has its own screen, `ITEM_LIST_DESCRIPTION` without the tab bar. The two
info-box keys open their screen in an info-box host instead of the side menu. Every key opens in
game; with no data written, a scene shows only the title, subtitle, rows and Back.

| Scene | Screen | Tabs | Panels it reads |
| --- | --- | --- | --- |
| `MENU_LIST` | `menu_list` | | description, info 1 (icon only), business with its own price (`Scene.Business.Price`, never shows) |
| `MENU_LIST_HORSE_STATS` | `menu_list_horse_stats` | | horse stats, price |
| `MENU_LIST_WEAPON_STATS` | `menu_list_weapon_stats` | | weapon stats (no off switch: at 0 the bars show empty) |
| `MENU_STYLE_SELECTOR` | `menu_style_selector` | yes | price |
| `ITEM_LIST` | `item_list` | yes | saddle stats, stirrup stats, price. No description. |
| `ITEM_LIST_DESCRIPTION` | `item_list_description` | yes | description, info 1, info 2, weather, outfit weather, price |
| `ITEM_LIST_TEXTURE_DESCRIPTION` | `item_list_texture_description` | yes | description, info 1 (icon only) |
| `ITEM_LIST_RPG_STATS` | `item_list_rpg_stats` | yes | RPG effects, description, info 1, info 2, weather, outfit weather, price |
| `ITEM_LIST_RECIPES` | `item_list_recipes` | yes | recipe footer, description, info 1, info 2, weather, outfit weather |
| `ITEM_LIST_SLIDER` | `item_list_slider` | yes | slider, price |
| `ITEM_LIST_COLOUR_PALETTE` | `item_list_colour_palette` | | palette strip, saddle stats, stirrup stats, price |
| `ITEM_LIST_HORSE_STATS` | `item_list_horse_stats` | | horse stats, price |
| `ITEM_LIST_VEHICLE_STATS` | `item_list_vehicle_stats` | | vehicle stats, price |
| `ITEM_LIST_WEAPON_STATS` | `item_list_weapon_stats` | yes | description, info 1, info 2, weather, outfit weather, weapon stats, price |
| `ITEM_SELL_LIST_HORSE_STATS` | `item_sell_list_horse_stats` | | horse stats, price |
| `ITEM_GRID` | `item_grid` | yes | description, info 1, info 2, weather, outfit weather, price (`Scene.ItemPriceFooterVisible` is only its divider) |
| `HORSE_MANAGEMENT` | `horse_management` | | horse stats, price |
| `SADDLE_MANAGEMENT` | `saddle_management` | | info 2, saddle stats, stirrup stats, price |
| `VEHICLE_MANAGEMENT` | `vehicle_management` | | vehicle stats, price |
| `WEAPON_MANAGEMENT` | `weapon_management` | yes | weapon stats (no `WeaponStatsVisible`) |
| `BOUNTY_MANAGEMENT` | `bounty_management` | | description (no `Enabled`), price |
| `CLOTHING_MODIFY` | `clothes_outfit_modify` | | description, info 1, info 2, weather, outfit weather |
| `COUPON_MANAGEMENT` | `item_list_coupons` | | description, info 1, info 2, weather, outfit weather, price |
| `CLOTHING_STAT_INFO_BOX` | `item_rpg_stat_info_box` | | info box name, outfit weather (`Visible`, `Effectiveness`), price |
| `HORSE_STAT_INFO_BOX` | `horse_stat_info_box` | | info box name, horse stats, price; no tooltip line |

"Tabs" means the screen binds `CategoryCount` ([Tabs](game-ui.md#tabs)); `DefaultCategoryIndex`
is read by `ITEM_LIST`, `ITEM_LIST_DESCRIPTION`, `ITEM_LIST_RPG_STATS` and `ITEM_LIST_RECIPES`
only. On `ITEM_LIST`, `ITEM_LIST_COLOUR_PALETTE` and `SADDLE_MANAGEMENT` the horse bars belong to
the stirrup stats (no `AltHorseStats` or text view there).

Game file bug: `CLOTHING_STAT_INFO_BOX` binds `ToggleHeldEnabled` through
`toggleHoldScriptEvent.GenericShop.Prompts.ToggleHeldEnabled`, so that flag does nothing there.

## Panels

### Price

`Scene.price_details` (`Scene.Business.Price` on `MENU_LIST`, which never shows because its
template is not registered in the shop flow).

| Field | Binding | In-game |
| --- | --- | --- |
| `visible` | Visible | Shows the price |
| `purchasePrice` | RawText, Visible | An int in cents: 1250 shows $12.50, 0 (or a string) shows "Free". Gold in whole bars (12 shows gold 12). |
| `isGoldPrice` | Visible | Gold instead of cash |
| `purchaseModifiedPrice`, `modifiedPriceVisible` | RawText / Enabled, Visible | The old price, struck through (1500 shows $15.00) |
| `modifiedPriceGold` | Enabled, Visible | The old price in gold, struck through. Use it alone for gold, with or without a cash price: with `modifiedPriceVisible` too a stray struck "$0.15" shows. |
| `tokenPrice` | RawText, Visible | Adds a token price |
| `canBuy` | Alpha | An int; 0 dims the cash amount, not the tokens |
| `isAffordable` | Enabled | False dims cash and tokens; stacks with `canBuy` |
| `purchaseLabel` | RawText | Text left of the price |
| `rightPriceTextVisible`, `rightPriceText` / `rightPriceRawText` | Visible, Text / RawText | Replaces the price with a text ("Owned") |
| `locked` | Visible | A lock |
| `itemPriceRankLocked`, `itemPriceRank` | Visible, RawText | The rank badge with its number (an int); the number alone shows nothing |
| `rank`, `rankLocked` | RawText, Visible | Nothing (`rankLocked` alone leaves a gap right of the price) |
| `rankTexture` | Texture | Replaces the badge's lock stamp: leave it out |

### Description

`Scene.ItemDescription`: `Visible`, `Text` (Text), `Enabled` (Style: gray when false).

### Info 1 and info 2

`Scene.ItemInfo1`, `Scene.ItemInfo2`: `Visible`, `Text` (Text) or `RawText`, `Style`
(`MENU_TEXT_BODY_CENTER` or `_LEFT`), `IconVisible`, `TextureDictionary`, `Texture`, and on
`MENU_LIST` info 1's `Color`. On `MENU_LIST` info 1 shows in the business footer.
`SADDLE_MANAGEMENT` sets the context `Scene.ItemInfo2` and then a relative `ItemInfo2`; both
`Scene.ItemInfo2` and `Scene.ItemInfo2.ItemInfo2` show there.

### Weather and outfit weather

- `Scene.ItemWeather`: `Visible`, `Enabled` (Style), `Opacity` (Alpha: 0 is 40%, 1 is 100%),
  `Warmth` 0-4 (a converter to `CLOTHING_WARMTH_n` text and icon; levels 1 and 2 have text but
  no icon).
- `Scene.OutfitWeather`: `Visible`, `Enabled` (Style), `Effectiveness` (0 hot, 1 average, 2 cold,
  3 all temperatures).

### Business

`Scene.Business` on `MENU_LIST`: `FooterVisible` shows it; `Description` (Text);
`Materials`, `Production` and `Goods` `Texture` / `TextureDictionary`, with the icon of the focused
row's position highlighted (first row, first icon). An icon left unwritten keeps the last one
written; the game's own are `toast_mp_roles` `BUTCHER_TABLE_*` (layout LC18).
`ShowDeliveryStats` true hides the icons; the delivery stats it would show (`TotalGoods`, `WagonSize`, `WagonCapacity`, `DeliveryAmount`) never
show, with or without the trader or catalog flows loaded: cut content. Not yet checked with the
stat texts written, which native-shop's `business` stat keys now do (UI fields plan, WP 5).

### Horse stats

`Scene.StatsVisible` (shared with the vehicle stats) and `Scene.AltHorseStats`: false shows the
bars, true the text view. They switch cleanly while shown.

- **Bars:** `HorseSpeed*` and `HorseAcc*`, each with `Value`, `Capacity` and `Equipment` and their
  `Min`/`Max` (0..10 pips). `Value` is white pips, `Equipment` yellow pips after the value up to
  it, `Capacity` gray pips up to it; an equipment below the value adds nothing. Plus
  `HorseHandling` (Text).
- **Text view:** `HorseType`, `HorseBreed`, `HorseCoat`, `HorseGender` (Text).
- The cores and bonding icon are the player's last ridden horse
  ([Horse icons](game-ui.md#horse-icons)).

### Vehicle stats

`Scene.StatsVisible`, `Scene.AltVehicleStats`: false shows `VehicleMaxSpeed`,
`VehicleAcceleration` and `VehicleSteering` (Text), true shows `VehicleDescription` (Text) instead.

### Weapon stats

`Scene.WeaponStatsVisible` and `Weapon{Power,Range,Accuracy,FireRate,Reload}{Value,New,Diff}`,
0..100 (a 0..10 scale gives tiny bars):

- `Value`: a gray bar; 0 grays the stat's label.
- `New`: a white bar drawn over it (40 with New 60 is white to 60; 40 with New 20 is white to 20,
  then gray to 40).
- `Diff`: a red bar from `Value` up to `Diff`; nothing when not above `Value`; drawn past a higher
  `New` too.
- `WeaponCopyId` (a Texture) never shows.
- The game's dirt wears every stat, fire rate too: `pmhelp_combat_condition` says dirty weapons
  get lower damage, slower cocking and longer reloads.

### Saddle and stirrup stats

`Scene.SaddleStatsVisible` / `Scene.StirrupStatsVisible` (one at a time; they switch cleanly), each
with a list (`Scene.SaddleStats`, `Scene.StirrupStats`) of rows inserted with the alias
`stat_attribute_item`. The stirrup view also shows the speed and acceleration bars
(`HorseSpeed*`, `HorseAcc*`).

| Row field | In-game |
| --- | --- |
| `label`, `value` | RawText; long values wrap |
| `isIconVisible`, `iconTXD`, `iconTexture` | The icon left |
| `isEndIconVisible`, `endIconTXD`, `endIconTexture`, `endIconColor` | The icon right |
| `isActive`, `isRowActive` | Both false: white. `isActive`: the value red. `isRowActive`: the whole row red. |
| `barVisible`, `statValue` | A 10-pip bar; `statValue` 0..100 (30 is 3 pips). The bar and the value text share a spot. |
| `statEquipmentValue` | Yellow pips after the value, up to it |
| `statCapacityValue` | A float 0..1: faded pips up to it (0.8 is 8 pips; an int 80 fills all) |
| `rank`, `rankVisible` | Never show |

### Slider

`Scene.SliderVisible`, `SliderEnabled`, `SliderCurrent`, `SliderMax` (pips), `SliderInputMax`
(highest reachable), `SliderInputRange`, `SliderLeftArrowEnabled`, `SliderRightArrowEnabled`
([Adjustables](game-ui.md#adjustables)). The palette screen reads only the two arrows.

### Recipe footer

`Scene.RecipeFooterVisible`, `Scene.RecipeInfoVisible`, `Scene.RecipeTitle`, and two lists:

- `ItemRecipeTextList`: rows with `itemName` (RawText) and `enabled` (Alpha); any alias.
- `ItemRecipeImageList`: rows with the alias `recipeImageItem` (`textureDictionary`, `texture`,
  `count` as RawText, `visible` for the count, `enabled` fades it, `inUse` false leaves the image
  out and the others close up) or `buyerImageItem` (a texture only).

`RecipeTitle` only picks the title text (0 `SHOP_INGREDIENTS_TITLE`, 1 `SHOP_INFO`, 2
`SHOP_BUYER_TITLE`). The game shows the recipe with `Scene.FooterVisible` false (the tooltip
still shows), and Info switches to the description under the title "Info". The moonshine shop
fills ingredients and buyers on one item and switches them with Option. Three images and rows
show at a time, with room for four.

### RPG effects

`GenericShop.Effects` on `ITEM_LIST_RPG_STATS`: `health`, `stamina`, `deadeye`, `healthCore`,
`staminaCore`, `deadeyeCore`, `healthHorse`, `staminaHorse`, `healthCoreHorse`,
`staminaCoreHorse`, each with a `<name>DurationCategory` hash (0, or
`EFFECT_DURATION_CATEGORY_1` to `_4`). They show with `Scene.FooterVisible` **false**; the screen
then shows the effects, description, price and tooltip only. True switches back to the info view,
cleanly while shown.

### Palette strip

`uiPaletteVisible`, `currentPaletteIndex` (0-based), `paletteItemCount`, `ItemPaletteItemName`
(Text) and `ItemPaletteList` with `GSUI_PALETTE_SWATCH_ITEM` rows: `visible`,
`textureDictionary`, `texture`, `uiItemNew`, `owned`, `equipped` (Style), `locked`. The arrows are
`Scene.SliderLeftArrowEnabled` / `RightArrowEnabled`. The container that holds the swatch entries
is script-side. How to drive it: [Adjustables](game-ui.md#adjustables).

### Info box name

`InfoBoxName` (Text, live) and `InfoBoxVisible` on the two info-box scenes.

## Rows

Rows are containers under `ItemListEntries` added to the list with an alias that picks the widget.
These aliases are fixed by the UI files; `GSUI_SADDLE_LIST_ITEM` uses the stable row's widget, and
the grid uses one default widget (any alias). Every template renders and scrolls.

Most rows share these fields:

| Field | In-game |
| --- | --- |
| `uiItemLabel` (Text) / `uiItemRawText` | The label ([Text](game-ui.md#text)) |
| `itemEnabled` | Grays the row |
| `uiItemNew` | The new star |
| `uiItemSale` | The sale icon. `uiItemSaleDictionary` only picks the sale texture's dictionary (`generic_textures` leaves a gap): leave it out. |

| Template | Height | Its own fields, as seen in-game |
| --- | --- | --- |
| `GSUI_TEXT_LIST_ITEM` | short | `rightlabel` / `rightRawText` with `rightLabelVisible`: right text. `equipped`: a tick right. `onHorse`: a saddle right. `addIconVisible`, `addIconTexture(Dict)`: an icon right, over the right text. The star and sale icon share a spot; so do the right text, saddle, tick and icon. |
| `GSUI_STEPPER_LIST_ITEM` | short | The stepper (`uiItemStepperVisible`, `uiItemStepperEnabled`, `uiItemStepperText` as Text; long texts shrink) or the stepper icon (`uiItemTextureStepper*`) in the same spot. `iconVisible`, `iconTexture(Dict)`: an icon. `rankLocked`: a lock badge, with `rank` its number; `rank` alone shows nothing; `rankTexture` breaks the badge. |
| `GSUI_PALETTE_LIST_ITEM` | short | The name is a label key only (no raw field). `iconVisible`, `iconTexture(Dict)`: the color box, which needs its texture. `equipped`: a tick. |
| `GSUI_INVENTORY_LIST_ITEM` | short | `forSale` shows `price`, an int in cents (500 is $5.00, 0 is "$0.00", none draws a broken "$"); `useGoldPrice`: gold. `owned`: a gray tick (no price unless `forSale`), white with `equipped`; `equipped` alone shows nothing. No token or text field: tokens, "Free" and a text price can't show on it. `locked`: a lock. `rankLocked` / `rank`: the rank badge (`rankTexture` breaks it). `frontSlotTexture*`: an icon left. `equippedTexture` / `equippedTXD`: unseen. |
| `GSUI_STABLE_LIST_ITEM`, `GSUI_SADDLE_LIST_ITEM` | short | `frontSlotTexture*` (`Visible`, `Dict`, `Colour`): an icon left. `frontAddSlotTexture*`: an icon over it, left. `backTexture*`: an icon right. |
| `GSUI_HAIR_LIST_ITEM` | tall | `texture` / `textureDictionary`: a large icon, star at its top right. `tickVisible`: an owned tick. `itemDescription` / `itemDescriptionRaw`: a description right of the icon. `not_script_data_int_3` (an int): the quantity (unset shows 1, a string hides it); `maxCount` turns it red; it draws over the tick. |
| `GSUI_COUPON_LIST_ITEM` | tall | As hair (no tick), plus `textColor` for the label and `timeIconVisible`: a clock bottom right, under the quantity. |
| `GSUI_BUSINESS_LIST_ITEM` | tall | As coupon without the quantity, plus `Progress` (0..1): a bar behind the row, a faint lighter fill (0.6 fills about 60%). |
| `GSUI_SWATCH_LIST_ITEM` (`ITEM_GRID` tile) | grid | `texture` / `textureDictionary`: the tile; the game's grid (`shop_general`) writes the item's generated swatch (`GENERATE_SWATCH_TEXTURE`) there, not a picture of the item. `leftImage*`: a small image left. `rightImage*`: a big image bottom middle. `locked`, `rankLocked`: a lock bottom right. `onHorse`: a saddle bottom right. `equipped`: a tick bottom right. `uiItemNew`: a star top left. `visible` instead of `itemEnabled`; no label (the description panel names it). `rankTexture` shows nothing. |

The grid's "N of M" counter is the UI's own and nothing feeds it (40 tiles read "40 of 39" on the
last one).
