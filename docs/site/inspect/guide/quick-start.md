# Quick Start

## Show the card

```lua
-- client.lua
local card = NativeInspect.GetCard()

RegisterCommand("look", function()
    card:Set({
        title = "Cattleman Revolver",
        tip = "Weapon needs cleaning",
        damage = 60, damagePerfectCondition = 75, damageMax = 90,
        range = 35, rangePerfectCondition = 40, rangeMax = 60,
        condition = 55, conditionMax = 100,
    })
    card:Show()
end)

RegisterCommand("unlook", function()
    card:Hide()
end)
```

`/look` brings up the card with **Cattleman Revolver** at the top, the damage and range bars
filled, and the condition bar half full. Nothing else happens: no weapon is read or changed.
The game loads the card's flow block first, so it comes up a moment after `Show`.

## Change it while it shows

Every setter writes at once while the card shows, so the bars move as you set them:

```lua
card:SetCondition(80)
card:SetDamage(70)
card:SetTip("Weapon is clean")
```

## One setter per property

Each key has its own setter (`card:SetDamageMax(90)`), a getter (`card:GetDamageMax()`), and
`card:Set(key, value)`, `card:Set({ ... })` and `card:Update({ ... })` set any of them by name.
`nil` gives a key back to its default.

## Fill it from the example

Reading the weapon in the player's hands, its wear and its tips is in `example-inspect`:
see [The Example's Card](/inspect/card/example) and copy what your server needs.

## Where to go next

- [The Inspect Card](/inspect/card/card) for every key and setter.
- [NativeInspect (Client)](/inspect/reference/api/client) for every call.
