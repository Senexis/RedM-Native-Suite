# Loadout & Purchases

## The weapon loadout

The **Weapon Loadout** row opens a page of six slots. Picking a slot opens its weapons: the
weapons whose `slot` it is. The page labels each slot itself; `NativeLobby.GetSlot(id)`, or a
definition's `slots`, gives each one's keys.

| Slot | The game's label |
| --- | --- |
| `shortArmLeft` | **Sidearm Left** |
| `shortArmRight` | **Sidearm Right** |
| `longArm` | **Longarm Back** |
| `longArmBackup` | **Longarm Shoulder** |
| `melee` | **Melee Weapons** |
| `throwables` | **Throwables** |

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `text` | What the slot holds, on the right of its row | A string or a text value | `""` |
| `enabled` | Whether it can be picked | `true` or `false` | `true` |
| `tooltip` | The footer while it is focused | A string, a text value or `false` | The game's |

Give the weapons with `NativeLobby.SetWeapons(list)`, or a definition's `weapons`; each is a
handle, `NativeLobby.GetWeapon(id)`.

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `label` | The weapon's name | A string or a text value | `""` |
| `slot` | The slot whose page it shows on | A slot's id | `nil` |
| `chosen` | A check at the end of its row | `true` or `false` | `false` |
| `tooltip` | The footer while it is focused | A string, a text value or `false` | `false` |
| `visible` | Whether it shows | `true` or `false` | `true` |
| `enabled` | Whether it can be picked | `true` or `false` | `true` |

Picking a slot sends `select` with the `slot`; picking a weapon sends `select` with the `weapon`
and its `slot`. Which weapons a slot holds, and giving them, are your resource's.

```lua
NativeLobby.GetSlot("longArm"):SetText("Lancaster Repeater")
NativeLobby.SetWeapons({
    { id = "lancaster", label = "Lancaster Repeater", slot = "longArm", chosen = true },
    { id = "springfield", label = "Springfield Rifle", slot = "longArm" },
})
```

## Purchases

The **Purchases** row opens a list of things to buy, with a panel for the one focused: its
description, effects and price. The page can have [tabs](/lobby/menu/stable#tabs) (`"purchases"`). Give the
purchases with `NativeLobby.SetPurchases(list)`, or a definition's `purchases`; each is a handle,
`NativeLobby.GetPurchase(id)`.

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `label` | The purchase's name | A string or a text value | `""` |
| `tab` | The tab it shows on | A whole number or `nil` (every tab) | `nil` |
| `sale` | The sale stamp on its row | `true` or `false` | `false` |
| `buyMax` | The **Buy Max** prompt's text, such as `"Buy Max ($4.50)"` | A string, a text value or `false` (no prompt) | `false` |
| `description` | The panel's text | A string or a text value | `""` |
| `priceLabel` | The label before the panel's price | A string or a text value | The game's **Restock** |
| `price` | The panel's price, in cents | A whole number or `false` | `false` |
| `affordable` | Whether the price shows as one the player can pay | `true` or `false` | `true` |
| `effects` | The panel's RPG effect icons | A table of effects, as native-shop's [effects](/shop/menus/details#effects), or `false` | `false` |
| `tooltip` | The footer while it is focused | A string, a text value or `false` | `false` |
| `visible` | Whether it shows | `true` or `false` | `true` |
| `enabled` | Whether it can be bought | `true` or `false` | `true` |

```lua
NativeLobby.GetPurchase("tonic"):SetEffects({ health = 2, healthCore = { level = 1, duration = 3 } })
```

Holding the buy prompt sends `buy` with the `purchase` and `max = false`; holding **Buy Max**
sends it with `max = true`. **Buy Max** is a long hold of about 2 seconds (a 1.5-second hold
doesn't buy). Charging and giving the purchase are your resource's.
