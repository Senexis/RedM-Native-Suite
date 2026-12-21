-- The game's busyspinner, shown while the menu on screen is busy, or while a busy
-- row without progress (or with spinner) has focus (busy.lua), once the busy has
-- lasted its showDelayMs. It shows the busy's text and progress. The game never
-- changes the spinner's text in place, so a new text turns it off and on again

local Util <const> = NativeLib.Util

---@class Spinner
---@field shown string? The text the spinner shows; nil while it is off.
local Spinner = {
    shown = nil,
}
NativeShop.Spinner = Spinner

--- Shows the spinner with a text, unless it already shows that text.
---@param text string The text.
function Spinner.Show(text)
    if Spinner.shown == text then return end

    if Spinner.shown ~= nil or Util.IsTrue(BusyspinnerIsOn()) then
        BusyspinnerOff()
    end

    BusyspinnerSetText(Util.CreateVarString(text))
    Spinner.shown = text
end

--- Turns the spinner off, if it shows.
function Spinner.Hide()
    if Spinner.shown == nil then return end

    BusyspinnerOff()
    Spinner.shown = nil
end

--- Shows the spinner for the busy that drives it, or turns it off when none does.
--- Called every frame by render.lua.
---@param menu table? The menu on screen.
---@param item table? The focused row's item.
function Spinner.RunFrame(menu, item)
    local entry = NativeShop.Busy.GetSpinnerEntry(menu, item)
    if entry and NativeShop.Busy.IsShown(entry) then
        Spinner.Show(NativeShop.Busy.GetSpinnerText(entry))
    else
        Spinner.Hide()
    end
end
