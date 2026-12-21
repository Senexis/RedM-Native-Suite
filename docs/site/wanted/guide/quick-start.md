# Quick Start

## Show a message

```lua
-- client.lua
local message = NativeWanted.GetMessage(1)

RegisterCommand("seen", function()
    CreateThread(function()
        message:Set({
            title = "WITNESS",
            color = "darkRed",
            line1 = "Investigating",
            line2 = "Horse Theft",
        })
        message:SetVisible(true)

        Wait(2000)
        message:SetLine(2) -- scrolls to Horse Theft

        Wait(4000)
        message:SetVisible(false)
    end)
end)
```

`/seen` slides in **WITNESS** over **Investigating** at the top right, scrolls to **Horse Theft**
and slides out. Nothing else happens: the player isn't wanted.

## One message at a time

The three messages take the same spot. Show one and hide the others, and the one that showed
slides out as the next slides in:

```lua
NativeWanted.GetMessage(1):SetVisible(false)
local law = NativeWanted.GetMessage(3)
law:Update({ color = "red", line1 = "BOUNTY $25.00", line2 = "Murder", line = 1 })
law:SetVisible(true)
law:Flash() -- the background flashes
```

## Drain it away

```lua
law:SetShortCooldown(true) -- or SetLongCooldown(true)
```

The title's color drains away. Hide the message when
you're done, and turn the cooldown off again before you show it next.

## The bounty hunter warning

```lua
local warning = NativeWanted.GetWarning()
warning:SetVisible(true)
Wait(4000)
warning:SetVisible(false)
```

## The example's steps

Which message says what, the timings, the colors and the sounds are in `example-wanted`: see
[The Example's Steps](/wanted/display/steps) and copy what your server needs.

## Where to go next

- [The Law Messages](/wanted/display/messages) for every key and setter.
- [NativeWanted (Client)](/wanted/reference/api/client) for every call.
