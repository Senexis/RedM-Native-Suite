# Quick Start

## A tile and a coupon

```lua
-- fxmanifest.lua
dependency "native-hub"
client_script "@native-hub/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua
NativeHub.GetTile():Update({ text = "Rank 12", vip = true, color = "COLOR_VIP" })

local coupon = NativeHub.AddCoupon({
    name = "Stable Coupon",
    description = "50% off one horse at any stable.",
    location = "Use it at any stable.",
    icon = { "inventory_items", "consumable_pineapples_can" },
    star = true,
    tooltip = "Expires in 2 days",
    tooltipTime = true,
    prompt = "Use",
})

RegisterCommand("hub", function()
    CreateThread(function()
        NativeHub.Open() -- or NativeHub.Open({ page = "coupons" })
    end)
end, false)
```

## Using a coupon

Holding the prompt sends a `use` event and changes nothing. Your handler decides what using it
does, and sets the keys that show it:

```lua
NativeHub.AddEventHandler("use", function(event)
    -- give the discount here
    event.coupon:Update({ enabled = false, prompt = false, tooltip = "You used this coupon." })
end)
```

## When native-hub restarts

Its tile and coupons start empty again. Set yours again on the `start` event:

```lua
NativeHub.AddEventHandler("start", setMyCoupons)
```

## Where to go next

- [The Hub & Rewards Tile](/hub/pages/hub) and [Coupons](/hub/pages/coupons) for every key.
- [NativeHub](/hub/reference/api/native-hub) for every call.
