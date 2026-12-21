-- A mission briefing on the game's mission info screen. The game shows the screen
-- while the player waits for a story mission to start: the mission's name, its
-- type, its map card, what it is about and how many players it takes, with a
-- Show Info prompt that shows and hides it. The lobby shows more at the right: a
-- start timer, the posse's count and the player's weapon, with a Ready Up prompt.
-- native-missioninfo only shows the screen; the mission, the countdown and what
-- Ready Up does are all here

local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Config <const> = ExampleMissioninfo.Config

-- The game's sound for showing and hiding the screen
local SOUND <const> = "show_info"
local SOUNDSET <const> = "RDRO_COOP_Matchmaking_Sounds"

-- How often the lobby's timers are written while they count down
local TICK_MS <const> = 250

---@class Briefing
---@field lobby boolean Whether the screen shows the lobby's panel.
---@field ready boolean Whether the player pressed Ready Up.
---@field endsAt integer? When the lobby's countdown ends, in GetSystemTime ms.
---@field run integer The current countdown's number: a new one stops the one
--- before.
---@field overrides table Keys /missioninfo set or cleared, which the briefing
--- leaves alone until the screen closes: key -> value, or NativeMissionInfo.unset
--- for one given back to its default.
---@field written table What the briefing last wrote to each key, so a key is
--- written only when it changes.
local Briefing = {
    lobby = false,
    ready = false,
    endsAt = nil,
    run = 0,
    overrides = {},
    written = {},
}
ExampleMissioninfo.Briefing = Briefing

--- Gets one of the example's texts, read when it shows so it follows the
--- language.
---@param key string The text's key in locales/en.lua.
---@param values table? The values for its placeholders.
---@return table text
local function getText(key, values)
    return Text.GetText(key, values)
end

--- Plays the game's sound for the screen, when the config wants it.
local function playSound()
    if not Config.playSounds then return end
    PlaySoundFrontend(SOUND, SOUNDSET, true, 0)
end

--- Gets how many players are in the posse: the player, and one more once ready,
--- as a stand-in for the rest of a posse.
---@return integer count
local function getPosseCount()
    return Briefing.ready and 2 or 1
end

--- Writes the briefing's keys that changed since it last wrote them. A key
--- /missioninfo set or cleared stays as it was set.
---@param patch table Key -> value.
local function write(patch)
    local changed = {}
    for key, value in pairs(patch) do
        if Briefing.overrides[key] == nil and Briefing.written[key] ~= value then
            changed[key] = value
            Briefing.written[key] = value
        end
    end

    if next(changed) then
        NativeMissionInfo.GetScreen():Update(changed)
    end
end

--- Gets the lobby's lines that change with Ready Up: the prompt, the footer and
--- the posse's count.
---@return table values
local function getReadyLines()
    return {
        readyText = getText(Briefing.ready and "lobby.notReady" or "lobby.ready"),
        footer = Briefing.ready and getText("lobby.readyFooter") or getText("mission.footer"),
        teamCount = getText("lobby.teamCount", {
            count = getPosseCount(),
            max = Config.maxPlayers,
        }),
    }
end

--- Sets the lobby's lines that change with Ready Up.
local function setReadyLines()
    write(getReadyLines())
end

--- Gets every key of the screen as the briefing sets it: the mission at the left,
--- and the lobby's panel at the right when it shows.
---@return table values
function Briefing.GetValues()
    local values = {
        title = getText("mission.title"),
        subtitle = getText("mission.subtitle"),
        image = Config.image,
        description = getText("mission.description"),
        players = getText("mission.players", { min = Config.minPlayers, max = Config.maxPlayers }),
        footer = getText("mission.footer"),
        readyVisible = Briefing.lobby,
        readyEnabled = Briefing.lobby,
        profileVisible = Briefing.lobby,
        sideVisible = Briefing.lobby,
        walletVisible = Briefing.lobby,
        ammoVisible = Briefing.lobby,
        ammoClip = Config.ammoClip,
        ammoReserve = Config.ammoReserve,
        startTimerVisible = true,
        startTimerText = getText("lobby.startTimer"),
        startTimerEnabled = Briefing.lobby,
        lockTimerText = getText("lobby.lockTimer"),
        lockTimerVisible = Briefing.lobby,
        lockTimerEnabled = Briefing.lobby,
        teamName = getText("lobby.team"),
        queueVisible = false,
        queueText = getText("lobby.queue"),
    }
    for key, value in pairs(getReadyLines()) do
        values[key] = value
    end

    return values
