-- Feed toasts that open a menu
-- The toast carries the shop's app and entry, so the feed launches the shop by
-- itself when the player uses its prompt, and no event reaches the script. We
-- remember the newest toast's menu and show it when the shop starts without a
-- session

local Util <const> = NativeLib.Util
local Config <const> = NativeShop.Config
local Nav <const> = NativeShop.Nav
local State <const> = NativeShop.State
local Feed <const> = NativeLib.Feed

---@class Toast
---@field last table? The newest toast's menu: { key, focus, expires }, nil when
--- none is waiting.
---@field held table[] The notices posted while a shop shows, { text, duration }
--- each, oldest first, waiting for it to close.
local Toast = {
    last = nil,
    held = {},
}
NativeShop.Toast = Toast

-- How many notices wait for a shop to close at most; older ones are dropped
local MAX_HELD <const> = 5

--- Shows a toast and remembers its menu until it expires.
---@param definition table { key, focus, title, text, icon, interactionText,
--- duration }, with key already resolved.
function Toast.Show(definition)
    -- The toast's prompt launches the shop's app; its menu shows once the shop starts
    local duration = math.floor(definition.duration or Config.toastDurationMs)
    local dict, texture, color = Util.ReadImage(definition.icon)
    Feed.PostToast({
        title = Util.GetTextString(definition.title or ""),
        text = Util.GetTextString(definition.text or ""),
        icon = { dict or "menu_textures", texture or "menu_icon_alert", color or "COLOR_WHITE" },
        durationMs = duration,
        app = Util.APP,
        entry = Util.ENTRY,
        interactionText = definition.interactionText and Util.GetTextString(definition.interactionText) or nil,
        channel = "generic_shop_ui_events",
        hash = "NATIVE_SHOP_TOAST",
    })

    Toast.last = {
        key = definition.key,
        focus = definition.focus,
        expires = GetGameTimer() + duration + 1000,
    }

    -- Watch for the shop to start, since the toast's prompt sends the script no event
    Nav.Wake()
end

--- Shows a short notice at the top left, as the game's tips do. The game drops
--- notices posted while a shop shows, so those wait and show once it closes.
---@param text any A string, a number or a game text.
---@param duration integer? Milliseconds, Config.notifyDurationMs by default.
function Toast.Notify(text, duration)
    local notice = {
        text = Util.GetTextString(text),
        duration = math.floor(duration or Config.notifyDurationMs),
    }
    local session = Nav.session
    if not session or session.closing then
        Feed.PostHelp(notice.text, notice.duration)
        return
    end

    -- Hold it until the shop closes, keeping the newest few
    local held = Toast.held
    held[#held + 1] = notice
    if #held > MAX_HELD then
        table.remove(held, 1)
    end
end

--- Shows the notices held while the shop showed, oldest first. Nav.Close calls it
--- once the shop is closed.
function Toast.ShowHeld()
    local held = Toast.held
    Toast.held = {}
    for _, notice in ipairs(held) do
        Feed.PostHelp(notice.text, notice.duration)
    end
end

--- Checks whether a toast's menu is waiting for the shop to start. Forgets a toast
--- that has expired or whose menu is gone.
---@return boolean
function Toast.IsPending()
    local toast = Toast.last
    if not toast then return false end

    if GetGameTimer() > toast.expires or not State.GetMenu(toast.key) then
        Toast.last = nil
        return false
    end

    return true
end

--- Takes the remembered toast, clearing it.
---@return table? toast { key, focus, expires }, nil when no toast is remembered.
function Toast.Take()
    local toast = Toast.last
    Toast.last = nil
    return toast
end
