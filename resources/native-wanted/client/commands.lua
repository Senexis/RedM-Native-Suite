-- /native_wanted: the resource's own command, for integrators checking the display
--   /native_wanted
--       prints every message's, the warning's and the bounty line's keys, and
--       who set them

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Display <const> = NativeWanted.Display

-- The handles in the order they print, with their names
local HANDLES <const> = {
    { "message1", "Message 1" },
    { "message2", "Message 2" },
    { "message3", "Message 3" },
    { "warning", "Hunter warning" },
    { "bounty", "Bounty line" },
}

-- The keys each handle prints, in order
local MESSAGE_KEYS <const> = {
    "visible",
    "title",
    "color",
    "line1",
    "line2",
    "line3",
    "line4",
    "line",
    "knownPulse",
    "unknownPulse",
    "shortCooldown",
    "longCooldown",
}
local OTHER_KEYS <const> = {
    warning = { "visible", "title", "text" },
    bounty = { "visible", "text" },
}

--- Gets a key's line: its value and who set it.
---@param handle string
---@param key string
---@return string line
local function describe(handle, key)
    return ("%s (%s)"):format(Text.ToString(Display.Get(handle, key)), Display.keys[handle]:GetOwner(key) or "default")
end

RegisterCommand("native_wanted", function()
    for _, entry in ipairs(HANDLES) do
        local handle = entry[1]
        local details = {}
        for _, key in ipairs(OTHER_KEYS[handle] or MESSAGE_KEYS) do
            details[#details + 1] = { key, describe(handle, key) }
        end

        Util.Log(("The wanted display's %s:"):format(entry[2]:lower()), details)
    end
end, false)
