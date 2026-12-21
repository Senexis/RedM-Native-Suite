-- Red Dead Online's death screen, as the game fills it when the player dies:
--   killed by another player: "Killed by" over the killer's name and posse, how
--   they died, and the kills and deaths between the two; Parley, Press Charges
--   and Feud offered, with the parley hint over the screen
--   killed by someone else: "Killed by" over Stranger, and how
--   killed by an animal, a fall or themselves: only how, without the lines
-- The screen opens on the kill cam, looking at the killer, and closes when the
-- cam is done; the Respawn prompt fills by itself, Toggle Respawn switches
-- between nearby and the camp. native-death only shows all of it: noticing the
-- death, the tally and the respawn happen here

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Config <const> = ExampleDeath.Config
local Causes <const> = ExampleDeath.Causes

-- The ink effect the game plays over the screen while the kill cam's photo runs
local INK_EFFECT <const> = "MP_DeathInk_Color00"

-- Every ink effect the game's death screen plays, one per killer color: the
-- game's reset stops all of them. The ink stays on screen until it is stopped,
-- and the kill cam has no native that ends it, so stopping the ink is all the
-- cleanup there is
local INK_EFFECTS <const> = {
    "MP_DeathInk_Color00",
    "MP_DeathInk_Color01",
    "MP_DeathInk_Color02",
    "MP_DeathInk_Color03",
    "MP_DeathInk_Color04",
    "MP_DeathInk_Color05",
    "MP_DeathInk_Color06",
    "MP_DeathInk_Color07",
    "MP_DeathInk_Color08",
    "MP_DeathInk_Color09",
    "MP_DeathInk_Color10",
}

-- How long the kill cam's photo is waited for before the screen shows anyway,
-- and how long the screen shows at most (the game's script gives up after 20 s)
local KILL_CAM_WAIT_MS <const> = 3000
local SCREEN_MAX_MS <const> = 20000

-- How long the fade around the respawn takes
local FADE_MS <const> = 500

-- The bone the game reports for a shot to the head (SKEL_Head)
local HEAD_BONE <const> = 21030

-- Where Toggle Respawn can send the player, in the order it cycles, with the
-- Respawn prompt's text for each
local RESPAWN_TEXTS <const> = {
    nearby = "SPEC_CAM_SPWN_CLOSE",
    camp = "SPEC_CAM_SPWN_CAMP",
}

-- The prompts a player's killer offers
local KILLER_PROMPTS <const> = { "parley", "pressCharges", "feud" }

---@class Death
---@field run integer The current death's number: a new one stops the one before.
---@field current table? The death on screen: real (the player is dead), position,
--- heading, killer, killerPed and the respawn choices.
---@field choice integer The respawn choice the Respawn prompt shows.
---@field kills table<integer, integer> The kills the player made of each player,
--- by server id, this session.
---@field deaths table<integer, integer> The player's deaths to each player, by
--- server id, this session.
local Death = {
    run = 0,
    current = nil,
    choice = 1,
    kills = {},
    deaths = {},
}
ExampleDeath.Death = Death

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleDeath] " .. text)
end

--- Gets one of the example's texts now.
---@param key string The text's key in locales/en.lua.
---@param values table? The values for its placeholders.
---@return string text
local function translate(key, values)
    return Text.ToString(Text.GetText(key, values))
end

--- Gets a game text, in the woman's version when she is one and the game has it.
---@param key string The text key.
---@param female boolean Whether the player is a woman.
---@return string text "" when the game has neither.
local function getGendered(key, female)
    return Causes.GetGendered(key, female) or ""
end

--- Gets where the Respawn prompt can send the player, nearby first.
---@return string[] choices
local function getChoices()
    if Config.camp then return { "nearby", "camp" } end
    return { "nearby" }
end

-- ===================================================================
-- Reading a Death
-- ===================================================================

--- Reads who killed a ped and how: the killer's kind ("player", "npc", "animal"
--- or "none"), the killer's ped and player, the weapon, and whether it was a
--- headshot, a lasso drag or the player's own doing.
---@param ped integer The dead ped.
---@return table death
function Death.Read(ped)
    local killerPed = GetPedSourceOfDeath(ped)
    local death = {
        weapon = GetPedCauseOfDeath(ped),
        killerPed = killerPed,
        killedBySelf = killerPed == ped or killerPed == 0,
        lassoed = Util.IsTrue(IsPedLassoed(ped)),
        kind = "none",
    }

    local hasBone, bone = GetPedLastDamageBone(ped)
    death.headshot = Util.IsTrue(hasBone) and bone == HEAD_BONE

    if death.killedBySelf or not DoesEntityExist(killerPed) or not IsEntityAPed(killerPed) then
        return death
    end

    if Util.IsTrue(IsPedAPlayer(killerPed)) then
        local player = NetworkGetPlayerIndexFromPed(killerPed)
        death.kind = "player"
        death.name = GetPlayerName(player)
        death.serverId = GetPlayerServerId(player)
    elseif Util.IsTrue(GetIsAnimal(killerPed)) then
        death.kind = "animal"
    else
        death.kind = "npc"
        death.name = Causes.GetText("DEATH_SCREEN_KILLER_STRANGER") or ""
    end

    return death
