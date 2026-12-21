-- Native Tithing API, loaded in any resource with:
--     client_script "@native-tithing/client/api.lua"
-- It defines the global NativeTithing in that resource; every call goes to the
-- running native-tithing resource through its exports

if NativeTithing and NativeTithing.__api then return end

-- The core resource we talk to
local CORE <const> = "native-tithing"

NativeTithing = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeTithing] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeTithing",
    namespace = NativeTithing,
})
local getCore <const> = helpers.GetCore
local lowerFirstLetter <const> = ApiHelpers.LowerFirstLetter

--- Clears a key when it is the value in a patch, as in
--- `panel:Update({ text = NativeTithing.unset })`. A nil leaves the key as it is.
NativeTithing.unset = { __nativeTithingUnset = true }

---@class TithingPanel
---@field id integer The panel's id in the core.
local TithingPanel = {}

--- Makes Set<Key> and Get<Key> methods on the fly. Named methods win.
---@param _ table The handle.
---@param key any The method's name.
---@return any method
local function index(_, key)
    local method = TithingPanel[key]
    if method then return method end
    if type(key) ~= "string" then return nil end

    -- Make Set<Key>(value) as Set("<key>", value), and Get<Key>() as Get("<key>")
    local name = key:match("^Set(%u.*)$")
    if name then
        return function(handle, value)
            return handle:Set(lowerFirstLetter(name), value)
        end
    end

    name = key:match("^Get(%u.*)$")
    if name then
        return function(handle)
            return handle:Get(lowerFirstLetter(name))
        end
    end
end

local PANEL_META <const> = { __index = index }

--- Marks a text the game already has, by its text key, for the panel's text.
---@param key string The game's text key.
---@return table text A game text.
function NativeTithing.GetGameText(key)
    return { __nativeGameText = key }
end

--- Shows the tithing panel, replacing the one on screen (this resource's or
--- another's).
---@param definition table? text, supplies, campFunds, playerCash, campFundsSign
--- and playerCashSign; keys left out show their defaults.
---@return TithingPanel? panel Nil when it can't show (the definition isn't a
--- table, or the core isn't running).
function NativeTithing.Show(definition)
    local id = getCore():Show(definition or {})
    if not id then return nil end

    return setmetatable({ id = id }, PANEL_META)
end

--- Hides the panel this resource showed. Another resource's panel stays.
---@return boolean hidden False when this resource has no panel on screen.
function NativeTithing.Hide()
    return getCore():Hide(nil)
end

--- Checks whether any tithing panel is on screen.
---@return boolean shown Whether any panel is on screen.
function NativeTithing.IsShown()
    return getCore():IsShown(nil)
end

--- Merges keys into the panel: keys left out stay, NativeTithing.unset or false
--- clears one.
---@param keys table Any of text, supplies, campFunds, playerCash, campFundsSign,
--- playerCashSign.
---@return boolean ok False when this panel was hidden or replaced.
function TithingPanel:Update(keys)
    local sent = {}
    for key, value in pairs(type(keys) == "table" and keys or {}) do
        if value == NativeTithing.unset then
            value = false
        end

        sent[key] = value
    end

    return getCore():Update(self.id, sent)
end

--- Sets one key of the panel (text, supplies, campFunds, playerCash,
--- campFundsSign, playerCashSign), or several from a table. Nil clears the key.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when this panel was hidden or replaced.
function TithingPanel:Set(key, value)
    if type(key) == "table" then return self:Update(key) end
    if value == nil then
        value = false
    end

    return self:Update({ [key] = value })
end

--- Gets one key of the panel as it shows. Same as `panel:Get<Key>()`, such as
--- `panel:GetCampFunds()`.
---@param key string text, supplies, campFunds, playerCash, campFundsSign or
--- playerCashSign.
---@return any value Nil when this panel was hidden or replaced.
function TithingPanel:Get(key)
    return getCore():GetKey(self.id, key)
end

--- Hides the panel.
---@return boolean ok False when it was already hidden or replaced.
function TithingPanel:Hide()
    return getCore():Hide(self.id)
end

--- Checks whether this panel is the one on screen.
---@return boolean shown
function TithingPanel:IsShown()
    return getCore():IsShown(self.id)
end
