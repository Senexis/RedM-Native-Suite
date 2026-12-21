-- The tithing panel the game shows by a camp's tithing box, at the top right: a
-- line of text with the camp's supplies as colored icons, the camp's funds and
-- the player's cash. Its fields live under the Tithing datastore, and the HUD
-- context in Config.hudContext shows it. One panel shows at a time: the latest
-- Show replaces the one on screen, whoever showed it

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Screens <const> = NativeLib.Screens
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Config <const> = NativeTithing.Config

---@class Panel
---@field current table? The panel on screen: id, owner and its values.
---@field serial integer The last id given to a panel.
---@field context boolean Whether the panel's HUD context is enabled.
local Panel = {
    current = nil,
    serial = 0,
    context = false,
}
NativeTithing.Panel = Panel

local ROOT <const> = "Tithing"

-- The supplies in the order the game's camps write their icons, with each one's
-- icon
local SUPPLIES <const> = { "health", "ammo", "food" }
local SUPPLY_ICONS <const> = {
    health = "~BLIP_SUPPLY_ICON_HEALTH~",
    ammo = "~BLIP_SUPPLY_ICON_AMMO~",
    food = "~BLIP_SUPPLY_ICON_FOOD~",
}

-- The keys a panel takes
local KEYS <const> = {
    text = true,
    supplies = true,
    campFunds = true,
    playerCash = true,
    campFundsSign = true,
    playerCashSign = true,
}

-- The sign hud/money_value shows before an amount when its sign field is unset
local DEFAULT_SIGN <const> = "$"

-- The sign keys, with the money row each one writes
local SIGNS <const> = { campFundsSign = "CampFunds", playerCashSign = "PlayerCash" }

-- The color an icon given as true shows in
local DEFAULT_COLOR <const> = "COLOR_WHITE"

