-- Opening and closing the game's rewards app. The page is written before the app
-- launches, and kept written while it is closed, because the game launches the app
-- itself too: from the pause menu's Progress tile and from the pass's toasts.
-- While the app isn't open a watch notices such a launch and takes it over (or
-- closes it when an interrupt applies or no pass is set). While it is open, one
-- loop drains its UI events, writes the page again after a property changed,
-- plays the sounds the changes asked for, moves the large picture, notices when
-- the player closed it, and closes it on the suite's interrupts. The pause menu's
-- tile is written whenever its keys change

local Util <const> = NativeLib.Util
local App <const> = NativeLib.App
local Bind <const> = NativeLib.Bind
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local AppSession <const> = NativeLib.AppSession
local Events <const> = NativeRewards.Events
local State <const> = NativeRewards.State
local Render <const> = NativeRewards.Render
local Config <const> = NativeRewards.Config

---@class RewardsApp
local RewardsApp = {}
NativeRewards.RewardsApp = RewardsApp

-- The UI app and its event channel
local APP <const> = "rewards"
local CHANNEL <const> = "ui_event_channel_rewards"

-- The VIP page each entry shows first
local ENTRY_PAGES <const> = { vip = 0, buy = 0, info = 2 }

-- How long an open waits for the page's texture dictionaries
local DICT_WAIT_MS <const> = 2000

-- The toast event that came before the app ran
local FEED_INTERACTED <const> = Util.ToUnsigned(`FEED_MESSAGE_INTERACTED`)

-- The toast whose prompt launched the app: { hash, rank }
local pendingToast = nil

-- Takes over the app when the game launched it itself; defined below
local adopt

-- The app's session: its UI events, its picture, its sounds and the interrupts,
-- every frame while it is open
local appSession = AppSession.Create({
    name = "rewards",
    app = APP,
    channel = CHANNEL,
    onEvent = Events.Handle,
    onFrame = function()
        if not State.pass then return "ended" end
        if State.dirty then
            Render.All()
        end

        Events.PlaySounds()
        Render.image:Update()
    end,
    onFinish = function(reason)
        State.Stop()
        State.sounds = {}
        Render.image:Reset()
        if Config.screenEffect then
            AnimpostfxStop(Config.screenEffect)
        end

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
---@param infoPage integer? The VIP page that shows first: 0 purchase, 2 info.
local function begin(enabled, infoPage)
    local session = State.Start()
    session.infoPage = infoPage

    -- The toast's page and column go after the page is written, as its first
    -- write moves to the first column
    Render.All()
    if pendingToast then
        Events.OpenToast(pendingToast.hash, pendingToast.rank)
        pendingToast = nil
    end

    if Config.screenEffect then
        AnimpostfxPlay(Config.screenEffect)
    end

    appSession:Begin(enabled)
    Consumers.Emit(nil, "open", {})
    if infoPage then
        Events.Send("info", { page = Render.PAGES[infoPage + 1] })
    end
end

-- Writes the tile while its keys changed since it was last written
local startTileLoop = Util.CreateLoop("tile", function()
    return State.tileDirty
end, Render.Tile, 0)

--- Writes the pause menu's tile soon, as after one of its keys changed.
function RewardsApp.TileChanged()
    startTileLoop()
end

--- Opens the rewards app.
---@param options table? page: "vip" (the VIP purchase page, then the season page),
--- "buy" (the purchase page alone) or "info" (the pass's info alone), else the
--- season page; rank: the rank to show; interrupts: a table of check to true,
--- "open", "close" or false over the resource's interrupts, or false to turn every
--- check off.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "unknownPage",
--- "noPass", "busy" or an interrupt's reason.
function RewardsApp.Open(options)
    options = type(options) == "table" and options or {}
    if State.session then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end
    if options.page ~= nil and not State.ENTRIES[options.page] then return false, "unknownPage" end
    if not State.pass then return false, "noPass" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end

    local entry = State.ENTRIES[options.page]
    if not App.CanLaunch(APP, entry) then return false, "busy" end

    Bind.WaitForDicts(Render.RequestImages(), DICT_WAIT_MS)
    if State.session then return false, "open" end
    if not State.pass then return false, "noPass" end

    Render.All()
    if math.type(options.rank) == "integer" and options.rank > 0 then
        Render.SetPage(State.GetPage(options.rank), (options.rank - 1) % State.COLUMNS + 1)
    end

    local infoPage = ENTRY_PAGES[options.page]
    if infoPage then
        Render.InfoPage(infoPage)
    end

    if not App.Launch(APP, entry) then return false, "busy" end

    begin(enabled, infoPage)
    return true
end

--- Takes over the app when the game launched it itself, or closes it when it can't
--- show.
function adopt()
    local enabled = Interrupts.GetEnabled()
    local refused
    if not State.pass then
        refused = "no pass is set"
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

    Render.RequestImages()
    begin(enabled)
end

--- Closes the app.
---@param reason string? Why: "script" by default.
function RewardsApp.Close(reason)
    appSession:Close(reason)
end

--- Checks whether the app is open.
---@return boolean
function RewardsApp.IsOpen()
    return appSession:IsOpen()
end

--- Closes the app at once, as when the resource stops. The app closes even when
--- this copy of the resource didn't open it, such as one left running by a copy
--- that stopped.
function RewardsApp.CloseNow()
    appSession:CloseNow()
end
