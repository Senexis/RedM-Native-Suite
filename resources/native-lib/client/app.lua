-- UI apps: the game's screens (shop_menu, hud_quick_select, ...), launched by name
-- with an optional entry point. The game decides which UI may take the screen,
-- through CAN_LAUNCH_UIAPP_BY_HASH and IS_UIAPP_RUNNING. The natives for running,
-- closing and launching at an entry take the app's name, so those functions need
-- a name, not a hash

local Util <const> = NativeLib.Util
local AppLaunchResults <const> = NativeLib.Enums.AppLaunchResults
local UiApps <const> = NativeLib.Natives.UiApps

---@class NativeLibApp
local App = {}
NativeLib.App = App

-- The UI event channels each app posts to, by app hash, cleared before it launches
local channels = {}

-- How long an app closed while another app held it is followed, waiting for the
-- game to run it again
local HELD_CLOSE_WAIT_MS <const> = 600000

--- Checks whether the game lets an app launch now. An app that is still closing, or
--- another app the game won't run beside it, keeps it from launching.
---@param app string|integer The app's name or hash.
---@param entry string|integer? The entry point's name or hash.
---@return boolean
function App.CanLaunch(app, entry)
    return UiApps.CanLaunch(app, entry)
end

--- Names a UI event channel an app posts to. App.Launch clears it before the app
--- launches, so the new app never acts on an event left from an earlier one.
---@param app string|integer The app's name or hash.
---@param channel string|integer The channel's name or hash.
function App.AddChannel(app, channel)
    local hash = Util.ToHash(app)
    local list = channels[hash] or {}
    channels[hash] = list
    for _, known in ipairs(list) do
        if known == channel then return end
    end

    list[#list + 1] = channel
end

--- Drops every event waiting on the channels App.AddChannel named for an app.
---@param app string|integer The app's name or hash.
---@return integer count How many events were dropped.
function App.ClearEvents(app)
    local count = 0
    for _, channel in ipairs(channels[Util.ToHash(app)] or {}) do
        count = count + NativeLib.UiEvents.Clear(channel)
    end

    return count
end

--- Launches an app, waiting up to NativeLib.GetLaunchWaitMs() while a closing app
--- blocks it, after clearing its channels (App.AddChannel). Only a thread can wait.
---@param app string|integer The app's name; a hash only launches it without an
--- entry.
---@param entry string? The entry point's name; the app's default entry when nil.
---@param keepWaiting (fun(): boolean)? Checks whether the launch is still wanted;
--- the wait ends early when it returns false.
---@return boolean launched Whether the app launched.
---@return integer? result The AppLaunchResults value; nil when keepWaiting ended
--- the wait.
function App.Launch(app, entry, keepWaiting)
    local startedAt = GetGameTimer()
    while not keepWaiting or keepWaiting() do
        local waited = GetGameTimer() - startedAt
        local late = waited >= NativeLib.GetLaunchWaitMs()
        if late or App.CanLaunch(app, entry) then
            App.ClearEvents(app)
            local result = UiApps.Launch(app, entry)
            if late or result ~= AppLaunchResults.APP_LAUNCH_BLOCKED then
                if waited > 0 then
                    Util.Trace(("Waited %d ms for a UI app to be able to launch."):format(waited))
                end

                return result == AppLaunchResults.APP_LAUNCH_SUCCESS, result
            end
        end

        Wait(0)
    end

    return false, nil
end

--- Checks whether an app is running.
---@param app string The app's name.
---@return boolean
function App.IsRunning(app)
    return UiApps.IsRunning(app)
end

--- Checks whether an app is running, or held by another app or the pause menu.
--- A real close turns it false on the same frame as IsRunning.
---@param app string|integer The app's name or hash.
---@return boolean
function App.IsActive(app)
    return UiApps.IsActive(app)
end

--- Checks whether any app is running. False in free roam with nothing open; which
--- apps count beyond the ones launched by name is **(unverified)**.
---@return boolean
function App.IsAnyRunning()
    return UiApps.IsAnyRunning()
end

--- Checks whether any app is active. True in free roam with no app open
--- (hud_quick_select is active then), so use App.IsAnyRunning to ask whether a
--- menu is open.
---@return boolean
function App.IsAnyActive()
    return UiApps.IsAnyActive()
end

--- Gets the hash of the page an app is on, as the app's NEW_ACTIVITY events carry
--- it. The game's scripts only ask it of the abilities app; other running apps
--- gave their page too, an unknown app 0, and a closed app can still return one.
---@param app string|integer The app's name or hash.
---@return integer activity The page's hash, unsigned; compare it with
--- Util.ToUnsigned(Util.ToHash(name)).
function App.GetCurrentActivity(app)
    return UiApps.GetCurrentActivity(app)
end

--- Checks whether an app runs, has the input and isn't moving between states.
--- Right after a launch it can't take a transition yet.
---@param app string The app's name.
---@return boolean
function App.CanTransition(app)
    if not UiApps.IsActive(app) then return false end
    if not UiApps.IsRunning(app) then return false end
    return not UiApps.IsTransitioning(app)
end

--- Asks an app to move to a state, as the game's scripts turn a shop's pages.
---@param app string|integer The app's name or hash.
---@param transition string|integer The transition's name or hash.
---@return boolean requested Whether the app took the request.
function App.RequestTransition(app, transition)
    return UiApps.RequestTransition(app, transition)
end

--- Closes an app, with its close animation unless immediate is set.
---@param app string The app's name.
---@param immediate boolean? Closes it at once, as when the resource stops and no
--- frame follows.
function App.Close(app, immediate)
    if immediate then
        UiApps.CloseImmediate(app)
    else
        UiApps.Close(app)
    end
end

--- Checks whether another app or the pause menu holds an app: it stopped running
--- but stays active, and the game runs it again once that one closes.
---@param app string|integer The app's name or hash.
---@return boolean
function App.IsHeld(app)
    return not UiApps.IsRunning(app) and UiApps.IsActive(app)
end

--- Closes an app another app holds: the game runs it again once that app closes,
--- so it is closed again then. Follows it from a thread until it closes or stops
--- being held.
---@param app string The app's name.
function App.CloseHeld(app)
    UiApps.Close(app)
    local closedAt = GetGameTimer()
    CreateThread(function()
        while GetGameTimer() - closedAt < HELD_CLOSE_WAIT_MS do
            if UiApps.IsRunning(app) then
                Util.Trace("A UI app closed under another app runs again. Closing it again.", {
                    { "App", app },
                })
                UiApps.Close(app)
                return
            end

            if not UiApps.IsActive(app) then return end
            Wait(0)
        end
    end)
end
