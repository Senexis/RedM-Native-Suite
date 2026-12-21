-- Red Dead Online's wanted display, step by step, as the game's law script shows
-- it. Nothing here touches the law: each step only sets the
-- messages' keys, as the game sets them when a witness sees a crime, reports it,
-- the law investigates, spots the player, searches and gives up. The game shows
-- one message at a time, all in the same spot:
--   message 1 (the witness): WITNESS over Investigating, then the crime
--   message 2 (the report): WANTED over Crime Reported or Investigating, then
--   the suspect, with a pulse for a known or an unknown one
--   message 3 (the law): WANTED over the player's name, then the crime, then
--   the bounty, then Law Searching, with a flash when the law spots the player
-- Each sound plays once, as its message starts, as the game's script plays it
-- The title is red once the law knows who the player is, and dark red before.
-- Every message drains away for the cooldown, short or long, before it hides

local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Config <const> = ExampleWanted.Config

-- How long each step shows before the next, as the game's script waits between
-- them
local LINE_MS <const> = 2000
local STEP_MS <const> = 4000
local SEARCH_MS <const> = 6000
local HUNTERS_MS <const> = 4000

-- How long the cooldown's drain runs, as the game's script waits for it: short
-- while the law doesn't know the player, long once it does
local COOLDOWN_MS <const> = {
    short = 10000,
    long = 35000,
}

-- The game's sounds: the witness's (the spotted one comes with the flash)
local SOUNDSET <const> = "HUD_Wanted_Sounds"

-- The crimes the commands take, as keys of crime in locales/en.lua
local CRIMES <const> = {
    murder = true,
    assault = true,
    theft = true,
    horseTheft = true,
    trespassing = true,
    lockpicking = true,
}

---@class Steps
---@field run integer The current show's number: a new show stops the one before.
local Steps = { run = 0 }
ExampleWanted.Steps = Steps

--- Gets one of the example's texts, read when it shows so it follows the
--- language.
---@param key string The text's key in locales/en.lua.
---@param values table? The values for its placeholders.
---@return table text
local function getText(key, values)
    return Text.GetText(key, values)
end

--- Checks whether a command's word is one of the crimes.
---@param crime any
---@return boolean
function Steps.IsCrime(crime)
    return CRIMES[crime] == true
end

--- Gets the crime's text.
---@param crime string? A key of crime in locales/en.lua; the config's for any
--- other.
---@return table text
local function getCrime(crime)
    if not Steps.IsCrime(crime) then
        crime = Config.crime
    end

    return getText("crime." .. crime)
end

--- Plays one of the game's wanted sounds, when the config wants them.
---@param name string The sound.
local function playSound(name)
    if not Config.playSounds then return end
    PlaySoundFrontend(name, SOUNDSET, true, 0)
end

--- Shows one message and hides the other two, as the game does: the one showing
--- slides out as this one slides in.
---@param index integer 1, 2 or 3.
local function showOnly(index)
    for other = 1, 3 do
        NativeWanted.GetMessage(other):SetVisible(other == index)
    end
end

--- Starts a new show and stops the one before.
---@return integer run The new show's number.
local function startRun()
    Steps.run = Steps.run + 1
    return Steps.run
end

--- Waits for a step's time, and checks whether the show still runs.
---@param run integer The show's number.
---@param durationMs integer How long the step shows.
---@return boolean running False once another show started.
local function hold(run, durationMs)
    Wait(durationMs)
    return Steps.run == run
end

--- Shows the witness's message: WITNESS over Investigating, then the crime it saw.
---@param crime string? The crime's key.
---@return boolean finished False when another show started first.
function Steps.Witness(crime)
    local run = startRun()
    NativeWanted.GetMessage(1):Update({
        title = getText("title.witness"),
        color = "darkRed",
        line1 = getText("line.investigating"),
        line2 = getCrime(crime),
        line = 1,
    })
    showOnly(1)
    playSound("Witness")
    if not hold(run, LINE_MS) then return false end

    NativeWanted.GetMessage(1):SetLine(2)

    return true
end

--- Shows the report's message: WANTED over Crime Reported, then the law
--- investigating an unknown suspect, its title pulsing.
---@return boolean finished False when another show started first.
function Steps.Reported()
    local run = startRun()
    local message = NativeWanted.GetMessage(2)
    message:Update({
        title = NativeWanted.unset,
        color = "darkRed",
        line1 = getText("line.crimeReported"),
        line2 = getText("line.unknownSuspect"),
        line = 1,
        knownPulse = false,
        unknownPulse = true,
    })
    showOnly(2)
    if not hold(run, STEP_MS) then return false end

    message:SetLine1(getText("line.investigating"))
    if not hold(run, LINE_MS) then return false end

    message:SetLine(2)

    return true
