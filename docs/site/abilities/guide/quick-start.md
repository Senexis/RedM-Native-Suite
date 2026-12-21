# Quick Start

## Set what the player has

Set each card and slot from your own data, one property at a time. Nothing is worked out for you:
a card above the player's rank is locked only when you lock it.

```lua
-- client.lua, with what your server sent: rank, owned cards, loadout
local function apply(data)
    for _, card in ipairs(NativeAbilities.GetCards()) do
        local owned = data.cards[card.id]
        card:SetOwned(owned ~= nil)
        card:SetTier(owned and owned.tier or 1)
        card:SetLocked(owned == nil and data.rank < MyRanks[card.id])
    end

    NativeAbilities.GetSlot(1):SetCard(data.loadout[1] or false)
end
```

## Answer the player

Every action is an event with the card, tier or slot. Ask your server, then set what changed, or
refuse with a text that shows in the page's footer.

```lua
NativeAbilities.AddEventHandler("buy", function(event)
    local ok, reason = MyServer.Buy(event.card.id) -- waits for your server
    if ok then
        event.card:SetOwned(true)
    else
        event:Refuse(reason)
    end
end)

NativeAbilities.AddEventHandler("equip", function(event)
    if MyServer.Equip(event.card.id, event.slot.number) then
        event.slot:SetCard(event.card) -- the page goes back to the loadout
    end
end)
```

## Show progress

A card's bar shows any progress: XP, medals, waves. Mark the next tier ready when it can be bought.

```lua
local card = NativeAbilities.GetCard("paint_it_black")
card:SetProgressMin(0)
card:SetProgressMax(5)
card:SetProgress(3)
card:SetProgressText("3 of 5 Medals")
card:GetTier(2):SetReady(false)
card:GetTier(2):SetNote("Win 2 more medals.")
```

## Open the page

```lua
RegisterCommand("abilities", function()
    local ok, reason = NativeAbilities.Open()
    if not ok then print("Can't open: " .. reason) end
end)
```

The game's own Abilities page, from its wheel or pause menu, shows the same cards with no call
needed.

## Where to go next

- [Cards & Slots](/abilities/cards/cards) for every property.
- [Player Actions](/abilities/cards/actions) for every event.
- [Your Server's Rules](/abilities/cards/server) for buying and saving on the server, as the
  example does.