end

--- Sets every key of the screen for the briefing, all of them again.
function Briefing.Set()
    Briefing.written = {}
    write(Briefing.GetValues())
end

--- Sets one key for /missioninfo set, or clears it with NativeMissionInfo.unset:
--- the briefing leaves it so until the screen closes.
---@param key string The key.
---@param value any The value, or NativeMissionInfo.unset.
---@return boolean ok
function Briefing.Override(key, value)
    local written = value
    if value == NativeMissionInfo.unset then
        written = nil
    end

    local ok = NativeMissionInfo.GetScreen():Set(key, written)
    if ok then
        Briefing.overrides[key] = value
    end

    return ok
end

--- Gives one key back to the briefing's value, for /missioninfo reset: the key's
--- default when the briefing doesn't set it.
---@param key string The key.
---@return boolean ok
function Briefing.Reset(key)
    Briefing.overrides[key] = nil
    local value = Briefing.GetValues()[key]
    Briefing.written[key] = value
    return NativeMissionInfo.GetScreen():Set(key, value)
end

--- Writes the time left on the start timer, and on the lock timer, which runs out
--- a little before it: the posse can't change after that.
local function setTime()
    local leftSeconds = math.ceil(math.max(0, (Briefing.endsAt or 0) - GetSystemTime()) / 1000)
    local lockSeconds = math.max(0, leftSeconds - Config.lockBeforeSeconds)
    write({
        startTimerTime = Format.Timer(leftSeconds),
        lockTimerTime = Format.Timer(lockSeconds),
        lockTimerEnabled = lockSeconds > 0,
    })
end

--- Counts the lobby's start timer down while the screen shows, and closes the
--- screen when it ends, as the mission would start then.
local function countDown()
    Briefing.run = Briefing.run + 1
    local run = Briefing.run
    Briefing.endsAt = GetSystemTime() + Config.countdownSeconds * 1000
    CreateThread(function()
        while Briefing.run == run and NativeMissionInfo.IsOpen() do
            setTime()
            if GetSystemTime() >= Briefing.endsAt then
                NativeMissionInfo.Close()
                return
            end

            Wait(TICK_MS)
        end
    end)
end

--- Shows the briefing, or hides it when it shows, as the game's Show Info prompt
--- does.
---@param lobby boolean Whether to show the lobby's panel too.
function Briefing.Toggle(lobby)
    if NativeMissionInfo.IsOpen() then
        NativeMissionInfo.Close()
        playSound()
        return
    end

    Briefing.lobby = lobby == true
    Briefing.ready = false
    Briefing.Set()

    local ok, reason = NativeMissionInfo.Open()
    if not ok then
        print(("[ExampleMissioninfo] The mission info screen didn't open: %s."):format(tostring(reason)))
        return
    end

    playSound()
    if Briefing.lobby then
        countDown()
    end
end

-- Ready Up readies the player, or takes it back. Once ready, the start timer
-- runs down faster, as a lobby starts sooner once everyone is ready
NativeMissionInfo.AddEventHandler("readyUp", function()
    Briefing.ready = not Briefing.ready
    setReadyLines()

    local readyEndsAt = GetSystemTime() + Config.readyCountdownSeconds * 1000
    if Briefing.ready and Briefing.endsAt and readyEndsAt < Briefing.endsAt then
        Briefing.endsAt = readyEndsAt
    end
end)

-- The profile prompt has no profile to show in RedM, so it shows the player's
-- name in the footer instead
NativeMissionInfo.AddEventHandler("profile", function(event)
    event.screen:SetFooter(GetPlayerName(PlayerId()))
end)

-- The countdown stops when the screen closes, and the keys /missioninfo set go
-- back to the briefing's the next time it shows. F8 says why it closed
NativeMissionInfo.AddEventHandler("closed", function(event)
    Briefing.run = Briefing.run + 1
    Briefing.endsAt = nil
    Briefing.overrides = {}
    print(("[ExampleMissioninfo] The mission info screen closed: %s%s."):format(tostring(event.reason), event.interrupt and (" (%s)"):format(tostring(event.interrupt)) or ""))
end)
