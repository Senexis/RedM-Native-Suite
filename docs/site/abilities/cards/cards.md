# Cards & Slots

Everything the page shows is a property of a card, a tier or a slot. Each handle has
`Set(key, value)`, `Get(key)` and `Update(patch)`, and a `Set<Key>` and `Get<Key>` for every key
(`card:SetOwned(true)`, `slot:GetLocked()`). None is worked out from another: the page shows
exactly what was set. A wrong value is refused with a [warning](/abilities/guide/debugging).

Changes show on the next frame while the page is open.

## Cards

The resource starts with 33 default cards, with their texts, pictures and prices, none owned
and none locked.

![A row of ability cards: owned cards show their face, the rest show the card back](/screenshots/abilities/cards.webp)

```lua
local card = NativeAbilities.GetCard("paint_it_black")
card:SetOwned(true)
card:SetTier(2)
```

| Key | Value | Shows |
| --- | --- | --- |
| `owned` | boolean | The card's face, its tier color and the Equip and Upgrade prompts; a card that isn't owned shows the card back and the Buy prompt. |
| `tier` | 1 to the card's tier count | The tier shown on the card, its description and color. The upgrade page offers the tier after it. |
| `locked` | boolean | The card dimmed with a lock, no Buy prompt, and the footer "Reach rank ~1~" with its `rank`. |
| `rank` | number, text or `false` | The rank shown on the card and in a locked card's footer. Only shown; it locks nothing. |
| `progress`, `progressMin`, `progressMax` | numbers | The card's progress bar. With no maximum above the minimum, there is no bar. |
| `progressText` | text or `false` | The focus card's progress line in place of the game's "~1~/~2~ XP". |
| `footer` | text or `false` | The footer while the card is focused, in place of the game's own. |
| `label` | text | The card's title. |
| `image` | `{ dictionary, texture }` | The card's face. |
| `color` | a color's name or `false` | The card's color, such as `"ABILITY_CARD_COMBAT_TIER_3"` or `"COLOR_RED"`. `false` (the default) shows the game's color for its category and tier, or white while it isn't owned. |
| `category` | `"deadeye"`, `"combat"`, `"recovery"`, `"defense"` | Which browser page shows it, and which slots it fits. |

`NativeAbilities.GetCard(id)` returns `nil` for an id that doesn't exist, and `NativeAbilities.GetCards()`
returns every card's handle in browsing order. `card.id` is the card's id and `card:GetSlot()` the handle of
the slot it is in, or `nil`.

Texts are a string, a number, or a game text (`NativeAbilities.GetGameText(key)`).

### The fields the game's rules work out

