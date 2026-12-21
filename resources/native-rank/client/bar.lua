-- The rank bar's fields, as the game's weapon wheel reads them under
-- mp_rank_bar. Bind keeps what each field last held, so writing the same rank
-- again writes nothing

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Values <const> = NativeRank.Values

---@class Bar
---@field values table? The keys on the bar, or nil while it has no container.
---@field playerName string? The player's name as the server has it, once it sent
--- it.
local Bar = { values = nil, playerName = nil }
NativeRank.Bar = Bar

local ROOT <const> = "mp_rank_bar"

-- The header the game shows: "~1~ / ~2~ XP"
local HEADER_KEY <const> = "PLAYER_RANK_HEADER_TEXT"

-- The header's alpha on the game's 0 to 100 scale: the game's normal value, and
-- the faded one it uses at the top rank
local ALPHA <const> = 100
local DIMMED_ALPHA <const> = 40

--- Gets the text the rank shield shows.
---@param rank any An integer or a text.
---@return string text
local function getRankText(rank)
    if math.type(rank) == "integer" then return tostring(rank) end
    if type(rank) == "number" then return tostring(math.floor(rank)) end
    return Text.ToString(rank)
end

--- Gets the header's text: the resource's own, the game's filled with the meter's
--- numbers (for false), as the game writes it, or the player's name by default.
---@param values table The keys set.
---@param value number The meter's value.
---@param min number The meter's minimum.
---@param max number The meter's maximum.
---@return string text
local function getHeaderText(values, value, min, max)
    if values.text == nil then return Bar.playerName or GetPlayerName(PlayerId()) end
    if values.text then return Text.ToString(values.text) end

    local header = Text.ToString(Text.GetGameText(HEADER_KEY))
    return Text.FillNumbered(header, Format.Number(value - min), Format.Number(max - min))
end

--- Gets the header's alpha: the resource's own, or the normal or faded one.
---@param values table The keys set.
---@return integer alpha
local function getHeaderAlpha(values)
    if values.alpha then return values.alpha end
    if Values.Read(values, "dimmed") then return DIMMED_ALPHA end
    return ALPHA
end

--- Writes the keys to the bar's fields: each key to its own field.
---@param values table Checked and merged keys.
function Bar.Write(values)
    Bar.values = values

    local min = Values.Read(values, "min")
    local max = Values.Read(values, "max")
    local value = Util.Clamp(Values.Read(values, "value"), min, max)

    Bind.Set(ROOT .. ".rank_text", "raw", getRankText(Values.Read(values, "rank")))
    Bind.Set(ROOT .. ".rank_header_text", "raw", getHeaderText(values, value, min, max))
    Bind.Set(ROOT .. ".rank_header_text_alpha", "int", getHeaderAlpha(values))
    Bind.Set(ROOT .. ".xp_bar_minimum", "int", math.floor(min))
    Bind.Set(ROOT .. ".xp_bar_maximum", "int", math.floor(max))
    Bind.Set(ROOT .. ".xp_bar_value", "int", math.floor(value))

    Util.Trace("Wrote the rank bar:", {
        { "Rank", Bind.fields[ROOT .. ".rank_text"] },
        { "Header", Bind.fields[ROOT .. ".rank_header_text"] },
        { "Meter", ("%d-%d, %d"):format(min, max, value) },
    })
end

--- Puts the bar on its defaults, as when no resource set a rank: rank 1, the
--- player's name as the header and an empty meter. The resource writes them when
--- it starts, so the wheel shows the bar before any resource sets a rank.
function Bar.Default()
    Bar.Write({})
end

--- Empties the bar and removes its container, when this resource stops: an empty
--- shield, no header and an empty meter. The wheel keeps the last values it was
--- given when the container goes, so the empty ones are written first.
function Bar.Clear()
    Bar.values = nil
    if not Bind.containers[ROOT] then return end

    Bind.Set(ROOT .. ".rank_text", "raw", "")
    Bind.Set(ROOT .. ".rank_header_text", "raw", "")
    Bind.Set(ROOT .. ".xp_bar_minimum", "int", 0)
    Bind.Set(ROOT .. ".xp_bar_maximum", "int", 1)
    Bind.Set(ROOT .. ".xp_bar_value", "int", 0)
    Bind.Remove(ROOT)
    Util.Trace("Removed the rank bar's container.")
end

--- Takes the player's name from the server: right after joining, the client's own
--- GetPlayerName gives a placeholder ("Player 1") until the join has synced.
---@param name any The name.
function Bar.SetPlayerName(name)
    if type(name) ~= "string" or name == "" or name == Bar.playerName then return end

    Bar.playerName = name
    if Bar.values and Bar.values.text == nil then
        Bar.Write(Bar.values)
    end
end

-- The header's text and number format follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    if Bar.values then
        Bar.Write(Bar.values)
    end
end)