end

-- ===================================================================
-- The Screen
-- ===================================================================

--- Fills the screen for a death, as the game fills it: the killer's lines for a
--- person, only the cause for anything else.
---@param death table The death, as Death.Read reads it.
local function fillScreen(death)
    local female = not Util.IsTrue(IsPedMale(PlayerPedId()))
    local person = death.kind == "player" or death.kind == "npc"
    local kills = death.serverId and Death.kills[death.serverId] or 0
    local deaths = death.serverId and Death.deaths[death.serverId] or 0
    NativeDeath.GetScreen():Update({
        action = person and getGendered("DEATH_SCREEN_KILLED_BY", female) or "",
        opponent = person and death.name or "",
        posse = death.posse or "",
        cause = Causes.GetLine(death, female),
        kills = kills,
        deaths = deaths,
        ratioVisible = kills > 0 or deaths > 0,
        opponentLines = person,
        posseLines = person,
        causeLines = person,
        helpText = "",
        helpTextVisible = false,
    })
end

--- Shows the parley hint over the screen for a while, as the game shows its help
--- text when another player killed the player.
---@param run integer The death's number.
---@param name string The killer's name.
local function showHint(run, name)
    local hint = Causes.GetText("PARLEY_GENERIC_CHALLENGED_DEATHSCREEN_MEMBER_HELP")
    if not hint then return end

    NativeDeath.GetScreen():Update({
        helpText = Text.FillNumbered(hint, name),
        helpTextVisible = true,
    })
    CreateThread(function()
        Wait(Config.hintMs)
        if Death.run == run then
            NativeDeath.GetScreen():SetHelpTextVisible(false)
        end
    end)
end

