# Quick Start

## Show the bar

```lua
-- client.lua
local bar = NativeLocation.GetBar()

RegisterCommand("here", function()
    bar:SetLocation("TOWN_VALENTINE")
    bar:SetText("Welcome, stranger")
    bar:Show()
end)
```

`/here` slides in **Valentine** with your line under it for 4 seconds.

## Set several keys at once

```lua
bar:Set({ location = "TOWN_RHODES", text = "~COLOR_RED~Restricted Area~s~", durationMs = 6000 })
bar:Update({ text = NativeLocation.unset }) -- back to no line
print(bar:GetLocation(), bar:Get("durationMs"), bar:IsShowing())
bar:Hide()
```

A message can't change once the game shows it: keys you set while the bar shows apply the next
time you call `bar:Show()`.

## Run the example's rules

Picking the place from regions, landmarks, water and districts, the time and
temperature line, the law warnings and showing the bar when the player reveals the HUD are all in
`example-location`: see [The Example's Rules](/location/bar/rules) and copy what your server
needs.

## Where to go next

- [The Location Bar](/location/bar/bar) for every key and setter.
- [NativeLocation (Client)](/location/reference/api/client) for every call.
