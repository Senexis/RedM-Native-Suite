-- The game's onscreen keyboard, over the shop or with no shop open, shown as the
-- game's shop does for renaming a horse. While it is up the shop stays open but
-- ignores the player. The game hides every UI meanwhile and the shop's app can
-- read as stopped, so the menu is kept and reopened when the app does not return
-- One keyboard shows at a time

local Util <const> = NativeLib.Util
local UiApps <const> = NativeLib.Natives.UiApps

---@class Keyboard
---@field current table? The keyboard that is up ({ id, owner, canceled, session
--- }).
---@field results table<integer, table> Each answer not collected yet ({ owner,
--- text, status }), by id.
---@field serial integer The last id handed out.
---@field settling boolean Whether the shop drops the player's input once more
--- after a keyboard closed.
---@field TYPES table<string, integer> The game's text types, by name.
---@field GetShop fun(): table? Gets the open shop's session. Set by hooks.lua.
---@field GetShownShop fun(): table? Gets the shop's session while one of its menus
--- shows, to show the keyboard over it. Set by hooks.lua.
---@field ReopenShop fun(): boolean, string? Opens the shop's menu again where it
--- was, after its app stopped under the keyboard, and answers whether it opens and
--- why not. Set by hooks.lua.
local Keyboard = {
    current = nil,
    results = {},
    serial = 0,
    settling = false,
}
NativeShop.Keyboard = Keyboard

Keyboard.GetShop = function() end
Keyboard.GetShownShop = function() end
Keyboard.ReopenShop = function()
    return false, "nothing hidden"
end

-- The text keys we write the keyboard's title and description to
local TITLE_KEY <const> = "NATIVE_SHOP_KEYBOARD_TITLE"
local DESCRIPTION_KEY <const> = "NATIVE_SHOP_KEYBOARD_DESCRIPTION"

-- How long the shop's app may take to run again after the keyboard closes, before
-- we open the menu again ourselves
local RETURN_MS <const> = 1000

-- The game's text types (eOnscreenKeyboardTextType)
-- The game's shop names things with "alphabet"
Keyboard.TYPES = {
    default = 0,
    email = 1,
    password = 2,
    numeric = 3,
    alphabet = 4,
    gamertag = 5,
    filename = 6,
}

-- The result fonts the game's shop asks for
-- We add condensed when the language supports it
local FONTS <const> = 256
local CONDENSED <const> = 64

-- What UpdateOnscreenKeyboard answers once the player stops typing
-- It answers 0 while they type, and 3 when no keyboard is up
local STATUSES <const> = {
    [1] = "done",
    [2] = "canceled",
    [3] = "failed",
}

--- Checks whether the shop should ignore the player's input this frame: a keyboard
--- is up, or one has just closed and its closing key may still reach the shop.
---@return boolean
function Keyboard.IsBlockingShop()
    if Keyboard.current then return true end

    local settling = Keyboard.settling
    Keyboard.settling = false
    return settling
end

--- Checks whether the shop's session must be kept although its app reads as
--- stopped: a keyboard is up over it, or has just closed and the app is coming
--- back.
---@param session table The shop's session.
---@return boolean
function Keyboard.IsHoldingShop(session)
    local current = Keyboard.current
    return current ~= nil and current.session == session
end

--- Brings the shop back after a keyboard shown over it: the app runs again by
--- itself, or the menu is opened again where it was.
---@param session table The session the keyboard was shown over.
local function bringShopBack(session)
    if Keyboard.GetShop() ~= session then return end

    if Util.WaitFor(function()
        return UiApps.IsRunning(Util.APP)
    end, RETURN_MS) then
        Util.Trace("The shop runs again after the keyboard.")
        return
    end

    if Keyboard.GetShop() ~= session then return end

    Util.Trace("The shop did not run again after the keyboard. Opening the menu again.", {
        { "Waited", ("%d ms"):format(RETURN_MS) },
    })
    local ok, reason = Keyboard.ReopenShop()
    if not ok then
        Util.Warn("Could not bring the shop back after the keyboard:", { tostring(reason) })
    end
