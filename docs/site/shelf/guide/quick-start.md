# Quick Start

## A good on the shelf

```lua
-- fxmanifest.lua
dependency "native-shelf"
client_script "@native-shelf/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua
NativeShelf.AddItem("consumable_bread_roll", { price = 0.25 })
NativeShelf.AddItem("consumable_peaches_can", { price = 0.9 })
NativeShelf.SetMode("buy")
```

Walk up to the bread rolls in the Valentine general store: they show Browse, Examine and
"Buy ($0.25)".

## Selling it

A buy sends the `buy` event and changes nothing else. Your handler charges the player and gives
the item:

```lua
NativeShelf.AddEventHandler("buy", function(event)
    -- charge event.price * event.quantity and give the item here
    print(("Bought %d for $%.2f"):format(event.quantity, event.price))
end)
```

## A sale

The examine card's footer shows the item's price. A `footer` key shows something else, such as
the old price:

```lua
NativeShelf.GetItem("consumable_peaches_can"):Update({
    price = 0.45,
    footer = { cash = 0.45, was = 0.9 },
})
```

## When native-shelf restarts

The API gives it your goods and mode again, then sends the `start` event.

## Where to go next

- [Items & the Store Mode](/shelf/pages/items) for every key.
- [NativeShelf](/shelf/reference/api/native-shelf) for every call.
