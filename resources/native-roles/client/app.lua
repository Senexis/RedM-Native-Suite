-- Opening and closing the game's role progression app. The cards are written
-- before the app launches, and kept written while it is closed, because the game
-- launches the app itself too: from the pause menu's Roles tile and from the
-- rank-up toasts. While the app isn't open a watch notices such a launch and takes
-- it over (or closes it when an interrupt applies or no role was added). While it
-- is open, one loop drains its UI events, writes the screens again after a
-- property changed, moves the large picture, notices when the player closed it,
-- and closes it on the suite's interrupts

local Util <const> = NativeLib.Util
local App <const> = NativeLib.App
local Bind <const> = NativeLib.Bind
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local AppSession <const> = NativeLib.AppSession
local Config <const> = NativeRoles.Config
local Events <const> = NativeRoles.Events
local State <const> = NativeRoles.State
local Render <const> = NativeRoles.Render

---@class RolesApp
local RolesApp = {}
NativeRoles.RolesApp = RolesApp

-- The UI app, its event channel, and the link from the cards to a role's page
local APP <const> = "role_progression"
local CHANNEL <const> = "ui_event_channel_role_progression"
local TO_DETAILS <const> = "to_role_details"

-- The launcher entry the app opens with, as the game opens it from gameplay. Like
-- the pause menu's Roles tile it hosts the game's own role progression script
local ENTRY <const> = "default"

-- How long an open waits for the cards' texture dictionaries
local DICT_WAIT_MS <const> = 2000

-- How long an open on a role's page waits for the app to take the link to it
local DETAILS_WAIT_MS <const> = 2000

-- The toast event that came before the app ran
local FEED_INTERACTED <const> = Util.ToUnsigned(`FEED_MESSAGE_INTERACTED`)

-- The toast whose prompt launched the app: { hash, rank }
local pendingToast = nil

-- Whether the screen effect plays, which it does while a role's page shows
local effectOn = false

-- When an open on a role's page started waiting for the app to take the link to
-- it, which it can't right after the launch
local detailsWaitAt = nil

--- Plays or stops the screen effect.
---@param on boolean Whether it plays.
local function setEffect(on)
    if not Config.screenEffect or on == effectOn then return end

    effectOn = on
    if on then
        AnimpostfxPlay(Config.screenEffect)
    else
        AnimpostfxStop(Config.screenEffect)
    end
end

--- Follows the link to the role's page once the app can take it, as the game's
--- script waits before it asks.
local function followDetails()
    if not detailsWaitAt then return end

    if App.CanTransition(APP) then
        detailsWaitAt = nil
        if not App.RequestTransition(APP, TO_DETAILS) then
            Util.Trace("The app didn't take the link to the role's page.")
        end
    elseif GetGameTimer() - detailsWaitAt >= DETAILS_WAIT_MS then
        detailsWaitAt = nil
        Util.Trace("The app couldn't take the link to the role's page in time.")
    end
end

-- Takes over the app when the game launched it itself; defined below
local adopt

-- The app's session: its UI events, its picture, the screen effect and the
-- interrupts, every frame while it is open
local appSession = AppSession.Create({
    name = "roles",
    app = APP,
    channel = CHANNEL,
    onEvent = Events.Handle,
    onFrame = function()
        if State.dirty then
            Render.All()
        end

        followDetails()
        Render.image:Update()
        setEffect(State.session.role ~= nil)
    end,
    onFinish = function(reason)
        detailsWaitAt = nil
        State.Stop()
        Render.image:Reset()
        setEffect(false)
        Consumers.Emit(nil, "close", { reason = reason })
    end,
    adopt = function()
        adopt()
    end,
    onIdleEvent = function(event)
        if event.event == FEED_INTERACTED then
            pendingToast = { hash = event.hash, rank = event.intParam }
        end
    end,
})

--- Begins the session on the app that runs now: its interrupts, its UI events and
--- its picture, every frame.
---@param enabled table The interrupt checks, from Interrupts.GetEnabled.
---@param roleId string? The role whose page shows first.
local function begin(enabled, roleId)
    State.Start()
    Render.image:Reset()
    Render.RequestImages()
    Render.All()

    local toast = pendingToast
    pendingToast = nil
    if roleId then
        Render.ShowRole(roleId)
    elseif toast and Events.OpenToast(toast.hash, toast.rank) then
        roleId = State.session.role
    end

    if roleId then
        detailsWaitAt = GetGameTimer()
    end

    appSession:Begin(enabled)
    Consumers.Emit(nil, "open", {})
    if roleId then
        Events.Send("page", { role = roleId })
    end
end

--- Opens the role progression app.
---@param options table? role: the id of a role whose page shows first; interrupts:
--- a table of check to true, "open", "close" or false over
--- the resource's interrupts, or false to turn every check off.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "noRoles",
--- "unknownRole", "busy" or an interrupt's reason.
function RolesApp.Open(options)
    options = type(options) == "table" and options or {}
    if State.session then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end

    if #State.roles == 0 then return false, "noRoles" end
    if options.role ~= nil and not State.Get(options.role) then return false, "unknownRole" end

    if not App.CanLaunch(APP, ENTRY) then return false, "busy" end

    Bind.WaitForDicts(Render.RequestImages(), DICT_WAIT_MS)
    Render.All()
    if not App.Launch(APP, ENTRY) then return false, "busy" end

    begin(enabled, options.role)
    return true
end

--- Takes over the app when the game launched it itself, or closes it when it can't
--- show.
function adopt()
    local enabled = Interrupts.GetEnabled()
    local refused
    if #State.roles == 0 then
        refused = "no role was added"
    elseif Interrupts.IsDisabled() then
        refused = "the suite's UIs are off"
    elseif Interrupts.GetReason(PlayerPedId(), enabled) then
        refused = "an interrupt applies"
    end

    if refused then
        appSession:Refuse(refused)
        pendingToast = nil
        return
    end

    begin(enabled)
end

--- Closes the app.
---@param reason string? Why: "script" by default.
function RolesApp.Close(reason)
    appSession:Close(reason)
end

--- Checks whether the app is open.
---@return boolean
function RolesApp.IsOpen()
    return appSession:IsOpen()
end

--- Closes the app at once, as when the resource stops. The app closes even when
--- this copy of the resource didn't open it, such as one left running by a copy
--- that stopped.
function RolesApp.CloseNow()
    appSession:CloseNow()
end