--- Builds the panel's top line: the text, then an icon for each supply shown, in
--- its color.
---@param values table The panel's values.
---@return string line
function Panel.GetLine(values)
    local parts = {}
    if values.text ~= nil then
        parts[#parts + 1] = Text.ToString(values.text)
    end

    local icons = {}
    for _, supply in ipairs(SUPPLIES) do
        local color = values.supplies[supply]
        if color then
            icons[#icons + 1] = "~" .. color .. "~" .. SUPPLY_ICONS[supply]
        end
    end

    if #icons > 0 then
        parts[#parts + 1] = table.concat(icons)
    end

    return table.concat(parts, " ")
end

--- Writes the panel's fields. Fields that hold what they held already write
--- nothing.
---@param values table The panel's values.
local function render(values)
    Bind.Set(ROOT .. ".Supplies", "raw", Panel.GetLine(values))

    for _, money in ipairs({
        { "CampFunds", values.campFunds, values.campFundsSign },
        { "PlayerCash", values.playerCash, values.playerCashSign },
    }) do
        local dollars, cents = Format.SplitMoney(money[2])
        Bind.Set(ROOT .. "." .. money[1] .. ".dollars", "int", dollars)
        Bind.Set(ROOT .. "." .. money[1] .. ".cents", "int", cents)
        Bind.Set(ROOT .. "." .. money[1] .. ".sign", "raw", Text.ToString(money[3]))
    end
end

--- Reads an amount of money, warning and using 0 for anything but a number of 0 or
--- more.
---@param owner string The resource the panel is for.
---@param key string The key, for the warning.
---@param value any The amount, or false for 0.
---@return number dollars
local function readMoney(owner, key, value)
    if value == false then return 0 end
    if type(value) == "number" and value >= 0 and value == value then return value end

    Util.Warn("A tithing panel's amount must be a number of dollars, 0 or more, so it shows $0.00:", {
        { "Resource", owner },
        { "Key", key },
        { "Value", tostring(value) },
    })
    return 0
end

--- Reads the sign before an amount, warning and keeping the old one for anything
--- but a text; false gives the game's $ back.
---@param owner string The resource the panel is for.
---@param key string The key, for the warning.
---@param value any The sign.
---@param old any The sign shown.
---@return any sign
local function readSign(owner, key, value, old)
    if value == false then return DEFAULT_SIGN end
    if Text.IsText(value) then return value end

    Util.Warn("A tithing panel's sign must be a string, a number or a text value, so it stays as it was:", {
        { "Resource", owner },
        { "Key", key },
        { "Value", tostring(value) },
    })
    return old
end

--- Merges one supply icon: a color name shows it in that color, true in white,
--- false hides it. Anything else leaves it as it was, with a warning.
---@param owner string The resource the panel is for.
---@param target table The panel's icon colors.
---@param supply string The supply.
---@param color any The color given.
local function mergeSupply(owner, target, supply, color)
    if color == false then
        target[supply] = nil
    elseif color == true then
        target[supply] = DEFAULT_COLOR
    elseif type(color) == "string" and color:match("^COLOR_[%w_]+$") then
        target[supply] = color
    else
        Util.Warn('A tithing panel\'s supply must be a color name such as "COLOR_RED", true or false, so it stays as it was:', {
            { "Resource", owner },
            { "Supply", supply },
            { "Color", tostring(color) },
        })
    end
end

--- Merges supply icons: a color name (such as "COLOR_RED") shows the icon in it,
--- true in white, false hides it.
---@param owner string The resource the panel is for.
---@param target table The panel's icon colors.
---@param patch any The supplies given, or false to hide every icon.
local function mergeSupplies(owner, target, patch)
    if patch == false then
        for supply in pairs(target) do
            target[supply] = nil
        end

        return
    end

    if type(patch) ~= "table" then
        Util.Warn("A tithing panel's supplies must be a table of colors, so they stay as they were:", {
            { "Resource", owner },
            { "Supplies", tostring(patch) },
        })
        return
    end

    for supply, color in pairs(patch) do
        if not SUPPLY_ICONS[supply] then
            Util.DebugWarn(owner, "A tithing panel's supply isn't one the game has, so it is left out:", {
                { "Supply", tostring(supply) },
                { "Supplies", "health, ammo, food" },
            })
        else
            mergeSupply(owner, target, supply, color)
        end
    end
end

--- Merges the panel's text: false clears it, a text replaces it, anything else
--- leaves it as it was, with a warning.
---@param owner string The resource the panel is for.
---@param values table The panel's values.
---@param text any The text given.
local function mergeText(owner, values, text)
    if text == false then
        values.text = nil
    elseif Text.IsText(text) then
        values.text = text
    else
        Util.Warn("A tithing panel's text must be a string, a number or a text value, so it stays as it was:", {
            { "Resource", owner },
            { "Text", tostring(text) },
        })
    end
end

--- Merges keys into a panel's values: keys left out stay, false clears one.
---@param panel table The panel.
---@param patch table The keys to change.
local function merge(panel, patch)
    local values = panel.values
    for key in pairs(patch) do
        if not KEYS[key] then
            Util.DebugWarn(panel.owner, "A tithing panel's key isn't one it takes, so it does nothing:", {
                { "Key", tostring(key) },
                { "Keys", "text, supplies, campFunds, playerCash, campFundsSign, playerCashSign" },
            })
        end
    end

    if patch.text ~= nil then
        mergeText(panel.owner, values, patch.text)
    end

    if patch.supplies ~= nil then
        mergeSupplies(panel.owner, values.supplies, patch.supplies)
    end

    if patch.campFunds ~= nil then
        values.campFunds = readMoney(panel.owner, "campFunds", patch.campFunds)
    end

    if patch.playerCash ~= nil then
        values.playerCash = readMoney(panel.owner, "playerCash", patch.playerCash)
    end

    for key in pairs(SIGNS) do
        if patch[key] ~= nil then
            values[key] = readSign(panel.owner, key, patch[key], values[key])
        end
    end
end

--- Shows a new panel, replacing the one on screen.
---@param owner string The resource showing it.
---@param definition table The panel's keys: text, supplies, campFunds, playerCash,
--- campFundsSign, playerCashSign.
---@return integer id The panel's id.
function Panel.Show(owner, definition)
    local previous = Panel.current
    Panel.serial = Panel.serial + 1
    local panel = {
        id = Panel.serial,
        owner = owner,
        values = {
            supplies = {},
            campFunds = 0,
            playerCash = 0,
            campFundsSign = DEFAULT_SIGN,
            playerCashSign = DEFAULT_SIGN,
        },
    }

    merge(panel, definition)
    Panel.current = panel

    if previous and previous.owner ~= owner then
        TriggerEvent(NativeTithing.NAME .. ":replaced", previous.owner, owner)
    end

    render(panel.values)
    Screens.SetHudContext(Panel, Config.hudContext, true)
    TriggerEvent(NativeTithing.NAME .. ":shown", owner)
    return panel.id
end

--- Gets the panel on screen when it has an id.
---@param id integer The panel's id.
---@return table? panel Nil when that panel was hidden or replaced.
function Panel.Get(id)
    local panel = Panel.current
    if panel and panel.id == id then return panel end
    return nil
end

--- Gets one key of a panel as it shows: text, supplies (a copy), campFunds,
--- playerCash, campFundsSign or playerCashSign.
---@param id integer The panel's id.
---@param key string The key.
---@return any value Nil when that panel was hidden or replaced, or for an unknown
--- key.
function Panel.GetKey(id, key)
    local panel = Panel.Get(id)
    if not panel or not KEYS[key] then return nil end

    local value = panel.values[key]
    if key == "supplies" then
        local copy = {}
        for supply, color in pairs(value) do
            copy[supply] = color
        end

        return copy
    end

    return value
end

--- Merges keys into the panel on screen and writes what changed.
---@param id integer The panel's id.
---@param patch table The keys to change.
---@return boolean ok False when that panel was hidden or replaced.
function Panel.Update(id, patch)
    local panel = Panel.Get(id)
    if not panel then return false end

    merge(panel, patch)
    render(panel.values)
    return true
end

--- Hides the panel on screen. Its fields keep their values, as the game's own panel
--- keeps them.
---@param id integer? The panel's id; nil hides whatever panel is on screen.
---@return boolean ok False when that panel was already hidden or replaced.
function Panel.Hide(id)
    local panel = Panel.current
    if not panel or (id ~= nil and panel.id ~= id) then return false end

    Panel.current = nil
    Screens.SetHudContext(Panel, Config.hudContext, false)
    TriggerEvent(NativeTithing.NAME .. ":hidden", panel.owner)
    return true
end

--- Hides the panel on screen when a resource owns it.
---@param owner string The resource's name.
---@return boolean ok False when that resource has no panel on screen.
function Panel.HideOwnedBy(owner)
    local panel = Panel.current
    if not panel or panel.owner ~= owner then return false end
    return Panel.Hide(panel.id)
end

--- Takes the panel off screen and removes its fields, when this resource stops.
function Panel.Release()
    Panel.current = nil
    Screens.SetHudContext(Panel, Config.hudContext, false)
    Bind.Remove(ROOT)
end
