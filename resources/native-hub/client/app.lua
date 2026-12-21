-- Opening and closing the game's hub and coupons apps. Each page is an app with
-- its own session. The hub's coupons tile launches the coupons app itself (the
-- hub stays open under it), and the pause menu can launch either, so while a page
-- isn't open a watch notices such a launch and takes it over, or closes it when
-- the suite's UIs are off or an interrupt applies. While a page is open, its loop
-- drains its UI events, writes it again after a key changed, and every
-- REASSERT_MS writes its own fields again over what the game's script for the
-- app wrote

local App <const> = NativeLib.App
local Bind <const> = NativeLib.Bind
local Interrupts <const> = NativeLib.Interrupts
local AppSession <const> = NativeLib.AppSession
local State <const> = NativeHub.State
local Render <const> = NativeHub.Render
local Events <const> = NativeHub.Events

---@class HubApp
local HubApp = {}
NativeHub.HubApp = HubApp

-- The UI app and event channel of each page
local APPS <const> = {
    hub = { app = "hub", channel = "ui_event_channel_hub" },
    coupons = { app = "coupons", channel = Render.CHANNEL },
}

-- How long an open waits for the pages' texture dictionaries
local DICT_WAIT_MS <const> = 2000

-- How often an open page's own fields are written again
local REASSERT_MS <const> = 1000

-- The sessions, by page, and when each page last wrote its fields again
local sessions = {}
local reassertedAt = {}

--- Writes what changed, and the page's own fields again every REASSERT_MS.
---@param page string The page.
local function onFrame(page)
    if Bind.HasDictLoaded() then
        State.dirty = true
    end

    if State.dirty then
        Render.All()
    end

    if page == "coupons" then
        Events.Update()
    end

    local now = GetGameTimer()
    if now - (reassertedAt[page] or 0) >= REASSERT_MS then
        reassertedAt[page] = now
        Render.Reassert(page)
    end
end

--- Begins a page's session on the app that runs now.
---@param page string The page.
---@param enabled table The interrupt checks, from Interrupts.GetEnabled.
local function begin(page, enabled)
    State.open[page] = true
    reassertedAt[page] = GetGameTimer()
    if page == "coupons" then
        Render.Reset()
        local pending = Events.pendingCollection
        Events.pendingCollection = nil
        Render.All()
        if pending then
            Render.TakeCollection(pending)
        end
    else
        Render.All()
    end

    sessions[page]:Begin(enabled)
    Events.Send("open", { page = page })
end

--- Takes over a page the game launched itself, or closes it when it can't show.
---@param page string The page.
local function adopt(page)
    local enabled = Interrupts.GetEnabled()
    local refused
    if Interrupts.IsDisabled() then
        refused = "the suite's UIs are off"
    elseif Interrupts.GetReason(PlayerPedId(), enabled) then
        refused = "an interrupt applies"
    end

    if refused then
        Events.pendingCollection = nil
        sessions[page]:Refuse(refused)
        return
    end

    Render.RequestImages()
    begin(page, enabled)
end

for page, definition in pairs(APPS) do
    sessions[page] = AppSession.Create({
        name = page,
        app = definition.app,
        channel = definition.channel,
        onEvent = page == "coupons" and Events.Handle or Events.HandleHub,
        onIdleEvent = page == "coupons" and Events.HandleIdle or nil,
        onFrame = function()
            onFrame(page)
        end,
        onFinish = function(reason)
            State.open[page] = false
            if page == "coupons" then
                Render.Reset()
                Events.cardAgain = 0
            end

            Events.Send("close", { page = page, reason = reason })
        end,
        adopt = function()
            adopt(page)
        end,
    })
end

--- Opens a page.
---@param options table? page: "hub" (the default) or "coupons"; interrupts: a
--- table of check to true, "open", "close" or false over the resource's
--- interrupts, or false to turn every check off.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "unknownPage",
--- "busy" or an interrupt's reason.
function HubApp.Open(options)
    options = type(options) == "table" and options or {}
    local page = options.page or "hub"
    if not State.PAGES[page] then return false, "unknownPage" end
    if sessions[page]:IsOpen() then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end

    local app = APPS[page].app
    if not App.CanLaunch(app) then return false, "busy" end

    Bind.WaitForDicts(Render.RequestImages(), DICT_WAIT_MS)
    if sessions[page]:IsOpen() then return false, "open" end

    if page == "coupons" then
        Render.Reset()
        Events.pendingCollection = nil
    end

    Render.All()
    if not App.Launch(app) then return false, "busy" end

    begin(page, enabled)
    return true
end

--- Closes the open pages: the coupons page and the hub under it.
---@param reason string? Why: "script" by default.
function HubApp.Close(reason)
    for _, session in pairs(sessions) do
        session:Close(reason)
    end
end

--- Checks whether a page is open.
---@param page string? "hub" or "coupons"; nil for either.
---@return boolean
function HubApp.IsOpen(page)
    if page ~= nil then return sessions[page] ~= nil and sessions[page]:IsOpen() end
    return sessions.hub:IsOpen() or sessions.coupons:IsOpen()
end

--- Closes both apps at once, as when the resource stops. They close even when this
--- copy of the resource didn't open them.
function HubApp.CloseNow()
    sessions.coupons:CloseNow()
    sessions.hub:CloseNow()
end
