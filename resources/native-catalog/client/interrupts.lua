-- What keeps the player from opening a book, and what closes an open one: the
-- library's checks (NativeLib.Interrupts), started from the resource's (its
-- config.lua). Each check can be set there or per open, and any suite resource can
-- turn every suite UI off for a while with a reason, the book among them

local Lib <const> = NativeLib.Interrupts
local Util <const> = NativeLib.Util
local Config <const> = NativeCatalog.Config

---@class Interrupts
---@field OnDisable fun(): boolean Closes the open book with reason "disabled", as
--- a resource turned the suite's UIs off, and answers whether it was open. Set by
--- book.lua.
local Interrupts = {}
NativeCatalog.Interrupts = Interrupts

Interrupts.OnDisable = function()
    return false
end

--- Gets which checks are on for a book: the library's, then
--- the resource's interrupts, then an open's own interrupts option over them.
---@param override table|boolean|nil The open's interrupts option: a table of
--- reasons over the config, or false to turn every check off.
---@return table enabled Each reason's mode, by reason, from
--- NativeLib.Interrupts.GetEnabled.
function Interrupts.GetEnabled(override)
    return Lib.GetEnabled(override)
end

Interrupts.GetReason = Lib.GetReason
Interrupts.Watch = Lib.Watch
Interrupts.Check = Lib.Check
Interrupts.IsDisabled = Lib.IsDisabled

--- Shows the player why a book does not open, or why it closed. The reasons the
--- player can't see (the screen fading to black, a cutscene) show nothing.
---@param reason string A reason from Interrupts.GetReason or Interrupts.Check,
--- "notReady" or "disabled".
function Interrupts.ShowReason(reason)
    local text = Lib.GetReasonText(reason)
    if text then
        Util.Trace("Telling the player why:", { { "Reason", reason } })
        Lib.Notify(text, Config.notifyDurationMs)
    end
end

--- Closes the open book when a resource turns the suite's UIs off, and tells the
--- player why.
---@param text any The reason the resource gave; false for none.
function Lib.OnDisable(text)
    if Interrupts.OnDisable() then
        Lib.Notify(text or Lib.GetReasonText("now"), Config.notifyDurationMs)
    end
end