end

--- Shows the law's message as it spots the player: a flash, WANTED over their
--- name, then the crime, then the bounty.
---@param bountyDollars number? The bounty; the config's by default. 0 shows No
--- Bounty, and false Dead or Alive.
---@param crime string? The crime's key.
---@return boolean finished False when another show started first.
function Steps.Spotted(bountyDollars, crime)
    local run = startRun()
    local message = NativeWanted.GetMessage(3)
    message:Update({
        title = NativeWanted.unset,
        color = "red",
        line1 = getText("line.outlaw"),
        line2 = getCrime(crime),
        line = 1,
        knownPulse = false,
        unknownPulse = false,
    })
    showOnly(3)
    -- The HUD plays Wanted_Spotted with every flash, so this is the only one
    message:Flash()
    if not hold(run, STEP_MS) then return false end

    message:SetLine(2)
    if not hold(run, STEP_MS) then return false end

    if bountyDollars == nil then
        bountyDollars = Config.bountyDollars
    end

    local bounty = getText("line.deadOrAlive")
    if bountyDollars and bountyDollars <= 0 then
        bounty = getText("line.noBounty")
    elseif bountyDollars then
        bounty = getText("line.bounty", { amount = Format.Money(bountyDollars) })
    end

    -- As the game's script does, the bounty goes into the first line while the
    -- crime shows, then the message scrolls back up to it
    message:SetLine1(bounty)
    message:SetLine(1)

    return true
end

--- Shows the law searching for the player: the law's message over Law Searching,
--- its title pulsing.
function Steps.Searching()
    startRun()
    local message = NativeWanted.GetMessage(3)
    message:Update({
        title = NativeWanted.unset,
        color = "red",
        line2 = getText("line.lawSearching"),
        line = 2,
        knownPulse = true,
        unknownPulse = false,
    })
    showOnly(3)
end

--- Drains the message that shows away for the cooldown, then hides it, as the
--- game does once the law loses the player.
---@param length string "short" or "long".
function Steps.Cooldown(length)
    local run = startRun()
    local field = length == "long" and "longCooldown" or "shortCooldown"
    for index = 1, 3 do
        NativeWanted.GetMessage(index):Set(field, true)
    end

    if not hold(run, COOLDOWN_MS[length] or COOLDOWN_MS.short) then return end

    Steps.Clear()
end

--- Shows the bounty hunter warning at the bottom of the screen for a few seconds,
--- as the game does when bounty hunters ride out after the player.
function Steps.Hunters()
    local warning = NativeWanted.GetWarning()
    warning:SetVisible(true)
    Wait(HUNTERS_MS)
    warning:SetVisible(false)
end

--- Shows the bounty line under the cash, or hides it.
---@param bountyDollars number|false The bounty; false hides the line.
function Steps.BountyLine(bountyDollars)
    local bounty = NativeWanted.GetBounty()
    if not bountyDollars then
        bounty:Update({ visible = false, text = NativeWanted.unset })
        return
    end

    bounty:Update({ visible = true, text = Format.Money(bountyDollars) })
end

--- Shows the first message with any title and line, as a resource of your own
--- would set them.
---@param title string The title.
---@param line string The line under it.
function Steps.Custom(title, line)
    startRun()
    NativeWanted.GetMessage(1):Update({
        title = title,
        color = "white",
        line1 = line,
        line = 1,
    })
    showOnly(1)
end

--- Hides every message and stops their pulses and cooldowns.
function Steps.Clear()
    startRun()
    for index = 1, 3 do
        NativeWanted.GetMessage(index):Update({
            visible = false,
            knownPulse = NativeWanted.unset,
            unknownPulse = NativeWanted.unset,
            shortCooldown = NativeWanted.unset,
            longCooldown = NativeWanted.unset,
        })
    end
end

--- Plays the whole show, as the game runs it for a crime: the witness, the
--- report, the law spotting and searching for the player, and the cooldown.
---@param crime string? The crime's key.
function Steps.Play(crime)
    if not Steps.Witness(crime) then return end

    local run = Steps.run
    if not hold(run, STEP_MS) then return end
    if not Steps.Reported() then return end

    run = Steps.run
    if not hold(run, STEP_MS) then return end
    if not Steps.Spotted(nil, crime) then return end

    run = Steps.run
    if not hold(run, STEP_MS) then return end

    Steps.Searching()
    run = Steps.run
    if not hold(run, SEARCH_MS) then return end

    Steps.Cooldown("short")
end
