-- The book's animations
--
-- On the handheld book they are item interaction states of KIT_HANDHELD_CATALOG,
-- set with SetItemInteractionState. The book's anim events say when a page has
-- turned over (turn_end) and when a backward turn reaches the page under it
-- (prev_page, PREV_CHAPTER)
--
-- The counter book plays the playlists of its anim scene instead. An anim has
-- passed its safezone once the scene's phase is past it, and is done once the
-- scene is back in the anim's base section

local Util <const> = NativeLib.Util
local BookAnimEvents <const> = NativeCatalog.BookAnimEvents

---@class Anims
---@field current string? The key of the anim playing, in Anims.list.
---@field startedAt integer The game time the current anim was set.
---@field events table<string, boolean> The anim events raised since last
--- consumed.
---@field scene integer? The counter book's anim scene; nil on the handheld.
---@field active boolean Whether the counter anim's playlist has been seen playing.
---@field rest string? The counter scene's base section when the current anim was
--- set.
---@field started boolean Whether the counter scene has left that section for the
--- current anim.
---@field traced string? The last traced state of the counter scene.
---@field stoppedAt integer The game time the last anim was forgotten.
local Anims = {
    current = nil,
    startedAt = 0,
    events = {},
    scene = nil,
    active = false,
    rest = nil,
    started = false,
    traced = nil,
    stoppedAt = 0,
}
NativeCatalog.Anims = Anims

