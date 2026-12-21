-- The death example: when the player dies, the death screen shows who killed them
-- and how, with Red Dead Online's prompts, and the Respawn prompt brings them
-- back. The rules are ExampleDeath.Death (client/death.lua); native-death only
-- shows the screen and sends the prompts' events, through NativeDeath from
-- @native-death/client/api.lua. /death shows the screen without dying:
--   /death show [player|npc|animal|fall|self]   a sample death
--   /death kill                                 dies, to see the real thing
--   /death hide                                 hides the screen

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Config <const> = ExampleDeath.Config
local Causes <const> = ExampleDeath.Causes
local Death <const> = ExampleDeath.Death

-- What /death can do, for its usage line
local USAGE <const> = "/death show [player|npc|animal|fall|self] | kill | hide"

-- The sample deaths /death show plays: the killer's kind and the weapon
local SAMPLES <const> = {
    player = { kind = "player", weapon = `WEAPON_REVOLVER_CATTLEMAN` },
    npc = { kind = "npc", weapon = `WEAPON_REPEATER_CARBINE` },
    animal = { kind = "animal", weapon = `WEAPON_BEAR` },
    fall = { kind = "none", weapon = `WEAPON_FALL`, killedBySelf = true },
    self = { kind = "none", weapon = `WEAPON_THROWN_DYNAMITE`, killedBySelf = true },
}

-- The other players' deaths we already counted, by server id, until they live
-- again
local counted = {}

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleDeath] " .. text)
end

--- Turns RedM's spawnmanager auto spawn off. Runs on every death too, since
--- other resources such as basic-gamemode turn it back on.
---@param quiet boolean Whether to say nothing when it can't.
local function takeOverRespawn(quiet)
    if not Config.takeOverRespawn or GetResourceState("spawnmanager") ~= "started" then return end

    local ok = pcall(function()
        exports.spawnmanager:setAutoSpawn(false)
    end)
    if not ok and not quiet then
        say("Couldn't turn spawnmanager's auto spawn off; it may respawn the player first.")
    end
end

--- Looks for the player's death, and counts the other players the player killed.
local function check()
    local ped = PlayerPedId()
    local dead = Util.IsTrue(IsEntityDead(ped))
    -- A death while a sample shows replaces the sample
    if dead and not (Death.current and Death.current.real) then
        takeOverRespawn(true)
        local death = Death.Read(ped)
        Death.CountDeath(death)
        Death.Show(death, true)
    elseif not dead and Death.current and Death.current.real then
        say("The player is alive again without the Respawn prompt: another resource (such as spawnmanager) brought them back.")
        Death.Clear()
    end

    -- Count each other player who died by our hand once, until they live again
    for _, player in ipairs(GetActivePlayers()) do
        local other = GetPlayerPed(player)
        local serverId = GetPlayerServerId(player)
        if other ~= ped and Util.IsTrue(IsEntityDead(other)) then
            if not counted[serverId] and GetPedSourceOfDeath(other) == ped then
                Death.CountKill(serverId)
            end

            counted[serverId] = true
        else
            counted[serverId] = nil
        end
    end
end

--- Shows a sample death without dying, as /death show does.
---@param kind string? A key of SAMPLES; "player" when nil.
local function showSample(kind)
    local sample = SAMPLES[kind or "player"]
    if not sample then
        say(USAGE)
        return
    end

    local death = {
        kind = sample.kind,
        weapon = sample.weapon,
        killedBySelf = sample.killedBySelf == true,
        killerPed = PlayerPedId(),
    }
    if sample.kind == "player" then
        death.name = Text.Translate("sample.killer")
        death.posse = Text.Translate("sample.posse")
        Death.kills[0] = 2
        Death.deaths[0] = 3
        death.serverId = 0
    elseif sample.kind == "npc" then
        death.name = Causes.GetText("DEATH_SCREEN_KILLER_STRANGER") or ""
    end

    Death.Show(death, false)
end

-- ===================================================================
-- The Prompts' Events
-- ===================================================================

NativeDeath.AddEventHandler("respawn", function()
    Death.Respawn()
end)

NativeDeath.AddEventHandler("switchRespawn", function()
    Death.SwitchRespawn()
end)

for _, name in ipairs({ "parley", "pressCharges", "feud" }) do
    NativeDeath.AddEventHandler(name, function(event)
        say(("%s used."):format(event.name))
        Death.UseKillerPrompt(event.name)
    end)
end

-- ===================================================================
-- Start
-- ===================================================================

-- Take respawning over from RedM's spawnmanager, which brings the player back by
-- itself otherwise
takeOverRespawn(false)

-- Stop an ink effect a sample left on screen when this resource stopped before
-- it could clear it (only a crash gets past the stop handler below)
Death.StopInk()

-- The ink effect isn't the screen's: native-death takes the screen and the
-- prompts down when this resource stops, the ink is this resource's to stop
AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end

    Death.StopInk()
end)

CreateThread(function()
    while true do
        check()
        Wait(Config.checkIntervalMs)
    end
end)

RegisterCommand("death", function(_, arguments)
    local action = arguments[1]
    if action == "show" then
        showSample(arguments[2])
    elseif action == "kill" then
        SetEntityHealth(PlayerPedId(), 0)
    elseif action == "hide" then
        Death.Clear()
    else
        say(USAGE)
    end
end, false)