The card's other fields follow the game's rules from the keys above (a card that isn't owned
and isn't locked is buyable, an owned card can show the upgrade prompt, and so on). Each has a
key of its own that wins over the rule; `nil` gives it back.

| Key | Kind | Field |
| --- | --- | --- |
| `notOwned` | boolean | `ability_card_not_owned` |
| `inactive` | boolean | `ability_card_inactive` (the card dimmed; `locked` by default) |
| `equipped`, `equippable` | boolean | `ability_card_equipped`, `ability_card_equippable` |
| `buyable`, `buyAffordable` | boolean | `ability_card_buyable` (and its cash and gold prompts), `ability_card_buy_affordable` (off while tier I isn't `affordable`) |
| `buyText` | text | `ability_card_buyable_text` (`IB_BUY`, or `IB_REDEEM` for a free tier) |
| `upgradePossible`, `upgradeVisible`, `upgradeEnabled` | boolean | `ability_card_upgrade_possible`, `_visible`, `_enabled` |
| `upgradeText` | text | `ability_card_upgrade_text` (`IB_UPGRADE`) |
| `upgradeable`, `upgradeAffordable` | boolean | `ability_card_upgradeable` (and its cash and gold prompts), `ability_card_upgrade_affordable` (on when the tier is `ready` and `affordable`) |
| `affordable` | boolean | `ability_card_is_affordable` (the shown tier's `affordable`: a faded price) |
| `glint` | boolean | `ability_card_glint_visible` (a tier ready to upgrade) |
| `pulseBuy`, `pulseSelect` | boolean | `ability_card_pulse_buy`, `ability_card_pulse_select` (`false`) |
| `purchaseText` | text | the focus card's `ability_card_focus_purchase_type_text`: "Price" (`IB_PRICE`), "Upgrade" (`IB_UPGRADE`), and for a free tier "Reward Price" or "Upgrade Reward" |
| `infoVisible` | boolean | the focus card's `ability_card_focus_info_visible` |

## Tiers

![The focus card's panel for Slow and Steady at tier II, with its progress bar and XP Required beside Upgrade](/screenshots/abilities/card-details.webp)

```lua
local tier = card:GetTier(3)
tier:SetPrice({ gold = 10 })
tier:SetReady(true)
```

| Key | Value | Shows |
| --- | --- | --- |
| `price` | `{ cash = dollars }`, `{ gold = bars }` or `false` | The price shown to buy (tier I) or upgrade to it. `false` shows "Free" and the Buy prompt reads "Claim". Only shown; nothing is charged. Gold prices use the game's gold display, which is larger than the cash one. |
| `ready` | boolean | Whether the upgrade to this tier can be bought: the Buy Upgrade prompt is on, and the card glints. An upgrade that isn't ready shows the game's "XP Required" beside it. |
| `affordable` | boolean | Whether the player can pay its price (`true` by default). `false` turns the Buy or Buy Upgrade prompt off and fades the price. Only shown; the game's wallet can't be read or set from a script, so the resource that keeps the money sets it. |
| `note` | text, `false` or `nil` | The line beside the focus card's price, which takes the price's place. `nil` (the default) gives the game's: "Free" for a free tier, "XP Required" for an upgrade that isn't `ready`; `false` hides it. The upgrade page shows no line. |
| `description` | text | The tier's description. |

`tier.number` is the tier's number; `tier:GetCard()` its card.

## Slots

```lua
local slot = NativeAbilities.GetSlot(2)
slot:SetLocked(true)
slot:SetRank(10)
slot:SetCard("horseman") -- or a card's handle, or false to empty it
```

Slot 1 holds a Dead Eye card, slots 2 to 4 passive cards. A slot's
`rank` starts at 0, 10, 20 and 40. `NativeAbilities.GetSlot(number)` returns `nil` outside 1 to 4. A card sits
in one slot at a time; setting it in another takes it out of the first. Every slot starts empty
and not locked.

![The loadout's four slots, Dead Eye and three passives, with the focused card's description](/screenshots/abilities/loadout-slots.webp)

## On the HUD and the wheel

The loadout also shows outside the page: the HUD's ability card indicators and the loadout in the
weapon wheel read the slots. `native-abilities` writes them as soon as it starts, and again
whenever a card or slot changes while the page is closed, so they show before anyone opens the
page. With no slot set, they show four empty slots. When `native-abilities` stops, it hides the
indicators and empties the wheel's loadout.

![The loadout's four cards as the weapon wheel shows them](/screenshots/abilities/wheel-cards.webp)

| Key | Value | Shows |
| --- | --- | --- |
| `card` | a card's handle or id, or `false` | The card in the slot. `slot:GetCard()` gives the card's handle. |
| `locked` | boolean | The slot locked, with its `rank`; it can't be selected. |
| `rank` | number, text or `false` | The rank shown on a locked slot. Only shown. |
| `title` | text | The slot's title. |
| `footer` | text or `false` | The footer while the slot is focused, in place of the game's own. |
| `selectableVisible`, `selectableEnabled` | boolean | The slot's select prompt, over the rule (shown while it isn't locked). |
| `removableVisible`, `removableEnabled` | boolean | The slot's remove prompt, over the rule (shown while it holds a card). |
| `active` | boolean | `ability_card_active` (`false`). |
| `highlight` | number | `ability_card_highlight_opacity` (`0`). |

## Cards of your own

```lua
local medic = NativeAbilities.AddCard({
    id = "medic",
    category = "recovery",
    label = "Field Medic",
    image = { "ability_cards_set_b", "ability_card_iron_lung" },
    tiers = {
        { price = { cash = 100 }, description = "Revive allies faster." },
        { price = { cash = 400 }, description = "Revive allies much faster." },
    },
    rank = 12,
})
```

`id`, `category`, `image` and `tiers` (1 to 3) are required; `label` defaults to the id. A tier takes
`price`, `description`, `ready`, `affordable` and `note`. A definition takes any card key too.
`NativeAbilities.AddCard` returns the card's handle, or `nil` with a [warning](/abilities/guide/debugging)
when the definition is refused. Adding a card with an existing id replaces it, `card:Remove()`
removes one (out of its slot too), and the page has room for 35. `NativeAbilities.Reset()`
puts the default cards back, none owned, every slot empty.

## After a restart

When `native-abilities` restarts, it starts from the defaults again. Set your cards and slots in
the `start` event:

```lua
NativeAbilities.AddEventHandler("start", function()
    apply(MyState)
end)
```
