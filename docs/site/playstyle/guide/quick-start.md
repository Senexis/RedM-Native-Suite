# Quick Start

## Show the icon

```lua
-- client.lua
local icon = NativePlaystyle.GetIcon()

RegisterCommand("shield", function()
    icon:SetState("pending")
    icon:SetVisible(true)
end)

RegisterCommand("noshield", function()
    icon:SetVisible(false)
end)
```

`/shield` shows the shield pulsing; `/noshield` hides it. The icon never changes on its own.

## Set several keys at once

```lua
icon:Set({ state = "revoked", visible = true })
icon:Update({ state = NativePlaystyle.unset }) -- back to the default style
print(icon:GetState(), icon:Get("visible"))
```

## Post a ticker

```lua
NativePlaystyle.PostTicker("defensive") -- "Defensive enabled", in the player's language
```

## Run the example's playstyle

The delays, the passive flag, revoking Defensive on an attack and remembering it are all in
`example-playstyle`: see [The Example's Playstyle](/playstyle/playstyle/modes) and copy what your
server needs.

## Where to go next

- [The Passive Icon](/playstyle/playstyle/icon) for every key and setter.
- [Tickers](/playstyle/playstyle/tickers) for the helper.
- [NativePlaystyle (Client)](/playstyle/reference/api/client) for every call.
