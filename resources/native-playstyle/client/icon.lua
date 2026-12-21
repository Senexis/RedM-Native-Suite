-- The passive icon: the shield at the bottom left, next to the minimap. The game's
-- HUD binds it to the top-level datastore container PassiveIcon: isVisible shows
-- it, and setState picks its style, which also makes it pulse while pending. Each
-- binding is a key of the icon: visible and state. The last resource to set a key
-- wins; when it stops, the key goes back to its default

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local OwnedKeys <const> = NativeLib.OwnedKeys

-- The icon's styles, as setState takes them (HUD_PASSIVE_PENDING, _SET and
-- _REVOKE)
local STATES <const> = {
    pending = 1,
    defensive = 2,
    revoked = 3,
}

local VISIBLE_PATH <const> = "PassiveIcon.isVisible"
local STATE_PATH <const> = "PassiveIcon.setState"

-- Each key's check and default: hidden, in the Defensive style once shown
local KEYS <const> = {
    visible = { check = OwnedKeys.CheckBoolean, default = false },
    state = {
        check = function(value)
            return STATES[value] ~= nil, '"pending", "defensive" or "revoked"'
        end,
        default = "defensive",
    },
}

---@class Icon
---@field keys NativeLibOwnedKeysInstance The keys resources set.
local Icon = {
    keys = OwnedKeys.New(KEYS, "the icon"),
}
NativePlaystyle.Icon = Icon

--- Gets a key as shown: the one a resource set, or its default.
---@param key string The key.
---@return any value
function Icon.Get(key)
    return Icon.keys:Get(key)
end

--- Writes the icon's bindings. The style goes first, so the icon never shows in the
--- one before.
local function write()
    local visible = Icon.Get("visible")
    local state = Icon.Get("state")
    if visible then
        Bind.Set(STATE_PATH, "int", STATES[state])
    end

    Bind.Set(VISIBLE_PATH, "bool", visible)
    Util.Trace("The passive icon was written:", {
        { "Visible", tostring(visible) },
        { "State", state },
    })
end

--- Sets one of the icon's keys, checking it.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Icon.Set(key, value, resource)
    local ok, problem = Icon.keys:Set(key, value, resource)
    if not ok then return false, problem end

    write()
    return true
end

--- Gives back every key a resource set, as when it stops.
---@param resource string The resource.
function Icon.Forget(resource)
    if #Icon.keys:Forget(resource) > 0 then
        write()
    end
end

--- Hides the icon whatever was last written, as when the resource starts or stops:
--- the game's datastore outlives a restart.
function Icon.Clear()
    Bind.ForceSet(VISIBLE_PATH, "bool", false)
end
