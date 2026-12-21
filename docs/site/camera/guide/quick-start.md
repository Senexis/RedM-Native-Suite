# Quick Start

## Show the display

```lua
-- client.lua
local display = NativeCamera.GetDisplay()

RegisterCommand("lens", function()
    display:Set({
        roll = "4 / 30",
        label1 = "Filter: Sepia",
        label2 = "Intensity: 80%",
    })
    display:SetVisible(true)
end)

RegisterCommand("unlens", function()
    display:SetVisible(false)
end)
```

`/lens` shows **4 / 30** at the top of the screen with the two filter lines under it, and hides
most of the rest of the HUD. Nothing else happens: no camera opens.

## Change it while it shows

Every setter writes at once, so the lines change as you set them:

```lua
display:SetRoll("5 / 30")
display:SetLabel2(nil) -- the line goes blank
```

## One setter per property

Each key has its own setter (`display:SetLabel1(...)`), a getter (`display:GetLabel1()`), and
`display:Set(key, value)`, `display:Set({ ... })` and `display:Update({ ... })` set any of them
by name. `nil` gives a key back to its default.

## Fill it from the example

The roll, the photos and the filter wording are in `example-camera`: see
[The Example's Camera](/camera/display/example) and copy what your server needs.

## Where to go next

- [The Camera Display](/camera/display/display) for every key and setter.
- [NativeCamera (Client)](/camera/reference/api/client) for every call.