--- Shows Respawn, Toggle Respawn when there is more than one place to go, and
--- the killer's prompts. native-death holds them until the screen shows.
---@param death table The death.
local function showPrompts(death)
    Death.choice = 1
    local respawnText = RESPAWN_TEXTS[getChoices()[1]]
    NativeDeath.GetPrompt("respawn"):Update({
        text = NativeDeath.GetGameText(respawnText),
        mode = "autoFill",
        visible = true,
    })
    NativeDeath.GetPrompt("switchRespawn"):SetVisible(#getChoices() > 1)

    for _, name in ipairs(KILLER_PROMPTS) do
        NativeDeath.GetPrompt(name):SetVisible(death.kind == "player" and Config[name] == true)
    end
end

--- Brings the player back nearby when they are still dead a while after the
--- screen showed, so a Respawn prompt that never fills can't leave them dead.
---@param run integer The death's number.
local function respawnLate(run)
    Wait(Config.respawnFallbackMs)
    if Death.run ~= run or not Death.current or not Death.current.real then return end
    if not Util.IsTrue(IsEntityDead(PlayerPedId())) then return end

    say("The Respawn prompt didn't bring the player back in time; respawning nearby.")
    Death.choice = 1
    Death.Respawn()
end

--- Shows the screen, and with it the prompts native-death held back for it, and
--- starts the late respawn of a real death.
---@param run integer The death's number.
---@param real boolean Whether the player is dead.
local function showScreen(run, real)
    Death.current.shownAt = GetGameTimer()
    NativeDeath.GetScreen():SetVisible(true)
    if real and Config.respawnFallbackMs then
        CreateThread(function()
            respawnLate(run)
        end)
    end
end

--- Shows the screen once the kill cam, looking at the killer, takes its photo.
--- A real death's screen hides when the cam is done; a sample stays.
---@param run integer The death's number.
---@param death table The death.
---@param real boolean Whether the player is dead.
local function showOnKillCam(run, death, real)
    local started = GetGameTimer()
    local target = death.kind ~= "none" and death.killerPed or PlayerPedId()
    Citizen.InvokeNative(0x2F994CC29CAA9D22, target) -- _CREATE_KILL_CAM
    local ready = Util.WaitFor(function()
        return Util.IsTrue(Citizen.InvokeNative(0x6DFD37E586D4F44F)) -- _0x6DFD37E586D4F44F
    end, KILL_CAM_WAIT_MS)
    if Death.run ~= run then return end

    if ready then
        say(("The kill cam's photo was ready after %d ms."):format(GetGameTimer() - started))
    else
        say(("The kill cam took no photo in %d ms; showing the screen anyway."):format(KILL_CAM_WAIT_MS))
    end

    showScreen(run, real)
    AnimpostfxPlay(INK_EFFECT)
    if not real then return end

    -- Hide the screen when the cam is done, or after the game's longest time
    local shown = GetGameTimer()
    Util.WaitFor(function()
        return Death.run ~= run or Util.IsTrue(Citizen.InvokeNative(0x80D7A3E39B120BC4)) -- _0x80D7A3E39B120BC4
    end, SCREEN_MAX_MS)
    if Death.run ~= run then return end

    say(("The screen hid after %d ms."):format(GetGameTimer() - shown))
    NativeDeath.GetScreen():SetVisible(false)
    Death.StopInk()
end

--- Shows the death screen for a death, with its prompts, which native-death
--- shows once the screen does.
---@param death table The death, as Death.Read reads it.
---@param real boolean Whether the player is dead: false shows it as a sample.
function Death.Show(death, real)
    -- Take down a screen that shows, so its prompts wait for the new one and
    -- Respawn fills from empty
    if Death.current then
        Death.Clear()
    end

    Death.run = Death.run + 1
    local run = Death.run
    local ped = PlayerPedId()
    Death.current = {
        real = real,
        name = death.name,
        position = GetEntityCoords(ped),
        heading = GetEntityHeading(ped),
    }

    fillScreen(death)
    showPrompts(death)
    if death.kind == "player" and Config.parley then
        showHint(run, death.name)
    end

    if Config.killCam and (real or Config.sampleKillCam) then
        CreateThread(function()
            showOnKillCam(run, death, real)
        end)
    else
        showScreen(run, real)
    end
end

--- Stops the ink effect, as the game's reset does: every color's. Safe to call
--- when none plays.
function Death.StopInk()
    for _, name in ipairs(INK_EFFECTS) do
        AnimpostfxStop(name)
    end
end

--- Hides the screen and its prompts, and stops the ink.
function Death.Clear()
    Death.run = Death.run + 1
    Death.current = nil
    NativeDeath.GetScreen():Update({ visible = false, helpTextVisible = false })
    for _, name in ipairs({ "respawn", "switchRespawn", "parley", "pressCharges", "feud" }) do
        NativeDeath.GetPrompt(name):SetVisible(false)
    end

    Death.StopInk()
end

-- ===================================================================
-- The Prompts' Events
-- ===================================================================

--- Brings the player back where the Respawn prompt says, behind a fade, and
--- hides the screen. A sample screen only hides.
function Death.Respawn()
    local current = Death.current
    if not current then return end

    if not current.real then
        Death.Clear()
        return
    end

    -- Say when, so a respawn that comes too soon shows what brought it
    local choice = getChoices()[Death.choice]
    if current.shownAt then
        say(("Respawning %s, %d ms after the screen showed."):format(choice, GetGameTimer() - current.shownAt))
    else
        say(("Respawning %s before the screen showed."):format(choice))
    end

    -- Fade out, then bring the player back nearby or at the camp
    DoScreenFadeOut(FADE_MS)
    Util.WaitFor(function()
        return Util.IsTrue(IsScreenFadedOut())
    end, FADE_MS * 4)

    local position = current.position
    local heading = current.heading
    if choice == "camp" then
        position = Config.camp.position
        heading = Config.camp.heading
    end

    NetworkResurrectLocalPlayer(position.x, position.y, position.z, heading + 0.0, false, false)
    Death.Clear()
    DoScreenFadeIn(FADE_MS)
end

--- Moves the Respawn prompt to the next place it can send the player.
function Death.SwitchRespawn()
    local choices = getChoices()
    Death.choice = Death.choice % #choices + 1
    NativeDeath.GetPrompt("respawn"):SetText(NativeDeath.GetGameText(RESPAWN_TEXTS[choices[Death.choice]]))
end

--- Answers Parley, Press Charges or Feud: hides the killer's prompts, as the
--- game does once one is used, and says what the player did.
---@param name string The prompt: "parley", "pressCharges" or "feud".
function Death.UseKillerPrompt(name)
    local current = Death.current
    if not current then return end

    for _, other in ipairs(KILLER_PROMPTS) do
        NativeDeath.GetPrompt(other):SetVisible(false)
    end

    NativeDeath.GetScreen():Update({
        helpText = translate("used." .. name, { name = current.name or "" }),
        helpTextVisible = true,
    })
end

-- ===================================================================
-- The Tally
-- ===================================================================

--- Counts a death of the player to a killer.
---@param death table The death.
function Death.CountDeath(death)
    if not death.serverId then return end
    Death.deaths[death.serverId] = (Death.deaths[death.serverId] or 0) + 1
end

--- Counts a kill the player made of another player.
---@param serverId integer The other player's server id.
function Death.CountKill(serverId)
    Death.kills[serverId] = (Death.kills[serverId] or 0) + 1
end
