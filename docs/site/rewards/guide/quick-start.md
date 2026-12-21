# Quick Start

## Set the pass

Set the pass from your client script, with what never changes: its names, how many ranks it has
and what each reward shows.

```lua
-- client.lua
local pass = NativeRewards.SetPass({
    name = "Frontier Pass",
    vipName = "Frontier VIP Pass",
    rankCount = 20,
    ranks = {
        [1] = {
            free = { label = "Arrows", icon = { "inventory_items", "ammo_arrow" } },
            vip = { { label = "Fire Arrows", icon = { "inventory_items", "ammo_arrow_fire" } } },
        },
    },
})
```

## Set what the player has

Set each property from your own data. Nothing is worked out for you: a reward is locked only when
you lock it, and shows a prompt only when you give it one.

```lua
-- with what your server sent: the player's rank, XP and claims
pass:SetVip(data.vip)
pass:SetTitle(("Frontier Pass - Rank %d"):format(data.rank))

local rank = pass:GetRank(1)
rank:Set({ progressMin = 0, progressMax = 1000, progress = data.xp })
rank:SetRulerEnabled(data.rank >= 1)

local arrows = rank:GetReward("free")
arrows:SetLocked(data.rank < 1)
arrows:SetOwned(data.claimed.arrows == true)
arrows:SetPrompt(data.rank >= 1 and not data.claimed.arrows and "claim" or false)
```

Every key has three forms: `reward:SetOwned(true)`, `reward:Set("owned", true)` and
`reward:Set({ owned = true, locked = false })` (or `reward:Update({ ... })`).

## Answer the player

Every action is an event with the handles. Ask your server, then set what changed, or refuse with
a text that shows as the tooltip, in red.

```lua
NativeRewards.AddEventHandler("claim", function(event)
    local ok, reason = MyServer.Claim(event.reward.rank, event.reward.track, event.reward.slot)
    if ok then
        event.reward:Update({ owned = true, prompt = false })
    else
        event:Refuse(reason)
    end
end)
```

## Set the tile

```lua
NativeRewards.GetTile():Update({ enabled = true, text = "Rank 5", tooltip = "Earn XP to rank up." })
```

The tile opens the page from the pause menu while it is `enabled`.

## Open the page

```lua
RegisterCommand("rewards", function()
    CreateThread(function()
        local ok, reason = NativeRewards.Open()
        if not ok then print("Can't open: " .. reason) end
    end)
end)
```

## Where to go next

- [The Pass, Ranks & Rewards](/rewards/pass/passes) for every property.
- [Player Actions](/rewards/pass/actions) for every event.
- [Your Server's Rules](/rewards/pass/server) for XP, dates, money and saving on the server, as
  the example does.
