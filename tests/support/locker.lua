-- Fakes the game's side of the weapon locker for the tests of native-locker and
-- example-locker: the weapon natives, holstering, the ticker and help text, the
-- locker's texts, its UI events and readers of its rows

local Locker = {}

-- The locker's page and UI event channel
Locker.PAGE = "weapon_locker.weapons_page"
Locker.CHANNEL = "WEAPON_LOCKER_MENU"

-- The sample weapons: kind and category, as the game's weapon natives answer
local WEAPONS <const> = {
    WEAPON_REVOLVER_CATTLEMAN = { "oneHanded", "revolver" },
    WEAPON_REVOLVER_SCHOFIELD = { "oneHanded", "revolver" },
    WEAPON_PISTOL_VOLCANIC = { "oneHanded", "pistol" },
    WEAPON_REPEATER_CARBINE = { "twoHanded", "repeater" },
    WEAPON_RIFLE_SPRINGFIELD = { "twoHanded", "rifle" },
    WEAPON_RIFLE_VARMINT = { "twoHanded", "rifle" },
    WEAPON_SHOTGUN_PUMP = { "twoHanded", "shotgun" },
    WEAPON_SHOTGUN_DOUBLEBARREL = { "twoHanded", "shotgun" },
    WEAPON_REVOLVER_DOUBLEACTION = { "oneHanded", "revolver" },
    WEAPON_BOW = { "bow", "bow" },
    WEAPON_BOW_IMPROVED = { "bow", "bow" },
    WEAPON_MELEE_KNIFE = { "melee", "melee" },
}

-- The game's texts the locker reads
local TEXTS <const> = {
    WL_HEADER = "Weapon Locker",
    WL_FILTER_ALL = "All",
    WL_FILTER_LOCKER = "Locker",
    WL_FILTER_HORSE = "Horse",
    WL_FILTER_EQUIPPED = "Equipped",
    WL_NUMBER_STORED_IN_WL = "~1~ stored in Weapon Locker",
    WL_FOOTER_ALWAYS_SIDEARMS = "You always need a Sidearm equipped",
    WL_STORE_IN_LOCKER = "Store in Locker",
    WL_NUMBER_STOWED_ON_HORSE = "~1~ stowed on your horse",
}

--- Installs the game's side into the mock's globals.
---@param Mock table The mock.
---@return table game { holstered, helps, tickers, tickerSizes }: the
--- holster calls, the help texts posted, and each ticker's display struct
--- with its structs' sizes { data, display }.
function Locker.InstallGame(Mock)
    local globals = Mock.globals
    local u32 = Mock.u32
    local game = { holstered = 0, helps = 0, tickers = {}, tickerSizes = {} }

    local byHash = {}
    for name, info in pairs(WEAPONS) do
        byHash[u32(Mock.joaat(name))] = info
    end

    --- Gets what the game knows of a weapon hash.
    ---@param weapon integer
    ---@return table?
    local function info(weapon)
        return byHash[u32(weapon)]
    end

    globals.IsWeaponValid = function(weapon)
        return info(weapon) ~= nil
    end
    globals.IsWeaponBow = function(weapon)
        local known = info(weapon)
        return known ~= nil and known[1] == "bow"
    end
    globals.IsWeaponAGun = function(weapon)
        local known = info(weapon)
        return known ~= nil and (known[1] == "oneHanded" or known[1] == "twoHanded")
    end
    globals.IsWeaponTwoHanded = function(weapon)
        local known = info(weapon)
        return known ~= nil and known[1] == "twoHanded"
    end
    globals.IsWeaponOneHanded = function(weapon)
        local known = info(weapon)
        return known ~= nil and known[1] == "oneHanded"
    end
    for native, category in pairs({
        IsWeaponPistol = "pistol",
        IsWeaponRevolver = "revolver",
        IsWeaponShotgun = "shotgun",
        IsWeaponRepeater = "repeater",
        IsWeaponRifle = "rifle",
    }) do
        globals[native] = function(weapon)
            local known = info(weapon)
            return known ~= nil and known[2] == category
        end
    end

    globals.HolsterPedWeapons = function()
        game.holstered = game.holstered + 1
    end

    -- The ticker's structs' sizes matter: the game crashes on structs smaller
    -- than its own calls use
    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(hash, ...)
        if hash == 0x049D5C615BD38BAD then -- _UI_FEED_POST_HELP_TEXT
            game.helps = game.helps + 1
        end

        if hash == 0xB2920B9760F0F36B then -- _UI_FEED_POST_FEED_TICKER
            local data, display = ...
            game.tickers[#game.tickers + 1] = display
            game.tickerSizes[#game.tickerSizes + 1] = { data:len(), display:len() }
            return 1
        end

        return invoke(hash, ...)
    end

    for key, text in pairs(TEXTS) do
        globals.AddTextEntry(key, text)
    end

    return game
end

--- Reads a row's field.
---@param Mock table The mock.
---@param index integer
---@param field string
---@return any
function Locker.ReadRow(Mock, index, field)
    return Mock.get(("%s.entries.Entry_%d.%s"):format(Locker.PAGE, index, field))
end

--- Counts the list's rows.
---@param Mock table The mock.
---@return integer
function Locker.CountRows(Mock)
    return #Mock.get(Locker.PAGE .. ".weapon_list").items
end

--- Finds the row whose text is a label.
---@param Mock table The mock.
---@param label string
---@return integer? index
function Locker.FindRow(Mock, label)
    for index = 1, Locker.CountRows(Mock) do
        if Locker.ReadRow(Mock, index, "dynamic_list_item_raw_text_entry") == label then
            return index
        end
    end
end

--- Checks whether a hash field holds a name's hash, written by name or hash.
---@param Mock table The mock.
---@param value any
---@param name string
---@return boolean
function Locker.IsHash(Mock, value, name)
    local expected = Mock.u32(Mock.joaat(name))
    if type(value) == "string" then return Mock.u32(Mock.joaat(value)) == expected end
    return type(value) == "number" and Mock.u32(value) == expected
end

--- Uses a row's prompt, as the UI sends it, and runs three frames.
---@param Mock table The mock.
---@param index integer
---@param prompt string The prompt's hash name.
function Locker.UsePrompt(Mock, index, prompt)
    Mock.PostUiEvent(Locker.CHANNEL, {
        event = "ITEM_SELECTED",
        hash = prompt,
        datastore = Mock.get(("%s.entries.Entry_%d"):format(Locker.PAGE, index)).id,
    })
    Mock.ticks(3)
end

--- Focuses a row, as the UI tells it, and runs two frames.
---@param Mock table The mock.
---@param index integer
function Locker.Focus(Mock, index)
    Mock.PostUiEvent(Locker.CHANNEL, {
        event = "ITEM_FOCUSED",
        datastore = Mock.get(("%s.entries.Entry_%d"):format(Locker.PAGE, index)).id,
    })
    Mock.ticks(2)
end

return Locker
