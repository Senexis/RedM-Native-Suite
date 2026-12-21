# Quick Start

## Show the card

```lua
-- client.lua
local card = NativeFishing.GetCard()

RegisterCommand("caught", function()
    card:Set({
        title = "4.1 lb Largemouth Bass",
        text = "An anglers' favorite that fights harder than it tastes.",
    })
    card:Show()
end)

RegisterCommand("letgo", function()
    card:Hide()
end)
```

`/caught` brings up the card with **4.1 lb Largemouth Bass** over the line about the fish.
Nothing else happens: no fish is caught or given. The game loads the card's flow block first,
so it comes up a moment after `Show`.

## One setter per property

Each key has its own setter (`card:SetTitle(...)`), a getter (`card:GetTitle()`), and
`card:Set(key, value)`, `card:Set({ ... })` and `card:Update({ ... })` set any of them by name.
`nil` gives a key back to its default. Keys set while the card shows are written at once.

## Weights in the player's units

The card's weights can be in the player's units. `NativeLib.Format` writes them:

```lua
local Format = NativeLib.Format
card:SetTitle(("%s Perch"):format(Format.Weight(0.4))) -- "0.9 lb Perch" or "0.4 kg Perch"
```

## Show a catch from the example

The fish, the wording, the weights and when the card goes are in `example-fishing`: see
[The Example's Catch](/fishing/card/example) and copy what your server needs.

## Where to go next

- [The Fish Card](/fishing/card/card) for every key and setter.
- [NativeFishing (Client)](/fishing/reference/api/client) for every call.
