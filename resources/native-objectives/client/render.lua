-- The objective written to the game: its text posted on the feed's objective
-- channel, and its steps as the breadcrumbs under ObjectiveSequence that the
-- objective feed shows above the text. The breadcrumbs show only while the feed
-- shows a line, as the game's UI file binds them

local Util <const> = NativeLib.Util
local UiFeed <const> = NativeLib.Natives.UiFeed
local UiLog <const> = NativeLib.Natives.UiLog
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local DataView <const> = NativeLib.DataView

---@class Render
---@field messageId integer? The feed message of the line on screen.
---@field stepCount integer The breadcrumbs in the list now.
---@field hasCachedText boolean Whether we set the pause menu's cached objective.
local Render = {
    messageId = nil,
    hasCachedText = false,
    stepCount = 0,
}
NativeObjectives.Render = Render

local ROOT <const> = "ObjectiveSequence"
local LIST <const> = ROOT .. ".Objectives"
local ENABLED <const> = ROOT .. ".Enabled"
local TEMPLATE <const> = "objective_breadcrumb"

-- The feed's objective channel
local CHANNEL <const> = 3

-- A line with this duration shows until it is cleared
local UNTIL_CLEARED <const> = -1

-- The last feed message state in which a line still shows or waits to
local LAST_SHOWN_STATE <const> = 4

-- The post's flags slot (the fourth): the line fades in faster, and plays no
-- sound
local FLAGS_OFFSET <const> = 24
local FLAG_FAST_FADE <const> = 1
local FLAG_NO_SOUND <const> = 2

-- The post's structs, in 8-byte slots. The game's scripts keep 13 slots for the
-- first, as for a toast's, and the native reads past the slots they set: a smaller
-- struct leaves it reading whatever memory follows, which throws
local DATA_SLOTS <const> = 13
local DISPLAY_SLOTS <const> = 2

Bind.MarkList(LIST)

--- Gets the path of one breadcrumb's container.
---@param index integer The step, from 1.
---@return string path
local function getStepPath(index)
    return ROOT .. ".Objective" .. (index - 1)
end

--- Posts a line on the objective channel, as the game's scripts post one with
--- UiFeed.PostObjective, after clearing the line before it.
---@param text any The text: a string, a number or a text value.
---@param durationMs integer? How long it shows; until cleared when nil.
---@param sound boolean Whether the line plays the game's objective sound.
---@param fastFade boolean Whether the line fades in faster.
---@param pauseMenu boolean Whether the pause menu's cached objective follows the
--- line (unverified).
function Render.PostText(text, durationMs, sound, fastFade, pauseMenu)
    UiFeed.ClearChannel(CHANNEL, true, false)

    local flags = 0
    if fastFade then
        flags = flags | FLAG_FAST_FADE
    end

    if not sound then
        flags = flags | FLAG_NO_SOUND
    end

    local data = DataView.ArrayBuffer(DATA_SLOTS * 8)
    data:SetInt32(0, durationMs and math.floor(durationMs) or UNTIL_CLEARED)
    data:SetInt32(FLAGS_OFFSET, flags)

    local display = DataView.ArrayBuffer(DISPLAY_SLOTS * 8)
    display:SetInt64(8, Text.CreateVarString(text))

    Render.messageId = UiFeed.PostObjective(data, display, true)
    Util.Trace("An objective line was posted:", {
        { "Text", Text.ToString(text) },
        { "Message", Render.messageId },
    })

    if pauseMenu then
        Render.SetCachedText(text)
    else
        Render.ClearCachedText()
    end
end

--- Stores the line's text as the pause menu's cached objective and marks it as
--- shown on the feed, as the game's scripts do with each objective they post. The
--- native takes a plain string; that the pause menu's Log tab shows it is
--- unverified.
---@param text any The text: a string, a number or a text value.
function Render.SetCachedText(text)
    UiLog.SetCachedObjective(Text.ToString(text))
    UiLog.SetHasDisplayedCachedObjective()
    Render.hasCachedText = true
    Util.Trace("The pause menu's cached objective was set:", {
        { "Text", Text.ToString(text) },
    })
end

--- Clears the pause menu's cached objective, but only when we set it: another
--- resource's or the game's stays.
function Render.ClearCachedText()
    if not Render.hasCachedText then return end

    UiLog.ClearCachedObjective()
    Render.hasCachedText = false
    Util.Trace("The pause menu's cached objective was cleared.", nil)
end

--- Takes the line off the objective channel, and its cached text with it.
function Render.ClearText()
    UiFeed.ClearChannel(CHANNEL, true, false)
    Render.messageId = nil
    Render.ClearCachedText()
end

--- Checks whether the feed is done with the line it was last given: a message
--- shows (or waits to) in states up to 4, as the game's scripts check, and is
--- fading out or gone after.
---@return boolean? done Nil when no line was posted.
function Render.IsTextDone()
    local id = Render.messageId
    if not id or id == 0 then return nil end
    return UiFeed.GetMessageState(id) > LAST_SHOWN_STATE
end

--- Writes which breadcrumb is current, and whether it plays the failed flash.
---@param index integer The current step, from 1.
---@param failed boolean Whether the current step's breadcrumb flashes as failed.
function Render.WriteStep(index, failed)
    for step = 1, Render.stepCount do
        local path = getStepPath(step)
        Bind.Set(path .. ".IsCurrent", "bool", step == index)
        Bind.Set(path .. ".Failed", "bool", step == index and failed)
    end
end

--- Takes every breadcrumb out of the list.
function Render.ClearSteps()
    Bind.Set(ENABLED, "bool", false)
    for step = 1, Render.stepCount do
        Bind.Remove(getStepPath(step))
    end

    Bind.ClearList(LIST)
    Render.stepCount = 0
end

--- Fills the list with one breadcrumb per step, as the game's scripts do, replacing
--- what was there. No steps leaves the list empty.
---@param count integer The number of steps.
function Render.WriteSteps(count)
    if Render.stepCount > 0 then
        Render.ClearSteps()
    else
        Bind.Set(ENABLED, "bool", false)
        Bind.ClearList(LIST)
    end

    if count < 1 then return end

    Bind.Set(ENABLED, "bool", true)
    for step = 1, count do
        local path = getStepPath(step)
        Bind.GetContainer(path)
        Bind.Set(path .. ".IsCurrent", "bool", false)
        Bind.Set(path .. ".Failed", "bool", false)
        Bind.Insert(LIST, path, TEMPLATE, step - 1)
    end

    Render.stepCount = count
end

--- Takes the line and the breadcrumbs off the screen.
function Render.Clear()
    Render.ClearText()
    Render.ClearSteps()
end
