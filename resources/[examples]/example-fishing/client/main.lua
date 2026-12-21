-- The fishing example: /fish shows the fish info card for a catch, as Red Dead
-- Online shows it while the player holds a fish just caught: the weight and name
-- over the fish's description, "poisoned" for a fish caught with poisoned bait.
-- The card stays until the fish is kept or thrown back (the Keep and Throw Back
-- prompts, or /fish keep and /fish release), and goes while the pause menu is
-- open, as the game's fishing script takes it down then. native-fishing only
-- shows the card, through NativeFishing from @native-fishing/client/api.lua.
-- Nothing here catches or gives a fish

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Prompts <const> = NativeLib.Prompts
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Config <const> = ExampleFishing.Config
local Fish <const> = ExampleFishing.Fish

-- What /fish can do, for its usage line
local USAGE <const> = "/fish [fish] [poisoned] | keep | release"

-- The Keep and Throw Back prompts, shown while a fish is held. An enabled prompt
-- takes its control even while hidden, and E and F are also mount and melee, so
-- both stay disabled until a catch
local PROMPTS <const> = {
    keep = Prompts.Create(Config.controls.keep, Text.GetText("prompt.keep"), {
        press = true,
        enabled = false,
        visible = false,
    }),
    release = Prompts.Create(Config.controls.release, Text.GetText("prompt.release"), {
        press = true,
        enabled = false,
        visible = false,
    }),
}

---@class Catch
---@field fish string? The fish on the card, or nil when none is held.
---@field weightKg number? Its weight.
---@field run integer The current catch's number: a new one stops the one before.
local Catch = { fish = nil, weightKg = nil, run = 0 }

local card = NativeFishing.GetCard()

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleFishing] " .. text)
end

--- Builds the card's title as the game words it: the weight and the name.
---@param fish string The fish.
---@param weightKg number Its weight.
---@param poisoned boolean Whether it was caught with poisoned bait.
---@return table title
local function buildTitle(fish, weightKg, poisoned)
    local values = {
        weight = Format.Create("weight", weightKg, Config.weightDecimals),
        fish = Text.GetText(("fish.%s.name"):format(fish)),
    }
    if poisoned then return Text.GetText("poisoned", values) end
    return Text.GetText("caught", values)
end

--- Shows or hides the Keep and Throw Back prompts.
---@param shown boolean
local function showPrompts(shown)
    for _, prompt in pairs(PROMPTS) do
        UiPrompt.SetVisible(prompt, shown)
        UiPrompt.SetEnabled(prompt, shown)
    end
end

--- Takes the card down and lets the fish go.
local function letGo()
    Catch.run = Catch.run + 1
    Catch.fish = nil
    Catch.weightKg = nil
    showPrompts(false)
    card:Hide()
end

--- Keeps the fish or throws it back.
---@param action string "keep" or "release".
local function finish(action)
    say(("%s the %s."):format(action == "keep" and "Kept" or "Released", Catch.fish))
    letGo()
end

--- Gets the prompt the player used this frame.
---@return string? action "keep", "release" or nil.
local function readPrompts()
    for action, prompt in pairs(PROMPTS) do
        if UiPrompt.HasStandardModeCompleted(prompt) then return action end
    end

    return nil
end

--- Shows the card and its prompts for a catch until the fish is kept or thrown
--- back. While the pause menu is open both go, and they come back after.
---@param fish string The fish.
---@param poisoned boolean Whether it was caught with poisoned bait.
local function catch(fish, poisoned)
    -- Fill the card for the catch, then show it
    Catch.run = Catch.run + 1
    local run = Catch.run
    Catch.fish = fish
    Catch.weightKg = Fish.PickWeight(fish)
    card:Update({
        title = buildTitle(fish, Catch.weightKg, poisoned),
        text = Text.GetText(("fish.%s.text"):format(fish)),
    })
    card:Show()
    showPrompts(true)

    -- Take the card down while the pause menu is open, as the game does
    local paused = false
    while Catch.run == run do
        Wait(0)
        if Catch.run ~= run then return end

        local pausedNow = Util.IsTrue(IsPauseMenuActive())
        if pausedNow ~= paused then
            paused = pausedNow
            showPrompts(not paused)
            if paused then
                card:Hide()
            else
                card:Show()
            end
        end

        local action = not paused and readPrompts()
        if action then
            finish(action)
        end
    end
end

RegisterCommand("fish", function(_, arguments)
    local action = arguments[1]
    if action == "keep" or action == "release" then
        if not Catch.fish then
            say("No fish is on the line.")
            return
        end

        finish(action)
        return
    end

    -- Catch the named fish, the config's, or a random one
    local fish = action
    local poisoned = arguments[2] == "poisoned" or action == "poisoned"
    if fish == nil or fish == "poisoned" then
        fish = Config.fish or Fish.PickRandom()
    end

    if not Fish.IsFish(fish) then
        say(USAGE)
        say("Fish: " .. table.concat(Fish.GetKeys(), ", "))
        return
    end

    CreateThread(function()
        catch(fish, poisoned)
    end)
end, false)

-- The prompts go with the example
AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end

    for _, prompt in pairs(PROMPTS) do
        Prompts.Delete(prompt)
    end
end)
