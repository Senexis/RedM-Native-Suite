# Quick Start

## 1. Depend on the core

Add the API to your resource's manifest. It defines the global `NativeShop` in your resource; no
exports, events or ids to manage.

```lua
-- fxmanifest.lua
dependency "native-shop"
client_script "@native-shop/client/api.lua"
```

Rows that call your server, with [server actions](/shop/menus/server-actions), also need
`server_script "@native-shop/server/api.lua"`. A resource that only shows
[server menus](/shop/menus/server-menus) needs that line alone, and no client script.

## 2. Create a menu

```lua
-- client.lua
local store = NativeShop.CreateMenu({
    id = "store",
    title = "GENERAL STORE",
    subtitle = "Valentine",
    scene = "description",
    items = {
        {
            id = "beans",
            label = "Canned Beans",
            description = "Restores a little health.",
            tooltip = "In stock",
            price = { cash = 0.75 },
            prompts = { select = "Buy" },
            onSelect = function(event)
                event.item:Update({ price = { text = "Owned" } })
            end,
        },
        { id = "tools", label = "Tools", tooltip = "Hammers, saws & more", opens = "store_tools" },
        { id = "leave", label = "Leave", tooltip = "Close the store", onSelect = NativeShop.Close },
    },
})

NativeShop.CreateMenu({
    id = "store_tools",
    title = "TOOLS",
    subtitle = "General Store",
    items = {
        {
            label = "Size",
            tooltip = "Pick a size",
            options = { "Small", "Medium", "Large" },
            value = 2,
            onChange = function(event)
                print("Size", event.value, event.option)
            end,
        },
    },
})
```

## 3. Open it

```lua
RegisterCommand("store", function()
    store:Open()
end)
```

`/store` now opens the general store. **Tools** opens the second menu, and Back returns to the
first with its focus where it was.

## 4. Change it while it shows

Everything goes through the handles, and changes show at once when they are on screen:

```lua
store:GetItem("beans"):SetDescription("Fresh from the cannery.")
store:SetSubtitle("Rhodes")
```

For changes over time, give the menu an `onTick` handler: it runs only while that menu is on
screen.

```lua
NativeShop.CreateMenu({
    id = "clock",
    title = "CLOCK",
    subtitle = "Live",
    tickInterval = 1000,
    items = { { id = "time", label = "Time", tooltip = "The game time" } },
    onTick = function(event)
        local text = ("%02d:%02d"):format(GetClockHours(), GetClockMinutes())
        event.menu:GetItem("time"):SetRightText(text)
    end,
})
```

## Where to go next

- [API Basics](./basics): ids, handles, setters and how changes reach the screen.
- [Menus](/shop/menus/menus) and [Items](/shop/menus/items): everything a menu and an item can hold.
- The `base-demos` resource has a working example of every feature; its source is a good
  companion to these pages.