end

--- Shows the keyboard, over the shop when one is open. The work runs in a thread,
--- and the answer is kept under the returned id until Keyboard.Take collects it.
---@param owner string The resource that asked.
---@param definition table Takes title, description, default, maxLength and type.
---@return integer? id Nil when a keyboard is already up.
function Keyboard.Show(owner, definition)
    if Keyboard.current then return nil end

    local textType = Keyboard.TYPES[definition.type or "default"]
    if not textType then
        Util.Warn(("Keyboard type '%s' is not valid. Using 'default' instead."):format(tostring(definition.type)))
        textType = Keyboard.TYPES.default
    end

    Keyboard.serial = Keyboard.serial + 1
    local id = Keyboard.serial
    local current = { id = id, owner = owner, canceled = false }
    Keyboard.current = current

    CreateThread(function()
        AddTextEntry(TITLE_KEY, Util.GetTextString(definition.title or ""))
        AddTextEntry(DESCRIPTION_KEY, Util.GetTextString(definition.description or ""))

        local fonts = FONTS
        if Util.IsTrue(DoesCurrentLanguageSupportCondensedStyle()) then
            fonts = fonts | CONDENSED
        end

        current.session = Keyboard.GetShownShop()

        Util.Trace("Showing the keyboard.", {
            { "Type", textType },
            { "Over Shop", tostring(current.session ~= nil) },
        })
        NextOnscreenKeyboardResultWillDisplayUsingTheseFonts(fonts)
        DisplayOnscreenKeyboard(textType, TITLE_KEY, definition.description ~= nil and DESCRIPTION_KEY or "", Util.GetTextString(definition.default or ""), "", "", "", math.floor(definition.maxLength or 60))

        -- Wait for the keyboard to show, as it answers 3 (not up) until then
        local status = 3
        if not Util.WaitFor(function()
            status = UpdateOnscreenKeyboard()
            return status ~= 3 and status ~= -1
        end, 1000) then
            Util.Warn("The onscreen keyboard did not show within 1 s. Closing it as failed.")
            status = 3
        end

        while status == 0 and not current.canceled do
            Wait(0)
            status = UpdateOnscreenKeyboard()
        end

        local text = nil
        if current.canceled then
            CancelOnscreenKeyboard()
            status = 2
        elseif status == 1 then
            text = GetOnscreenKeyboardResult()
        end

        Util.Trace(("Keyboard closed (%s)."):format(STATUSES[status] or "failed"))
        if current.session then
            bringShopBack(current.session)
        end

        Keyboard.results[id] = {
            owner = owner,
            text = text,
            status = STATUSES[status] or "failed",
        }
        Keyboard.current = nil
        Keyboard.settling = Keyboard.GetShop() ~= nil
    end)

    return id
end

--- Closes the keyboard as if the player canceled it, when this owner showed it.
---@param owner string The resource that asks.
---@return boolean closed Whether a keyboard of this owner was up.
function Keyboard.Close(owner)
    local current = Keyboard.current
    if not current or current.owner ~= owner then return false end

    current.canceled = true
    return true
end

--- Takes the answer of a keyboard, once it is there.
---@param id integer The id Keyboard.Show returned.
---@return table? result Has text and status. Nil while the player is still typing.
function Keyboard.Take(id)
    local result = Keyboard.results[id]
    if not result then return nil end

    Keyboard.results[id] = nil
    return { text = result.text, status = result.status }
end

--- Checks whether a keyboard is up.
---@return boolean
function Keyboard.IsShown()
    return Keyboard.current ~= nil
end

-- A consumer that stops closes its keyboard and leaves no answers behind
-- The core stopping closes any keyboard
AddEventHandler("onResourceStop", function(name)
    if name == Util.RESOURCE then
        if Keyboard.current then
            CancelOnscreenKeyboard()
        end

        return
    end

    Keyboard.Close(name)
    for id, result in pairs(Keyboard.results) do
        if result.owner == name then
            Keyboard.results[id] = nil
        end
    end
end)
