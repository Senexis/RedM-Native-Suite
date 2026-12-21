# Quick Start

## A first panel

```lua
-- fxmanifest.lua
dependency "native-tithing"
client_script "@native-tithing/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua
local panel = NativeTithing.Show({
    text = "Camp Supplies",
    supplies = { health = "COLOR_RED", ammo = true, food = "COLOR_YELLOW" },
    campFunds = 1680,
    playerCash = 50.27,
})
```

That shows "Camp Supplies" with a red health icon, a white ammo icon and a yellow food icon,
$1,680.00 next to the tent and $50.27 next to the cash icon.

## Changing it

```lua
panel:SetCampFunds(1685.25)               -- one amount
panel:SetSupplies({ ammo = "COLOR_RED" }) -- one supply's color; the others stay
panel:Update({ text = NativeTithing.unset }) -- any keys at once; unset clears one
```

## Hiding it

```lua
panel:Hide()
```

To show the panel at a spot, show it when the player comes near the spot and hide it when they
walk away; the example's `/tithing box` does this. Another resource that shows a panel replaces yours; see
[Who Owns the Panel](/tithing/panel/ownership).

## Where to go next

- [The Panel](/tithing/panel/keys) for every key.
- [NativeTithing](/tithing/reference/api/native-tithing) for every call.
