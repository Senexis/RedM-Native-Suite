-- The native-lib resource's own client script: what must be one per player for the
-- whole suite. It keeps the player's language and units picks and every resource's
-- player settings in this resource's storage (KVP), so a pick made in one
-- resource's menu holds in all of them, and it keeps which resources turned the
-- suite's UIs off and which hide the game's wallet. Each copy of the library asks
-- here once through an export and then hears the native-lib:* events, so no frame
-- ever calls an export

-- Where each pick is kept
local LANGUAGE_KVP <const> = "language"
local UNITS_KVP <const> = "units_%s"
local SETTING_KVP <const> = "setting_%s_%s"

-- The units settings a pick can be made for
local UNITS <const> = { measurements = true, weight = true, temperature = true, clock = true }

-- The HUD context that hides the game's cash, gold and token display
local WALLET_CONTEXT <const> = `HUD_CTX_IN_GUARMA_AND_BROKE`

-- The resources that hide the wallet, by name
local walletHiddenBy = {}

-- Whether this resource added the wallet's HUD context
local walletContextAdded = false

-- The text each resource that turned the suite's UIs off gave as its reason (false
-- for none), by resource
local disabled = {}

-- ===================================================================
-- Language
-- ===================================================================

--- Gets the language the player picked for every resource, if any.
---@return string? language A language code, such as "fr"; nil to follow the
--- game's.
local function getLanguagePick()
    local saved = GetResourceKvpString(LANGUAGE_KVP)
    if type(saved) ~= "string" or saved == "" then return nil end
    return saved
end

--- Picks the language every resource reads its texts in, and tells every resource.
---@param language string? A language code; nil goes back to the game's.
local function setLanguagePick(language)
    if type(language) == "string" and language ~= "" then
        SetResourceKvp(LANGUAGE_KVP, language)
    else
        DeleteResourceKvp(LANGUAGE_KVP)
        language = nil
    end

    TriggerEvent("native-lib:languageChanged", language)
end

exports("GetLanguagePick", getLanguagePick)
exports("SetLanguagePick", setLanguagePick)

-- ===================================================================
-- Units
-- ===================================================================

--- Gets what the player picked for a units setting, if anything.
---@param setting string "measurements", "weight", "temperature" or "clock".
---@return boolean? metric Nil when the player picked nothing.
local function getUnitsPick(setting)
    if not UNITS[setting] then return nil end

    local saved = GetResourceKvpString(UNITS_KVP:format(setting))
    if saved == "1" then return true end
    if saved == "0" then return false end
    return nil
end

--- Picks a units setting for the player, and tells every resource.
---@param setting string "measurements", "weight", "temperature" or "clock".
---@param metric boolean? True for metric or the 24-hour clock, false for imperial
--- or the 12-hour clock, nil to follow the server's or the game's.
local function setUnitsPick(setting, metric)
    if not UNITS[setting] then return end

    local key = UNITS_KVP:format(setting)
    if type(metric) == "boolean" then
        SetResourceKvp(key, metric and "1" or "0")
    else
        DeleteResourceKvp(key)
        metric = nil
    end

    TriggerEvent("native-lib:unitsChanged", setting, metric)
end

exports("GetUnitsPick", getUnitsPick)
exports("SetUnitsPick", setUnitsPick)

-- ===================================================================
-- Player Settings
-- ===================================================================

--- Gets a player setting of a resource.
---@param resource string The resource whose setting it is.
---@param name string The setting's name.
---@return any value A string, number or boolean; nil when the player picked
--- nothing.
local function getSetting(resource, name)
    local saved = GetResourceKvpString(SETTING_KVP:format(resource, name))
    if type(saved) ~= "string" then return nil end

    local ok, value = pcall(json.decode, saved)
    if not ok then return nil end
    return value
end

--- Sets a player setting of a resource, and tells every resource.
---@param resource string The resource whose setting it is.
---@param name string The setting's name.
---@param value any A string, number or boolean; nil forgets the pick.
local function setSetting(resource, name, value)
    local key = SETTING_KVP:format(resource, name)
    local kind = type(value)
    if kind == "string" or kind == "number" or kind == "boolean" then
        SetResourceKvp(key, json.encode(value))
    else
        DeleteResourceKvp(key)
        value = nil
    end

    TriggerEvent("native-lib:settingChanged", resource, name, value)
end

exports("GetSetting", getSetting)
exports("SetSetting", setSetting)

-- ===================================================================
-- Turning the Suite's UIs Off
-- ===================================================================

--- Tells every resource which resources turned the suite's UIs off.
local function sendDisabled()
    TriggerEvent("native-lib:interruptsChanged", disabled)
end

--- Gets who turns the UIs off or on: the resource a suite resource calls for (as
--- the shop's export does for the resource that called it), else the calling
--- resource.
---@param owner string? The resource the call is made for.
---@return string owner
local function getOwner(owner)
    if type(owner) == "string" and owner ~= "" then return owner end
    return GetInvokingResource() or GetCurrentResourceName()
end

exports("DisableInterrupts", function(text, owner)
    owner = getOwner(owner)
    if text == nil then
        text = false
    end

    disabled[owner] = text
    sendDisabled()
end)

exports("EnableInterrupts", function(owner)
    owner = getOwner(owner)
    if disabled[owner] == nil then return end

    disabled[owner] = nil
    sendDisabled()
end)

exports("GetDisabledInterrupts", function()
    return disabled
end)

-- ===================================================================
-- Hiding the Wallet
-- ===================================================================

--- Adds the wallet's HUD context while any resource hides the wallet, and removes
--- it once none does.
local function updateWallet()
    local hidden = next(walletHiddenBy) ~= nil
    if hidden == walletContextAdded then return end

    if hidden then
        EnableHudContext(WALLET_CONTEXT)
    else
        DisableHudContext(WALLET_CONTEXT)
    end

    walletContextAdded = hidden
end

exports("SetWalletHidden", function(hidden, owner)
    owner = getOwner(owner)
    walletHiddenBy[owner] = hidden == true or nil
    updateWallet()
end)

exports("IsWalletHidden", function()
    return walletContextAdded
end)

AddEventHandler("onResourceStop", function(name)
    -- The wallet shows again when this resource stops
    if name == GetCurrentResourceName() then
        walletHiddenBy = {}
        updateWallet()
        return
    end

    -- Drop the wallet hide of a resource that stopped
    if walletHiddenBy[name] then
        walletHiddenBy[name] = nil
        updateWallet()
    end

    -- Drop the UI shutdown of a resource that stopped
    if disabled[name] ~= nil then
        disabled[name] = nil
        sendDisabled()
    end
end)
