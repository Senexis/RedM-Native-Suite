-- The tithing example: /tithing shows the game's tithing panel with a sample camp,
-- and its subcommands donate, set the supplies, the text and the amounts' sign, or
-- mark a tithing box spot. The camp keeps its supplies as levels, and the example
-- colors each icon by its level as the game's camps do: the panel only shows the
-- colors it is given. Only the public API is used: NativeTithing from
-- @native-tithing/client/api.lua and the library's Text and Format for this
-- resource's own texts

local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format

-- How near the tithing box spot the panel shows, and how often the spot checks
local BOX_RANGE_M <const> = 3.0
local BOX_CHECK_MS <const> = 250

-- The levels at which a supply's icon changes color, as the game's camps color
-- them: up to low is red, up to medium is white, and above it yellow
local SUPPLY_LEVELS <const> = { low = 30, medium = 75 }

-- The sample camp: what the panel shows, kept here so donations add up
local camp = {
    text = Text.Translate("supplies"),
    supplies = { health = 20, ammo = 60, food = 90 },
    campFunds = 1680,
    playerCash = 50.27,
    sign = false,
}

-- The panel on screen, and the tithing box spot while there is one
local panel = nil
local box = nil

--- Gets the color of a supply's icon for its level, as the game's camps pick it.
---@param level number|false The supply's level, 0-100, or false for no icon.
---@return string|false color
local function getSupplyColor(level)
    if not level then return false end
    if level <= SUPPLY_LEVELS.low then return "COLOR_RED" end
    if level <= SUPPLY_LEVELS.medium then return "COLOR_WHITE" end
    return "COLOR_YELLOW"
end

--- Gets the sample camp as the panel's keys.
---@return table keys
local function getKeys()
    return {
        text = camp.text,
        supplies = {
            health = getSupplyColor(camp.supplies.health or false),
            ammo = getSupplyColor(camp.supplies.ammo or false),
            food = getSupplyColor(camp.supplies.food or false),
        },
        campFunds = camp.campFunds,
        playerCash = camp.playerCash,
        campFundsSign = camp.sign,
        playerCashSign = camp.sign,
    }
end

--- Shows the sample camp's panel, or writes the camp to the one on screen.
local function showPanel()
    if panel and panel:IsShown() then
        panel:Update(getKeys())
        return
    end

    panel = NativeTithing.Show(getKeys())
end

--- Hides the panel.
local function hidePanel()
    if panel then
        panel:Hide()
        panel = nil
    end
end

--- Reads a supply level from a command argument: a number, or "-" for no icon.
---@param text string? The argument.
---@return number|false|nil level Nil when the argument is missing or not a level.
local function readLevel(text)
    if text == "-" then return false end
    return tonumber(text)
end

--- Moves cash into the camp's funds.
---@param amount number? The amount in dollars.
local function donate(amount)
    if not amount or amount <= 0 then
        print("/tithing donate <dollars>")
        return
    end

    local values = { amount = Format.Money(amount) }
    if amount > camp.playerCash + 0.001 then
        print(Text.ToString(Text.Translate("tooPoor", values)))
        return
    end

    camp.playerCash = camp.playerCash - amount
    camp.campFunds = camp.campFunds + amount
    showPanel()
    print(Text.ToString(Text.Translate("donated", values)))
end

--- Marks the player's spot as a tithing box, or removes the one there is: the panel
--- shows only within BOX_RANGE_M of it, as the game shows its own by a camp's box.
local function toggleBox()
    if box then
        box = nil
        hidePanel()
        print(Text.ToString(Text.Translate("boxRemoved")))
        return
    end

    box = GetEntityCoords(PlayerPedId())
    print(Text.ToString(Text.Translate("boxPlaced")))

    local spot = box
    CreateThread(function()
        while box == spot do
            local near = #(GetEntityCoords(PlayerPedId()) - spot) <= BOX_RANGE_M
            if near and not (panel and panel:IsShown()) then
                showPanel()
            elseif not near and panel then
                hidePanel()
            end

            Wait(BOX_CHECK_MS)
        end
    end)
end

RegisterCommand("tithing", function(_, arguments)
    local command = arguments[1]
    if command == nil then
        showPanel()
    elseif command == "donate" then
        donate(tonumber(arguments[2]))
    elseif command == "supplies" then
        camp.supplies = {
            health = readLevel(arguments[2]),
            ammo = readLevel(arguments[3]),
            food = readLevel(arguments[4]),
        }
        showPanel()
    elseif command == "text" then
        camp.text = #arguments > 1 and table.concat(arguments, " ", 2) or false
        showPanel()
    elseif command == "sign" then
        camp.sign = arguments[2] or false
        showPanel()
    elseif command == "box" then
        toggleBox()
    elseif command == "off" then
        box = nil
        hidePanel()
    else
        print("/tithing [donate <dollars> | supplies <health> <ammo> <food> | text <words> | sign [sign] | box | off]")
    end
end, false)
