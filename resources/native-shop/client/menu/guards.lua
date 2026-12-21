-- Route guards: a menu's canEnter runs before the shop goes forward into it, and
-- its canLeave before the player leaves it for good (Back past it, Home, or
-- closing the shop). Each returns ok and a reason, the shape row checks use. A
-- guard may wait, such as for the server or NativeShop.Confirm: the menu on screen
-- stays busy meanwhile, and goes ahead only when the player is still where the
-- guards started
--
-- Guards run in their owner's resource (api.lua) and answer at once, or later
-- through the FinishGuard export when they wait

local Util <const> = NativeLib.Util
local Nav <const> = NativeShop.Nav
local State <const> = NativeShop.State
local List <const> = NativeShop.List
local Results <const> = NativeShop.Results

---@class Guards
---@field serial integer The last guard token handed out.
---@field waiting table<integer, table> Each guard that waits, by token: { owner,
--- busy, done, since }.
local Guards = {
    serial = 0,
    waiting = {},
}
NativeShop.Guards = Guards

--- Checks whether a menu has a guard.
---@param menu table? The menu.
---@param name string "canEnter" or "canLeave".
---@return boolean
function Guards.Has(menu, name)
    return menu ~= nil and type(menu.values[name]) == "string"
end

--- Runs one guard in its owner's resource, and calls done with its answer: at once,
--- or once a guard that waits returns. A guard that raised an error, or whose
--- resource did not answer, allows it, so a broken guard never traps the player.
---@param menu table The menu.
---@param name string "canEnter" or "canLeave".
---@param event table The event the guard gets.
---@param done fun(ok: boolean, reason: any) Gets the answer.
local function runGuard(menu, name, event, done)
    -- The menu on screen stays busy while the guard runs; a guard that waits for
    -- the player, such as on NativeShop.Confirm, suspends it meanwhile
    Guards.serial = Guards.serial + 1
    local token = Guards.serial
    local busy = NativeShop.Busy.Start(menu.owner, {
        scope = "menu",
        key = Nav.GetCurrentKey() or menu.key,
        press = true,
    })
    Guards.waiting[token] = { owner = menu.owner, busy = busy, done = done, since = GetGameTimer() }

    local answer = NativeShop.Bridge.RunGuard(menu, menu.values[name], event, token)
    if answer ~= "waiting" and Guards.waiting[token] then
        Guards.waiting[token] = nil
        NativeShop.Busy.Discard(busy)
        done(type(answer) ~= "table" or answer.ok ~= false, type(answer) == "table" and answer.reason or nil)
    end
end

--- Takes the answer of a guard that waited.
---@param owner string The resource that answers.
---@param token integer The guard's token.
---@param ok boolean Whether the guard allows it.
---@param reason any The reason it does not.
function Guards.Finish(owner, token, ok, reason)
    local waiting = Guards.waiting[token]
    if not waiting or waiting.owner ~= owner then return end

    Guards.waiting[token] = nil
    NativeShop.Busy.Finish(waiting.busy)
    waiting.done(ok ~= false, reason)
end

--- Gets when the newest guard that waits for its answer started.
---@return integer? since A game time; nil when no guard waits.
function Guards.GetWaitingSince()
    local since = nil
    for _, waiting in pairs(Guards.waiting) do
        since = math.max(since or waiting.since, waiting.since)
    end

    return since
end

--- Runs guards in order, stopping at the first that refuses. Calls done with
--- "allowed", "refused" (with the reason) or "moved" when the player left.
---@param session table The session.
---@param checks table[] The guards, in order: { menu, name, event }.
---@param done fun(outcome: string, reason: any) Gets the outcome.
function Guards.Run(session, checks, done)
    local key = session.current and session.current.key
    local depth = #session.stack

    --- Checks whether the player is still where the guards started.
    ---@return boolean
    local function isInPlace()
        return Nav.session == session and (session.current and session.current.key) == key and #session.stack == depth
    end

    local index = 0

    --- Runs the next guard, or goes ahead once every guard allowed it.
    local function runNext()
        index = index + 1
        local check = checks[index]
        if not check then
            done("allowed")
            return
        end

        runGuard(check.menu, check.name, check.event, function(ok, reason)
            if not isInPlace() then
                done("moved")
            elseif not ok then
                done("refused", reason)
            else
                runNext()
            end
        end)
    end

    runNext()
end

--- Plays the error sound and shows a guard's reason on the focused row. A refusal
--- without a reason, such as a declined confirmation, shows nothing.
---@param reason any The reason.
function Guards.ShowRefusal(reason)
    if reason == nil then return end

    Util.PlaySound("NAV_ERROR")
    local key = Nav.GetCurrentKey()
    local menu = key and State.GetMenu(key)
    if menu and NativeShop.Render.focused and not List.IsCoreRow(NativeShop.Render.focused) then
        Results.Show(menu, NativeShop.Render.focused.id, false, reason)
    end
end

-- A resource that stops never answers, so its guards allow it
AddEventHandler("onResourceStop", function(name)
    for token, waiting in pairs(Guards.waiting) do
        if waiting.owner == name then
            Guards.Finish(name, token, true)
        end
    end
end)
