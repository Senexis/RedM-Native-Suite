-- What keeps the player from using a shop, and what interrupts one in use: the
-- library's checks (NativeLib.Interrupts), set per resource or per open. The same
-- checks decide whether a shop can open and close it when one starts. The shop
-- adds its idle time and closing what is open when the suite's UIs turn off

local Lib <const> = NativeLib.Interrupts
local Util <const> = NativeLib.Util
local Toast <const> = NativeShop.Toast

---@class Interrupts
---@field OnDisable fun(): boolean Closes whatever is open with reason "disabled",
--- and answers whether anything was open. Set by hooks.lua.
local Interrupts = {}
NativeShop.Interrupts = Interrupts

Interrupts.OnDisable = function()
    return false
end

--- Gets which checks are on for a shop: the library's, then the resource's
--- interrupts, then an open's own interrupts option over them.
---@param override table|boolean|nil The open's interrupts option: a table of
--- reasons over the config, or false to turn every check off.
---@param base table? The checks to start from instead of the config, as a menu's
--- own interrupts start from its shop's.
---@return table enabled Each reason's mode, by reason, from
--- NativeLib.Interrupts.GetEnabled.
function Interrupts.GetEnabled(override, base)
    return Lib.GetEnabled(override, base or NativeLib.GetInterrupts())
end

--- Gets how long a shop may go without input before it closes:
--- NativeLib.SetInterrupt("idle", ms), with an open's own interrupts option over
--- it.
---@param override table|boolean|nil The open's interrupts option, as for
--- Interrupts.GetEnabled.
---@param base integer|false|nil The time to start from instead of the config's, as
--- a menu's own interrupts start from its shop's; false for none.
---@return integer? idleMs Nil when the shop never closes for being idle.
function Interrupts.GetIdleMs(override, base)
    local value = NativeLib.GetInterrupts().idle
    if base ~= nil then
        value = base
    end

    if override == false then return nil end
    if type(override) == "table" and override.idle ~= nil then
        value = override.idle
    end

    if type(value) ~= "number" or value <= 0 then return nil end
    return math.floor(value)
end

Interrupts.GetReason = Lib.GetReason
Interrupts.Watch = Lib.Watch
Interrupts.Check = Lib.Check
Interrupts.IsDisabled = Lib.IsDisabled
Interrupts.GetDisabledText = Lib.GetDisabledText

--- Shows the player why a shop does not open, or why it closed. The reasons the
--- player can't see (the screen fading to black, a cutscene) show nothing.
---@param reason string A reason from Interrupts.GetReason or Interrupts.Check,
--- "notReady", "idle" or "disabled".
function Interrupts.ShowReason(reason)
    local text = Lib.GetReasonText(reason)
    if text then
        Util.Trace("Telling the player why:", { { "Reason", reason } })
        Toast.Notify(text)
    end
end

-- ===================================================================
-- Turning Shops Off
-- ===================================================================

--- Turns every suite UI off, shops among them, until the same resource turns them
--- on again. Whatever is open closes with reason "disabled", and the player is told
--- why.
---@param owner string The resource that turns them off.
---@param text any? What the player is told when they try to open one: a text, a
--- game text or a translated text; "You can't use this right now." by default.
function Interrupts.Disable(owner, text)
    Lib.Disable(text, owner)
end

--- Turns the suite's UIs on again, for one resource.
---@param owner string The resource that turned them off.
function Interrupts.Enable(owner)
    Lib.Enable(owner)
end

--- Closes what is open when a resource turns the suite's UIs off, and tells the
--- player why.
---@param text any The reason the resource gave; false for none.
function Lib.OnDisable(text)
    -- The game shows feed notices only once the shop is closed
    if Interrupts.OnDisable() then
        Toast.Notify(text or Lib.GetReasonText("now"))
    end
end
