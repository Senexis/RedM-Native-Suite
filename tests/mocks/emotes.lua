-- Mocks of what the game's emote wheel and kit emotes need: the wheel's texts,
-- the kit emotes' text labels, emotes played, which kit emotes the game equips,
-- the inventory taking every item, the client's json, and the guns in the
-- player's hands with the gun spinning natives

local Emotes = {}

-- The game's texts the wheel shows, and the text labels the kit emotes have
local TEXTS <const> = {
    ENTRY_COUNTER = "~1~ of ~2~",
    QUICK_INFO_NO_EMOTES_IN_ANY = "No Emotes in any slot",
    QUICK_INFO_NO_EMOTE_IN_SLOT = "No Emotes in slot",
    QUICK_INFO_FOCUS_AN_EMOTE = "Focus an Emote",
    KIT_EMOTE_GREET_HAT_TIP_1 = "Tip Hat",
    KIT_EMOTE_GREET_HAT_TIP_1_DESC = "Tip your hat.",
    KIT_EMOTE_ACTION_POINT_1 = "Point",
    KIT_EMOTE_ACTION_POINT_1_DESCRIPTION = "Point at something.",
}

-- The natives the code calls through Citizen.InvokeNative
local CAN_EQUIP_EMOTE <const> = 0xE1D356F5A66D0FFA
local INVENTORY_ADD_ITEM <const> = 0xCB5D11F9508A928D
local GET_CAN_TWIRL_WEAPON <const> = 0x6554ECCE226F2A2A
local GET_WEAPON_ATTACH_POINT <const> = 0xCAD4FE9398820D24
local GET_TWIRL_HASH <const> = 0xF4601C1203B1A78D
local EQUIP_SPIN_KIT <const> = 0xCBCFFF805F1B4596
local SET_SPIN_TRICK <const> = 0x01F661BB9C71B465

--- Encodes a flat object of strings, or a list of integers, as the client's json.
---@param value table
---@return string
local function encode(value)
    if value[1] ~= nil then
        local items = {}
        for index, item in ipairs(value) do
            items[index] = tostring(item)
        end

        return "[" .. table.concat(items, ",") .. "]"
    end

    local parts = {}
    for key, item in pairs(value) do
        parts[#parts + 1] = ("%q:%q"):format(key, item)
    end

    table.sort(parts)
    return "{" .. table.concat(parts, ",") .. "}"
end

--- Decodes what encode wrote.
---@param text string
---@return table
local function decode(text)
    local value = {}
    if text:sub(1, 1) == "[" then
        for item in text:gmatch("%-?%d+") do
            value[#value + 1] = math.tointeger(tonumber(item))
        end

        return value
    end

    for key, item in text:gmatch('"([^"]*)":"([^"]*)"') do
        value[key] = item
    end

    return value
end

--- Installs the emote mocks into the mock's globals. The game table it returns
--- keeps what they were given and takes how the game answers.
---@param Mock table The mock, with tests/mocks/lib.lua installed.
---@return table game { plays, unequippable, weapons, twirlable, rightAttach,
--- spinKits, spinTricks }: plays { emoteType, mode, emote, secondary,
--- canBreakOut }, unequippable kit emotes by unsigned hash, weapons by attach
--- point, twirlable weapons by hash, spinKits in order and spinTricks by slot.
function Emotes.Install(Mock)
    local globals = Mock.globals
    local u32 = Mock.u32
    local game = {
        plays = {},
        unequippable = {},
        weapons = {},
        twirlable = {},
        rightAttach = 0,
        spinKits = {},
        spinTricks = {},
    }

    for key, text in pairs(TEXTS) do
        globals.AddTextEntry(key, text)
    end

    -- Every kit emote has a name, but only those in TEXTS a description
    globals.DoesTextLabelExist = function(key)
        if TEXTS[key] then return true end
        return key:match("^KIT_EMOTE_") ~= nil and not key:find("UNKNOWN", 1, true) and not key:find("_DESC", 1, true)
    end

    globals.TaskPlayEmoteWithHash = function(_, emoteType, mode, emote, secondary, canBreakOut)
        game.plays[#game.plays + 1] = {
            emoteType = emoteType,
            mode = mode,
            emote = u32(emote),
            secondary = secondary,
            canBreakOut = canBreakOut,
        }
    end

    globals.TaskStartScenarioInPlaceHash = function() end
    globals.DoesEntityExist = function()
        return true
    end

    globals.IsDisabledControlJustPressed = function()
        return false
    end

    globals.json = { encode = encode, decode = decode }

    globals.GetCurrentPedWeapon = function(_, _, hand)
        local weapon = game.weapons[hand]
        return weapon ~= nil, weapon or 0
    end

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local arguments = { ... }
        if nativeHash == CAN_EQUIP_EMOTE then
            return game.unequippable[arguments[1]] and 0 or 1
        elseif nativeHash == INVENTORY_ADD_ITEM then
            invoke(nativeHash, ...)
            return 1
        elseif nativeHash == GET_CAN_TWIRL_WEAPON then
            return game.twirlable[arguments[1]] and 1 or 0
        elseif nativeHash == GET_WEAPON_ATTACH_POINT then
            return game.rightAttach
        elseif nativeHash == GET_TWIRL_HASH then
            -- A made up spin hash: the kit plus the trick
            return arguments[1] + arguments[2]
        elseif nativeHash == EQUIP_SPIN_KIT then
            game.spinKits[#game.spinKits + 1] = arguments[2]
            return 0
        elseif nativeHash == SET_SPIN_TRICK then
            game.spinTricks[arguments[2]] = arguments[3]
            return 0
        end

        return invoke(nativeHash, ...)
    end

    return game
end

return Emotes
