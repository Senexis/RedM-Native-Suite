# Quick Start

## Open a poker table

```lua
-- client.lua
RegisterCommand("table", function()
    local tableHandle = NativeMinigames.Open("poker") -- or Open("poker", 4) for card set 4
    if not tableHandle then return end

    local you = tableHandle:GetPlayer(1)
    you:Update({ visible = true, money = "$20.00", dealer = true })

    local bot = tableHandle:GetPlayer(2)
    bot:Update({ visible = true, money = "$18.50", state = "$0.50, Big blind" })

    tableHandle:GetTotal(1):Update({ text = "Pot", money = "$0.75" })
end)
```

`/table` shows the player stack at the bottom left with two seats, the dealer button on yours,
and the pot at the top right. Nothing else happens: no cards are dealt and nobody bets.

## Show cards

A seat shows either its money or its hand: turn `moneyVisible` off to show
the cards in its place.

```lua
you:SetMoneyVisible(false)
you:GetToken(1):SetTexture("HEARTS_A")
you:GetToken(2):SetTexture("SPADES_K")

tableHandle:GetCommunityCard(1):SetTexture("CLUBS_7")
```

Card textures are `HEARTS_`, `DIAMONDS_`, `SPADES_` or `CLUBS_` with `2` to `10`, `J`, `Q`, `K`
or `A`. `""` shows no card. `faceDown = true` shows the card's back (`BACK`) and keeps its face
for when it turns up:

```lua
tableHandle:GetCommunityCard(4):Update({ texture = "DIAMONDS_Q", faceDown = true })
tableHandle:GetCommunityCard(4):SetFaceDown(false) -- the turn
```

## Mark the turn

```lua
bot:Update({ active = true, current = true, turnTimer = 100, turnTimerPulse = true })
-- drain it: turnTimer 0 to 100, -1 hides it
```

## Close it

```lua
NativeMinigames.Close() -- or tableHandle:Close()
```

The table also closes when your resource stops.

## Play poker

The deck, the blinds, the bets, the bots and the showdown are in `example-minigames`: see
[The Example's Poker](/minigames/hud/poker) and copy what your server needs.

## Where to go next

- [The Seats](/minigames/hud/seats) for every key of a seat and its tokens.
- [NativeMinigames (Client)](/minigames/reference/api/client) for every call.
