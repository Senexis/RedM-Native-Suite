-- The playstyle: Offensive or Defensive, as Red Dead Online runs it. Going
-- Defensive takes a delay while the icon pulses, Defensive sets the game's passive
-- flag, leaving it takes a delay too, and hurting another player revokes it: the
-- icon shows red for a moment, then hides. native-playstyle only shows the icon;
-- every step here sets its keys. The server keeps every player's mode in their
-- state bag, from what this client reports

local Util <const> = NativeLib.Util
local GameEvents <const> = NativeLib.GameEvents
local Prompts <const> = NativeLib.Prompts
local Config <const> = ExamplePlaystyle.Config

---@class ExamplePlaystyle
---@field mode string The mode: "offensive", "enabling", "defensive", "disabling"
--- or "revoked".
---@field endsAt integer? When the mode's delay ends (game timer ms), while one
--- runs.
---@field passive boolean Whether we set the game's passive flag.
---@field blocked boolean Whether switches are stopped (/playstyle block).
ExamplePlaystyle.mode = "offensive"
ExamplePlaystyle.endsAt = nil
ExamplePlaystyle.passive = false
ExamplePlaystyle.blocked = false

-- Each mode: the icon's state (nil hides it), whether the passive flag is on, the
-- mode its delay ends in, and the mode it is kept as for the next session
local MODES <const> = {
    offensive = { passive = false, keep = "offensive" },
    enabling = { icon = "pending", passive = false, next = "defensive", keep = "offensive" },
    defensive = { icon = "defensive", passive = true, keep = "defensive" },
    disabling = { icon = "pending", passive = true, next = "offensive", keep = "defensive" },
    revoked = { icon = "revoked", passive = false, next = "offensive", keep = "offensive" },
}

-- The modes in which an attack revokes Defensive
local REVOCABLE <const> = { enabling = true, defensive = true, disabling = true }

-- Where a request goes from each mode: target normally, instant with the instant
-- option (nil when nothing changes), and whether it cancels the way the mode was
-- going
local TO_DEFENSIVE <const> = {
    offensive = { target = "enabling", instant = "defensive" },
    revoked = { target = "enabling", instant = "defensive" },
    enabling = { instant = "defensive" },
    defensive = {},
    disabling = { target = "defensive", instant = "defensive", cancel = true },
}

local TO_OFFENSIVE <const> = {
    offensive = {},
    revoked = {},
    enabling = { target = "offensive", instant = "offensive", cancel = true },
    defensive = { target = "disabling", instant = "offensive" },
    disabling = { instant = "offensive" },
}

-- The KVP key the playstyle is kept under for the next session
local KEEP_KVP <const> = "example_playstyle:mode"

-- The game's event queue the damage event is raised on, and how many 8-byte fields
-- its data has: the damaged entity, the one that did it, the weapon, the ammo, the
-- damage, and where
local EVENT_GROUP <const> = 0
local DAMAGE_EVENT_FIELDS <const> = 9

-- The handlers told of each change
local changeHandlers = {}

--- Checks whether the player counts as Defensive: the passive flag is on.
---@return boolean
function ExamplePlaystyle.IsDefensive()
    return MODES[ExamplePlaystyle.mode].passive
end

--- Gets the mode and, while a delay runs, the ms left.
---@return string mode
---@return integer? msLeft
function ExamplePlaystyle.GetMode()
    if not ExamplePlaystyle.endsAt then return ExamplePlaystyle.mode, nil end
    return ExamplePlaystyle.mode, math.max(0, ExamplePlaystyle.endsAt - GetGameTimer())
end

