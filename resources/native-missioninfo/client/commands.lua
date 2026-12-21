-- /native_missioninfo: the resource's own command, for integrators checking the
-- screen
--   /native_missioninfo
--       prints whether the screen is open, and every key with who set it

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Screen <const> = NativeMissionInfo.Screen

--- Gets a key's value as a line.
---@param value any
---@return string
local function describeValue(value)
    if type(value) == "table" and not Text.IsTextValue(value) then
        return ("%s/%s"):format(tostring(value.dict or value[1]), tostring(value.texture or value[2]))
    end

    return Text.ToString(value)
end

RegisterCommand("native_missioninfo", function()
    local open, owner = Screen.IsOpen()
    local details = { { "Open", open and ("yes, by %s"):format(owner) or "no" } }
    for _, key in ipairs(Screen.KEY_ORDER) do
        details[#details + 1] = {
            key,
            ("%s (%s)"):format(describeValue(Screen.Get(key)), Screen.keys:GetOwner(key) or "default"),
        }
    end

    Util.Log("The mission info screen:", details)
end, false)
