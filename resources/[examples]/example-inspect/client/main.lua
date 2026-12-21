-- The inspect example: /inspect shows the weapon inspect card for the gun in the
-- player's hands, filled as Red Dead Online fills it (client/weapon.lua), and
-- keeps it up to date until the gun is put away or changed, as the game ends the
-- inspection then. /inspect clean shows the card as the weapon is cleaned, the
-- bars filling up to their perfect condition, without cleaning the weapon.
-- /inspect demo shows a made-up weapon with every bar set by hand, and /inspect
-- close takes the card down. native-inspect only shows the card, through
-- NativeInspect from @native-inspect/client/api.lua

local Text <const> = NativeLib.Text
local Config <const> = ExampleInspect.Config
local Weapon <const> = ExampleInspect.Weapon

-- What /inspect can do, for its usage line
local USAGE <const> = "/inspect [clean | demo | close]"

-- How often the card follows the held weapon while it shows
local WATCH_INTERVAL_MS <const> = 250

-- How often the bars move while /inspect clean plays
local CLEAN_STEP_MS <const> = 50

-- The made-up weapon /inspect demo shows: each stat's value now, in perfect
-- condition and its track
local DEMO_STATS <const> = {
    damage = { 55, 70, 90 },
    range = { 60, 75, 80 },
    fireRate = { 30, 40, 60 },
    reloadTime = { 45, 50, 70 },
    accuracy = { 65, 80, 95 },
}

---@class Inspection
---@field run integer The current showing's number: a new one stops the one before.
local Inspection = { run = 0 }

local card = NativeInspect.GetCard()

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleInspect] " .. text)
end

--- Starts a new showing, which stops the one before.
---@return integer run The showing's number.
local function startRun()
    Inspection.run = Inspection.run + 1
    return Inspection.run
end

--- Takes the card down.
local function close()
    startRun()
    card:Hide()
end

--- Shows the card for the held weapon and follows it: the card changes as the
--- weapon gets dirty, and goes when the weapon is put away or changed.
local function inspectHeld()
    local weapon, entity = Weapon.GetHeld()
    if not weapon then
        say("Hold a gun to inspect it.")
        return
    end

    -- Fill the card for the weapon as it is, then show it
    local run = startRun()
    card:Update(Weapon.BuildCard(weapon, Weapon.ReadWear(entity)))
    card:Show()

    -- Follow the weapon until it's put away or changed
    while Inspection.run == run do
        Wait(WATCH_INTERVAL_MS)
        if Inspection.run ~= run then return end

        local held, heldEntity = Weapon.GetHeld()
        if held ~= weapon then
            close()
            return
        end

        card:Update(Weapon.BuildCard(weapon, Weapon.ReadWear(heldEntity)))
    end
end

--- Shows the held weapon being cleaned over Config.cleanMs, down to the wear
--- cleaning can't take off. The weapon itself stays as it is.
local function inspectClean()
    local weapon, entity = Weapon.GetHeld()
    if not weapon then
        say("Hold a gun to clean it.")
        return
    end

    -- Show the card as the weapon is now
    local run = startRun()
    local degradation, permanent = Weapon.ReadWear(entity)
    card:Update(Weapon.BuildCard(weapon, degradation, permanent))
    card:Show()

    -- Move the dirt down to the permanent wear, step by step
    local startedAt = GetSystemTime()
    local progress = 0
    while progress < 1 do
        Wait(CLEAN_STEP_MS)
        if Inspection.run ~= run then return end

        progress = math.min(1, (GetSystemTime() - startedAt) / Config.cleanMs)
        local now = degradation - progress * (degradation - permanent)
        card:Update(Weapon.BuildCard(weapon, now, permanent))
    end
end

--- Shows a made-up weapon with every key of the card set by hand.
local function inspectDemo()
    startRun()
    local keys = {
        visible = true,
        title = Text.GetText("demo.title"),
        tip = Text.GetText("demo.tip"),
        condition = 70,
        conditionMax = 90,
    }
    for stat, values in pairs(DEMO_STATS) do
        keys[stat] = values[1]
        keys[stat .. "PerfectCondition"] = values[2]
        keys[stat .. "Max"] = values[3]
    end

    card:Set(keys)
    card:Show()
end

RegisterCommand("inspect", function(_, arguments)
    local action = arguments[1]
    if action == nil then
        CreateThread(inspectHeld)
    elseif action == "clean" then
        CreateThread(inspectClean)
    elseif action == "demo" then
        inspectDemo()
    elseif action == "close" then
        close()
    else
        say(USAGE)
    end
end, false)
