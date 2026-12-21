# Quick Start

## Add a role

Add a role from your client script, with what never changes: its style (or name and pictures),
how many ranks it has, the rewards its ranks show and its kit items.

```lua
-- client.lua
local trader = NativeRoles.AddRole({
    id = "trader",
    style = "trader", -- the game's Trader card, texts and pictures
    rankCount = 20,
    ranks = {
        [5] = { label = "$50", icon = { "inventory_items", "folder_kit_keychain" } },
    },
    kit = {
        { id = "apple", rank = 2, label = "Apple", icon = { "inventory_items", "consumable_apple" } },
        { id = "bandana", rank = 2, label = "Bandana", price = { cash = 25 } },
    },
})
```

## Set what the player has

Set each property from your own data. Nothing is worked out for you: a rank is complete only when
you say so, and a kit item unlocks only when you unlock it.

```lua
-- with what your server sent: the player's rank and XP in the role
trader:SetRank(data.rank)
trader:SetProgressMin(0)
trader:SetProgressMax(data.nextRankXp)
trader:SetProgress(data.xpIntoRank)

for number = 1, 20 do
    trader:GetRank(number):SetStatus(number <= data.rank and "complete" or "locked")
end

trader:GetKitItem("apple"):SetUnlocked(data.rank >= 2)
trader:GetKitItem("apple"):SetOwned(data.owned.apple == true)
```

Progress is any number: XP, medals, waves won. `SetProgressText` changes the line under the bar.

## Answer the player

Every action is an event with the role and the item. Ask your server, then set what changed, or
refuse with a text that shows as the tooltip (in red on the role cards, plain on a role's page).

```lua
NativeRoles.AddEventHandler("claim", function(event)
    local ok, reason = MyServer.Claim(event.role.id, event.item.id) -- waits for your server
    if ok then
        event.item:SetOwned(true)
    else
        event:Refuse(reason)
    end
end)
```

## Show a rank-up

```lua
trader:ShowRankUp(5) -- the game's rank-up toast; its prompt opens the role's page on rank 5
```

## Open the screens

```lua
RegisterCommand("roles", function()
    CreateThread(function()
        local ok, reason = NativeRoles.Open()
        if not ok then print("Can't open: " .. reason) end
    end)
end)
```

The pause menu's Roles tile and the rank-up toasts open the same screens with no call needed.

## Where to go next

- [Roles, Ranks & Kits](/roles/roles/roles) for every property.
- [Player Actions](/roles/roles/actions) for every event.
- [Your Server's Rules](/roles/roles/server) for XP, rewards, money and saving on the server, as
  the example does.
