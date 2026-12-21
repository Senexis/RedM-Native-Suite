-- The shelf example: /shelf stocks the Valentine general store's shelves and puts
-- the player in buy mode, so its goods show Browse, Examine and Buy prompts with
-- their prices. /shelf steal and /shelf take change the mode, /shelf sale shows
-- old prices in the examine card's footer, /shelf lock dims the Buy prompts,
-- /shelf ammo adds an ammo line to one card and /shelf off takes it all back.
-- native-shelf only answers the game's prompts and sends the events; the example
-- prints what the player did and charges, gives and adds bounty for nothing

local Text <const> = NativeLib.Text
local Config <const> = ExampleShelf.Config

-- What /shelf turned on: sale prices, dimmed Buy prompts, the ammo line
local state = {
    sale = false,
    lock = false,
    ammo = false,
}

-- Each good's name by its unsigned hash, for the events
local names = {}
for name in pairs(Config.items) do
    names[joaat(name) & 0xFFFFFFFF] = name
end

--- Prints a line in the F8 console.
---@param key string The text's key in locales/en.lua.
---@param values table? The values it fills in.
local function say(key, values)
    print("[ExampleShelf] " .. Text.Translate(key, values))
end

--- Turns the store's shelf goods on, as the game's shop script does.
local function stockShelves()
    local interior = GetInteriorAtCoords(Config.store.x, Config.store.y, Config.store.z)
    for _, set in ipairs(Config.sets) do
        if not IsInteriorEntitySetActive(interior, set) then
            ActivateInteriorEntitySet(interior, set, 0)
        end
    end
end

--- Gets a good's keys as /shelf's toggles have them.
---@param name string The good's name.
---@return table keys
local function getKeys(name)
    local price = Config.items[name]
    local keys = {
        price = state.sale and price * (1 - Config.saleDiscount) or price,
        buyEnabled = not state.lock,
        footer = NativeShelf.unset,
        ammo = NativeShelf.unset,
    }
    if state.sale then
        keys.footer = { cash = keys.price, was = price }
    end

    if state.ammo and name == "consumable_sweet_corn_can" then
        keys.ammo = { current = Config.ammo.current, max = Config.ammo.max }
    end

    return keys
end

--- Adds every good, or sets its keys again.
local function stock()
    for name in pairs(Config.items) do
        local item = NativeShelf.GetItem(name)
        if item then
            item:Update(getKeys(name))
        else
            NativeShelf.AddItem(name):Update(getKeys(name))
        end
    end
end

--- Gets the name of an event's item.
---@param event table The event.
---@return string name
local function getName(event)
    return names[event.item.id] or tostring(event.item.id)
end

NativeShelf.AddEventHandler("examine", function(event)
    say("examine", { item = getName(event) })
end)

NativeShelf.AddEventHandler("putBack", function(event)
    say("putBack", { item = getName(event) })
end)

NativeShelf.AddEventHandler("buy", function(event)
    say("buy", { item = getName(event), price = ("%.2f"):format(event.price) })
end)

NativeShelf.AddEventHandler("take", function(event)
    say("take", { item = getName(event) })
end)

NativeShelf.AddEventHandler("steal", function(event)
    say("steal", { item = getName(event) })
end)

--- Flips one of /shelf's toggles and sets the goods' keys again.
---@param key string The toggle: "sale", "lock" or "ammo".
local function toggle(key)
    state[key] = not state[key]
    stock()
    say(key, { on = tostring(state[key]) })
end

RegisterCommand("shelf", function(_, arguments)
    local action = arguments[1]
    if action == nil then
        stockShelves()
        stock()
        NativeShelf.SetMode("buy")
        say("stocked")
    elseif action == "steal" then
        NativeShelf.SetMode("steal")
        say("mode", { mode = "steal" })
    elseif action == "take" then
        NativeShelf.SetMode(nil)
        say("mode", { mode = "take" })
    elseif action == "sale" or action == "lock" or action == "ammo" then
        toggle(action)
    elseif action == "off" then
        NativeShelf.ClearItems()
        NativeShelf.SetMode(nil)
        state = { sale = false, lock = false, ammo = false }
        say("off")
    else
        print("[ExampleShelf] " .. Text.Translate("usage"))
    end
end, false)
