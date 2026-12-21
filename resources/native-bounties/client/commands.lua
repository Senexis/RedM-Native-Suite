-- /native_bounties: the resource's own command, for integrators checking the board
--   /native_bounties
--       prints whether the board shows and who shows it, the browse, and every
--       poster's keys with who set them
--   /native_bounties close
--       closes the open browse with the reason "script", whichever resource
--       opened it, and cuts back to the gameplay camera

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Board <const> = NativeBounties.Board
local Browse <const> = NativeBounties.Browse

-- The keys each kind of handle prints, in order
local KEYS <const> = {
    poster = {
        "visible",
        "style",
        "header",
        "reward",
        "name",
        "body",
        "image",
        "difficulty",
        "difficultyVisible",
    },
    legendary = { "visible", "header", "image", "stars" },
    advert = { "visible" },
}

--- Gets a value's line, reading an image as its dictionary and texture.
---@param value any
---@return string line
local function describeValue(value)
    if type(value) == "table" and value[1] then
        return ("%s/%s"):format(value[1], tostring(value[2]))
    end

    return Text.ToString(value)
end

--- Prints one handle's keys, and who set each.
---@param id string The handle.
local function printHandle(id)
    local kind = Board.Describe(id)
    local details = {}
    for _, key in ipairs(KEYS[kind]) do
        local line = ("%s (%s)"):format(describeValue(Board.Get(id, key)), Board.keys[id]:GetOwner(key) or "default")
        details[#details + 1] = { key, line }
    end

    Util.Log(("The bounty board's %s:"):format(id), details)
end

RegisterCommand("native_bounties", function(_, arguments)
    if arguments[1] == "close" then
        local owner = Browse.session and Browse.session.owner
        Browse.Close("script")
        Util.Log(owner and ("Closed the bounty board's browse of %s."):format(owner) or "Nobody browses the bounty board.")
        return
    end

    local session = Browse.session
    Util.Log("The bounty board:", {
        { "Shown", tostring(Board.IsShown()) },
        { "Shown By", table.concat(Board.GetShownBy(), ", ") },
        { "Browsed By", session and session.owner or "nobody" },
        { "Focus", session and tostring(session.focus) or "none" },
    })

    for slot = 1, Board.SLOT_COUNT do
        printHandle("poster" .. slot)
        printHandle("legendary" .. slot)
    end

    printHandle("advert")
end, false)