--- Listens to every change of the mode.
---@param handler fun(event: table) Gets { mode, previous, reason }.
function ExamplePlaystyle.OnChange(handler)
    changeHandlers[#changeHandlers + 1] = handler
end

--- Gets how long a mode's delay lasts.
---@param mode string The mode.
---@return integer? delayMs Nil for a mode without one.
local function getDelayMs(mode)
    if mode == "enabling" then return Config.enableDelayMs end
    if mode == "disabling" then return Config.disableDelayMs end
    if mode == "revoked" then return Config.revokedShowMs end
    return nil
end

--- Posts the ticker and plays the sound of a step, as the game does.
---@param mode string The mode the step goes to.
---@param previous string The mode it comes from.
local function announce(mode, previous)
    -- Coming back from a revoke is quiet, as in the game
    if mode == "offensive" and previous == "revoked" then return end

    if Config.tickers then
        local delayMs = getDelayMs(mode)
        NativePlaystyle.PostTicker(mode, delayMs and delayMs / 1000 or nil)
    end

    local sounds = Config.sounds or {}
    local sound = (mode == "defensive" and sounds.enabled) or (mode == "offensive" and sounds.disabled) or nil
    if sound then
        Prompts.PlaySound(sound[1], sound[2])
    end
end

--- Sets the game's passive flag when the config lets us and it changes.
---@param passive boolean
local function setPassive(passive)
    if not Config.setPassive or ExamplePlaystyle.passive == passive then return end

    ExamplePlaystyle.passive = passive
    NetworkSetPlayerIsPassive(passive)
end

--- Reads this frame's damage events and revokes Defensive when the player hurt
--- another player.
local function readAttacks()
    local ped = PlayerPedId()
    local attacked = false
    GameEvents.ForEach(EVENT_GROUP, "EVENT_ENTITY_DAMAGED", DAMAGE_EVENT_FIELDS, function(view)
        local victim = view:GetInt32(0)
        if view:GetInt32(8) == ped and victim ~= ped and IsPedAPlayer(victim) then
            attacked = true
        end
    end)

    if attacked and REVOCABLE[ExamplePlaystyle.mode] then
        ExamplePlaystyle.Revoke("attack")
    end
end

--- Checks whether the loop has work: a delay runs, or attacks may revoke Defensive.
---@return boolean
local function needsLoop()
    return ExamplePlaystyle.endsAt ~= nil or (Config.revokeOnAttack and REVOCABLE[ExamplePlaystyle.mode] == true)
end

local startLoop = Util.CreateLoop("playstyle", needsLoop, function()
    if Config.revokeOnAttack and REVOCABLE[ExamplePlaystyle.mode] then
        readAttacks()
    end

    local endsAt = ExamplePlaystyle.endsAt
    if endsAt and GetGameTimer() >= endsAt then
        local nextMode = MODES[ExamplePlaystyle.mode].next
        ExamplePlaystyle.SetMode(nextMode, ExamplePlaystyle.mode == "revoked" and "expired" or "timer")
    end
end, 0)

--- Shows the mode on the passive icon: the state goes with every visible mode; a
--- hidden one keeps its last state, so it never flashes in another.
function ExamplePlaystyle.ShowIcon()
    local state = MODES[ExamplePlaystyle.mode].icon
    local icon = NativePlaystyle.GetIcon()
    if state then
        icon:SetState(state)
        icon:SetVisible(true)
    else
        icon:SetVisible(false)
    end
end

--- Moves to a mode: the icon, the passive flag, the delay, the ticker and sound,
--- the server and the change handlers.
---@param mode string The mode.
---@param reason string Why: "request", "timer", "cancel", "revoke", "attack",
--- "server", "restore" or "expired".
---@param silent boolean? No ticker and no sound.
function ExamplePlaystyle.SetMode(mode, reason, silent)
    local previous = ExamplePlaystyle.mode
    local definition = MODES[mode]
    local delayMs = getDelayMs(mode)

    ExamplePlaystyle.mode = mode
    ExamplePlaystyle.endsAt = delayMs and GetGameTimer() + delayMs or nil
    setPassive(definition.passive)
    ExamplePlaystyle.ShowIcon()
    if not silent and reason ~= "cancel" then
        announce(mode, previous)
    end

    if Config.remember then
        SetResourceKvp(KEEP_KVP, definition.keep)
    end

    TriggerServerEvent(ExamplePlaystyle.NAME .. ":mode", mode)
    Util.Trace("The playstyle changed:", {
        { "Mode", mode },
        { "Previous", previous },
        { "Reason", reason },
    })

    local event = { mode = mode, previous = previous, reason = reason }
    for _, handler in ipairs(changeHandlers) do
        handler(event)
    end

    if needsLoop() then
        startLoop()
    end
end

--- Asks for Defensive or Offensive. From a mode on its way to the other, it cancels
--- that way.
---@param defensive boolean True for Defensive.
---@param options table? instant (skips the delay), silent (no ticker or sound),
--- force (goes through /playstyle block) and reason ("request" by default).
---@return boolean ok
---@return string? reason "already" or "blocked" when nothing changed.
function ExamplePlaystyle.SetDefensive(defensive, options)
    options = options or {}
    local step = (defensive and TO_DEFENSIVE or TO_OFFENSIVE)[ExamplePlaystyle.mode]
    local target = options.instant and step.instant or step.target
    if not target then return false, "already" end
    if ExamplePlaystyle.blocked and not options.force then return false, "blocked" end

    ExamplePlaystyle.SetMode(target, step.cancel and "cancel" or options.reason or "request", options.silent)
    return true
end

--- Takes Defensive away: the icon shows red for a moment, then hides.
---@param reason string? "revoke" by default, "attack" when an attack did it,
--- "server" from the server.
---@return boolean revoked False from a mode without Defensive.
function ExamplePlaystyle.Revoke(reason)
    if not REVOCABLE[ExamplePlaystyle.mode] then return false end

    ExamplePlaystyle.SetMode("revoked", reason or "revoke")
    return true
end

--- Puts back the playstyle kept from the last session, without a delay, ticker or
--- sound, and tells the server the mode either way.
local function restore()
    if Config.remember and GetResourceKvpString(KEEP_KVP) == "defensive" then
        ExamplePlaystyle.SetMode("defensive", "restore", true)
        return
    end

    TriggerServerEvent(ExamplePlaystyle.NAME .. ":mode", ExamplePlaystyle.mode)
end

-- When native-playstyle starts, only the server needs the mode again: the icon
-- keys stay set on this side
NativePlaystyle.AddEventHandler("start", function()
    TriggerServerEvent(ExamplePlaystyle.NAME .. ":mode", ExamplePlaystyle.mode)
end)

-- The server's switches: options.force goes through /playstyle block
RegisterNetEvent(ExamplePlaystyle.NAME .. ":setDefensive", function(defensive, options)
    options = type(options) == "table" and options or {}
    ExamplePlaystyle.SetDefensive(defensive == true, {
        instant = options.instant == true,
        force = options.force == true,
        reason = "server",
    })
end)

RegisterNetEvent(ExamplePlaystyle.NAME .. ":revoke", function()
    ExamplePlaystyle.Revoke("server")
end)

-- Leave no passive flag behind; native-playstyle hides the icon we set itself
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        setPassive(false)
    end
end)

CreateThread(restore)