-- The anims by name. `top` says whether the anim turns the top sheet (the page
-- flips towards the player), so the target spread goes on the top sheet rather
-- than the bottom one. `counterTop` is the counter scene's own `top`, where it
-- differs (the game's flags in shop_general, SHOP_CATALOG_INITIALIZE)
Anims.list = {
    open = {
        state = "MP_CATALOGUE_UNHOLSTER_S1",
        playlist = "PBL_ENTER",
        section = "BASE_INDEX",
        safezone = 0.26,
        top = true,
    },
    openToSection = {
        state = "MP_CATALOGUE_UNHOLSTER_S2",
        playlist = "PBL_ENTER_SECTION",
        section = "BASE_SECTION_R1",
        safezone = 0.26,
        top = true,
    },
    indexToSection = {
        state = "MP_CATALOGUE_SECT_NEXT_S1_TO_S2",
        playlist = "PBL_INDEX_2_SECTION",
        section = "BASE_SECTION_R1",
        safezone = 0.26,
        top = false,
        counterTop = true,
    },
    sectionToIndex = {
        state = "MP_CATALOGUE_SECT_PREV_S2_TO_S1",
        playlist = "PBL_SECTION_2_INDEX",
        section = "BASE_INDEX",
        safezone = 0.26,
        top = true,
        counterTop = false,
        backward = true,
    },
    next = {
        state = "MP_CATALOGUE_PAGE_NEXT_S2",
        playlist = "PBL_FLIP_L1",
        section = "BASE_SECTION_L1",
        safezone = 0.1,
        top = false,
    },
    previous = {
        state = "MP_CATALOGUE_PAGE_PREV_S2",
        playlist = "PBL_FLIP_R1",
        section = "BASE_SECTION_R1",
        safezone = 0.1,
        top = true,
        backward = true,
    },
    nextSection = {
        state = "MP_CATALOGUE_SECT_NEXT_S1_TO_S2",
        playlist = "PBL_SECTIONJUMP_L1",
        section = "BASE_SECTION_L1",
        safezone = 0.25,
        top = false,
    },
    previousSection = {
        state = "MP_CATALOGUE_SECT_PREV_S2_TO_S1",
        playlist = "PBL_SECTIONJUMP_R1",
        section = "BASE_SECTION_R1",
        safezone = 0.25,
        top = true,
        backward = true,
    },
    close = {
        state = "MP_CATALOGUE_HOLSTER_S1",
        playlist = "PBL_EXIT_INDEX",
        section = "",
        safezone = 0.7,
        top = false,
    },
    closeFromSection = {
        state = "MP_CATALOGUE_HOLSTER_S2",
        playlist = "PBL_EXIT_SECTION",
        section = "",
        safezone = 0.7,
        top = false,
    },
}

-- How long an anim may take before its events stop being waited for. The
-- counter's open anims may first walk the player to the counter
local TIMEOUT_MS <const> = 4000
local ENTER_TIMEOUT_MS <const> = 10000

-- The counter's open anims, which start with the player entering the scene
local ENTERS <const> = { open = true, openToSection = true }

--- Gets how long the current anim may take.
---@return integer timeout The time in ms.
local function getTimeout()
    if Anims.scene and ENTERS[Anims.current] then return ENTER_TIMEOUT_MS end
    return TIMEOUT_MS
end

--- Checks whether the counter anim's playlist plays, and remembers once it has.
---@return boolean
local function isPlaylistActive()
    local active = Util.IsTrue(IsAnimScenePlaybackListPhaseActive(Anims.scene, Anims.list[Anims.current].playlist))
    if active then
        Anims.active = true
    end

    return active
end

--- Checks whether the counter scene has left the section it rested in when the
--- anim was set. Until then it shows the last anim's rest, whatever its phase.
---@return boolean
local function hasLeftRest()
    if Anims.started then return true end
    if not Anims.rest or Anims.rest == "" or not Util.IsTrue(IsAnimSceneInSection(Anims.scene, Anims.rest, true)) then
        Anims.started = true
        Util.Trace(("The counter scene left its rest after %d ms."):format(GetGameTimer() - Anims.startedAt), {
            { "Section", tostring(Anims.rest) },
        })
    end

    return Anims.started
end

--- Traces the counter scene's state when it changes: whether the anim's playlist
--- plays, its phase in tenths and whether it is back at rest.
local function traceScene()
    local anim = Anims.list[Anims.current]
    local active = Util.IsTrue(IsAnimScenePlaybackListPhaseActive(Anims.scene, anim.playlist))
    local phase = math.floor((tonumber(GetAnimScenePhase(Anims.scene)) or 0.0) * 10.0) / 10.0
    local rest = anim.section ~= "" and Util.IsTrue(IsAnimSceneInSection(Anims.scene, anim.section, true))
    local state = ("%s active=%s phase=%.1f rest=%s"):format(anim.playlist, tostring(active), phase, tostring(rest))
    if state ~= Anims.traced then
        Anims.traced = state
        Util.Trace(("The counter scene changed after %d ms:"):format(GetGameTimer() - Anims.startedAt), {
            { "Playlist", anim.playlist },
            { "Active", tostring(active) },
            { "Phase", ("%.1f"):format(phase) },
            { "At Rest", tostring(rest) },
        })
    end
end

--- Sets a playlist on the counter scene and requests it again. A played playlist
--- is let go, and the scene ignores it until it loads again.
---@param playlist string The playlist's name.
function Anims.SetPlaylist(playlist)
    SetAnimScenePlayList(Anims.scene, playlist, true)
    RequestAnimScenePlayList(Anims.scene, playlist)
end

--- Checks whether the counter scene has a playlist loaded, and requests it when
--- not.
---@param playlist string The playlist's name.
---@return boolean
local function isPlaylistLoaded(playlist)
    if Util.IsTrue(IsAnimScenePlaybackListPhaseLoaded(Anims.scene, playlist)) then return true end

    RequestAnimScenePlayList(Anims.scene, playlist)
    return false
end

--- Checks whether an anim can play now: on the counter, once its playlist has
--- loaded (requesting it meanwhile). Always on the handheld.
---@param name string A key of Anims.list.
---@return boolean
function Anims.IsReady(name)
    if not Anims.scene then return true end
    return isPlaylistLoaded(Anims.list[name].playlist)
end

--- Reads the anim events fired on the player this frame.
---@param ped integer The player's ped.
function Anims.Poll(ped)
    for name, hash in pairs(BookAnimEvents) do
        if Util.IsTrue(HasAnimEventFired(ped, hash)) and not Anims.events[name] then
            Anims.events[name] = true
            Util.Trace(("The anim event '%s' fired."):format(name))
        end
    end
end

--- Checks whether an anim event fired since it was last consumed, and consumes it.
---@param name string The event's name, a key of BookAnimEvents.
---@return boolean
function Anims.Consume(name)
    local fired = Anims.events[name] == true
    Anims.events[name] = nil
    return fired
end

--- Plays an anim: an interaction state on the handheld book, a playlist of the
--- counter's scene. The counter's open anims enter the player into the scene.
---@param ped integer The player's ped.
---@param name string A key of Anims.list.
---@param started boolean? Whether the item interaction already plays it (the
--- open anims, which the task starts with).
function Anims.Play(ped, name, started)
    local anim = Anims.list[name]

    if Anims.current then
        Anims.rest = Anims.list[Anims.current].section
    end

    Anims.current = name
    Anims.startedAt = GetGameTimer()
    Anims.events = {}
    Anims.active = false
    Anims.started = false
    Anims.traced = nil

    if Anims.scene then
        Anims.SetPlaylist(anim.playlist)

        if ENTERS[name] then
            TaskEnterAnimScene(ped, Anims.scene, "player", anim.playlist, 1.48, true, 0, 20000, -1.0)
        elseif not Util.IsTrue(IsAnimSceneRunning(Anims.scene, false)) then
            StartAnimScene(Anims.scene)
        end

        Util.Trace(("Playing the anim '%s'."):format(name), { { "Playlist", anim.playlist } })
        return
    end

    if not started then
        Citizen.InvokeNative(0xB35370D5353995CB, ped, joaat(anim.state), 0.25) -- _SET_ITEM_INTERACTION_STATE
    end

    Util.Trace(("Playing the anim '%s'."):format(name), { { "State", anim.state } })
end

--- Forgets the current anim.
function Anims.Stop()
    if Anims.current then
        Anims.rest = Anims.list[Anims.current].section
    end

    Anims.current = nil
    Anims.stoppedAt = GetGameTimer()
    Anims.events = {}
    Anims.active = false
end

--- Checks whether the counter scene rests where the last anim left it, so it can
--- take the next one. Always true on the handheld.
---@return boolean
function Anims.IsAtRest()
    if not Anims.scene or not Anims.rest or Anims.rest == "" then return true end
    if GetGameTimer() - Anims.stoppedAt > TIMEOUT_MS then return true end
    return Util.IsTrue(IsAnimSceneInSection(Anims.scene, Anims.rest, true))
end

--- Checks whether an anim turns the top sheet, on this book.
---@param anim table An entry of Anims.list.
---@return boolean
function Anims.IsTopTurn(anim)
    if Anims.scene and anim.counterTop ~= nil then return anim.counterTop end
    return anim.top
end

--- Checks whether the current anim has passed the point where the pages under it
--- may change: turn_end on the handheld, the safezone phase on the counter.
---@return boolean
function Anims.HasPassedSafezone()
    if not Anims.current then return true end
    if GetGameTimer() - Anims.startedAt > getTimeout() then return true end
    if Anims.scene then
        -- The scene may still report the last playlist's phase on the frame the
        -- playlist is set
        if GetGameTimer() == Anims.startedAt then return false end

        traceScene()
        if not hasLeftRest() then return false end
        if not isPlaylistActive() then return Anims.active end
        return GetAnimScenePhase(Anims.scene) > Anims.list[Anims.current].safezone
    end

    return Anims.Consume("turnEnd")
end

--- Checks whether a backward turn has reached the page under the one turning back.
--- Only the handheld waits for it; the counter's sheets change at the safezone.
---@return boolean
function Anims.HasReachedPrevious()
    if Anims.scene then return true end
    if Anims.Consume("previousChapter") or Anims.Consume("previousPage") then return true end
    return GetGameTimer() - Anims.startedAt > TIMEOUT_MS
end

--- Checks whether the current anim still plays: its interaction state on the
--- handheld, its playlist and section on the counter.
---@param ped integer The player's ped.
---@return boolean
function Anims.IsPlaying(ped)
    if not Anims.current then return false end
    if GetGameTimer() - Anims.startedAt > getTimeout() then return false end
    if Anims.scene then
        traceScene()
        if not hasLeftRest() then return true end
        if not isPlaylistActive() then return not Anims.active end
        local section = Anims.list[Anims.current].section
        return section == "" or not Util.IsTrue(IsAnimSceneInSection(Anims.scene, section, true))
    end

    local state = GetItemInteractionState(ped)
    return state == 0 or Util.ToUnsigned(state) == Util.GetHash(Anims.list[Anims.current].state)
end

--- Gets the anim of a turn from one page to another, as the game picks it.
---@param from integer The page the book is on.
---@param to integer The page it turns to.
---@return string name A key of Anims.list.
function Anims.GetTurnAnim(from, to)
    local fromSpread = from // 2
    local toSpread = to // 2
    if toSpread > fromSpread then
        if fromSpread == 0 then return "indexToSection" end
        if toSpread - fromSpread > 1 then return "nextSection" end
        return "next"
    end

    if toSpread == 0 then return "sectionToIndex" end
    if fromSpread - toSpread > 1 then return "previousSection" end
    return "previous"
end
