-- The location bar: the place name at the top center of the screen, with a line
-- under it, that slides in for a few seconds. The HUD shows it on the feed's
-- location channel (hud/feeds/location_feed): a message carries a texture from
-- the feed_location dictionary (TOWN_VALENTINE) and the line under it. The last
-- resource to set a key wins. A posted message can't change, so a key set while
-- the bar shows applies the next time it shows

local Util <const> = NativeLib.Util
local UiFeed <const> = NativeLib.Natives.UiFeed
local Text <const> = NativeLib.Text
local DataView <const> = NativeLib.DataView
local OwnedKeys <const> = NativeLib.OwnedKeys

-- The feed's message states: the bar's message is gone in this one, as the game's
-- scripts check before they post it again
local GONE_STATE <const> = 6

-- How many 8-byte slots the message's two structs have, as the game's scripts
-- post them: the data struct with the duration first, and the display struct with
-- the picture in its second slot and the line in its third. Smaller structs crash
-- the game
local DATA_SLOTS <const> = 13
local DISPLAY_SLOTS <const> = 3

-- Each key's check and default: no picture and no line, for as long as the game
-- shows it
local KEYS <const> = {
    location = {
        check = function(value)
            return type(value) == "string", "a texture name in feed_location"
        end,
        default = "",
    },
    text = { check = OwnedKeys.CheckText, default = "" },
    durationMs = {
        check = function(value)
            return math.type(value) == "integer" and value > 0, "a whole number of ms above 0"
        end,
        default = 4000,
    },
}

---@class Bar
---@field keys NativeLibOwnedKeysInstance The keys resources set.
---@field messageId integer? The feed message of the bar posted last.
---@field shownBy string? The resource that showed it.
local Bar = {
    keys = OwnedKeys.New(KEYS, "the bar"),
    messageId = nil,
    shownBy = nil,
}
NativeLocation.Bar = Bar

--- Gets a key as it shows: the one a resource set, or its default.
---@param key string The key.
---@return any value
function Bar.Get(key)
    return Bar.keys:Get(key)
end

--- Sets one of the bar's keys, checking it.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Bar.Set(key, value, resource)
    return Bar.keys:Set(key, value, resource)
end

--- Gets a var string for a text, or 0 for none, as the message's struct takes it.
---@param text string
---@return integer varString
local function toVarString(text)
    if text == "" then return 0 end
    return Text.CreateVarString(text)
end

--- Checks whether the bar shows, or still slides out: its message isn't gone yet.
---@return boolean
function Bar.IsShowing()
    local id = Bar.messageId
    if not id or id == 0 then return false end
    return UiFeed.GetMessageState(id) < GONE_STATE
end

--- Takes the bar off the screen when it shows.
function Bar.Hide()
    if Bar.IsShowing() then
        UiFeed.ClearMessage(Bar.messageId, false)
    end

    Bar.messageId = nil
    Bar.shownBy = nil
end

--- Shows the bar with its keys, as the game posts it. One that already shows goes
--- first, so the new one slides in.
---@param resource string The resource that shows it.
function Bar.Show(resource)
    Bar.Hide()

    local location = Bar.Get("location")
    local text = Text.ToString(Bar.Get("text"))
    local durationMs = Bar.Get("durationMs")

    local data = DataView.ArrayBuffer(DATA_SLOTS * 8)
    data:SetInt64(0, durationMs)

    local display = DataView.ArrayBuffer(DISPLAY_SLOTS * 8)
    display:SetInt64(8, toVarString(location))
    display:SetInt64(16, toVarString(text))

    Bar.messageId = UiFeed.PostLocationShard(data, display, false, true)
    Bar.shownBy = resource
    Util.Trace("The location bar was shown:", {
        { "Location", location },
        { "Text", text },
        { "Duration", ("%d ms"):format(durationMs) },
        { "Message", tostring(Bar.messageId) },
    })
end

--- Gives back every key a resource set, and takes the bar off the screen when
--- that resource showed it.
---@param resource string The resource.
function Bar.Forget(resource)
    Bar.keys:Forget(resource)
    if Bar.shownBy == resource then
        Bar.Hide()
    end
end
