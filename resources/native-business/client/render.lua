-- A board's parts written as the fields the game's business panels read. Bind
-- keeps what each field last held, so writing a board again only writes what
-- changed. The panel shows while its business's HUD context is enabled

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local Businesses <const> = NativeBusiness.Businesses
local StewQualities <const> = NativeBusiness.StewQualities
local Flavors <const> = NativeBusiness.Flavors

---@class Render
---@field context string? The HUD context enabled for the board on screen.
local Render = { context = nil }
NativeBusiness.Render = Render

-- The status field's value for the trader: halted or operational (the stew pot's
-- qualities are 2-7)
local HALTED <const> = 0
local OPERATIONAL <const> = 1

-- The threshold field's value that hides the divider
local NO_THRESHOLD <const> = 100

-- The text blocks with the stew pot's status lines (STEW_POT_UI_*), which the
-- game loads for its camp, and how long a stew board waits for them
local STEW_TEXT_BLOCKS <const> = { "CAMP", "GCMP" }
local STEW_TEXT_WAIT_MS <const> = 2000

-- A color field's values: the game's red for low stock, or its normal colors
local LOW <const> = 0
local NORMAL <const> = 1

--- Turns a HUD context on or off.
---@param context string? The context's name.
---@param enabled boolean
local function setContext(context, enabled)
    if not context then return end

    if enabled then
        EnableHudContext(Util.GetHash(context))
    else
        DisableHudContext(Util.GetHash(context))
    end

    Util.Trace("A business HUD context changed:", {
        { "Context", context },
        { "Enabled", tostring(enabled) },
    })
end

--- Gets a bar's maximum and value as the meters take them: whole numbers, the value
--- within 0..maximum, and a maximum of at least 1.
---@param bar table The bar's keys.
---@return integer value
---@return integer maximum
local function getBarValues(bar)
    local maximum = math.max(1, math.floor((bar.maximum or 100) + 0.5))
    local value = Util.Clamp(math.floor((bar.value or 0) + 0.5), 0, maximum)
    return value, maximum
end

--- Writes one bar's value, maximum and color, and its threshold when it has one.
---@param fields table The bar's field paths: value, maximum, color (or fill and
--- track), threshold.
---@param bar table? The bar's keys; nil is an empty bar.
local function writeBar(fields, bar)
    bar = bar or {}
    local value, maximum = getBarValues(bar)
    local color = bar.low and LOW or NORMAL

    Bind.Set(fields.value, "int", value)
    Bind.Set(fields.maximum, "int", maximum)
    if fields.color then
        Bind.Set(fields.color, "int", color)
    else
        Bind.Set(fields.fill, "int", color)
        local track = color
        if bar.track then
            track = bar.track == "low" and LOW or NORMAL
        end
        Bind.Set(fields.track, "int", track)
    end

    if fields.threshold then
        Bind.Set(fields.threshold, "int", bar.threshold or NO_THRESHOLD)
    end

    if fields.preview then
        local preview = bar.preview and Util.Clamp(math.floor(bar.preview + 0.5), 0, maximum) or 0
        Bind.Set(fields.preview, "int", preview)
    end
end

--- Gets the paths of a bar's fields.
---@param root string The container's path.
---@param prefix string The start of the field names, such as "TraderGoods".
---@param extra table? Any of preview = true, threshold = true.
---@return table fields
local function barFields(root, prefix, extra)
    extra = extra or {}
    return {
        value = root .. "." .. prefix .. "Value",
        maximum = root .. "." .. prefix .. "Maximum",
        color = root .. "." .. prefix .. "ColorID",
        threshold = extra.threshold and (root .. "." .. prefix .. "ThresholdValue") or nil,
        preview = extra.preview and (root .. "." .. prefix .. "DeltaValue") or nil,
    }
end

local TRADER <const> = Businesses.list.trader.container
local MOONSHINE <const> = Businesses.list.moonshine.container

local MATERIALS <const> = barFields(TRADER, "TraderMaterials", { preview = true })
local GOODS <const> = barFields(TRADER, "TraderGoods", { threshold = true })
local MASH <const> = barFields(MOONSHINE, "MoonshineMash")
local BOTTLES <const> = barFields(MOONSHINE, "MoonshineBottles", { threshold = true })

-- The flavoring bar has a fill and a track color instead of one color
local FLAVORING <const> = {
    value = MOONSHINE .. ".FlavoringTimeMeterValue",
    maximum = MOONSHINE .. ".FlavoringTimeMeterMaximum",
    fill = MOONSHINE .. ".FlavoringTimeMeterFillColorID",
    track = MOONSHINE .. ".FlavoringTimeMeterTrackColorID",
}

-- How each business writes its parts
local WRITERS <const> = {
    ---@param parts table
    trader = function(parts)
        writeBar(MATERIALS, parts.materials)
        Bind.Set(TRADER .. ".ProductionOperational", "int", parts.halted and HALTED or OPERATIONAL)
        writeBar(GOODS, parts.goods)
        Bind.Set(TRADER .. ".TraderGoodsShowCash", "bool", parts.showCash == true)
    end,

    ---@param parts table
    stewPot = function(parts)
        Bind.Set(TRADER .. ".ProductionOperational", "int", StewQualities[parts.quality or "base"])
        Bind.Set(TRADER .. ".TraderGoodsShowCash", "bool", parts.showCash == true)
    end,

    ---@param parts table
    moonshine = function(parts)
        writeBar(MASH, parts.mash)
        Bind.Set(MOONSHINE .. ".MoonshineFlavor", "int", Flavors[parts.flavor or "unflavored"])
        -- The flavor label shows by default only while there is no flavoring bar
        local flavorLabel = parts.flavoring == nil
        if parts.flavorLabel then
            flavorLabel = parts.flavorLabel == "shown"
        end
        Bind.Set(MOONSHINE .. ".MoonshineFlavorTimeMeterShowLabel", "bool", flavorLabel)
        writeBar(FLAVORING, parts.flavoring)
        writeBar(BOTTLES, parts.bottles)
        Bind.Set(MOONSHINE .. ".MoonshineShowCash", "bool", parts.showCash == true)
    end,
}

-- Whether the stew pot's texts were requested
local stewTextsDone = false

--- Loads the stew pot's texts. The panel reads its status line's text only when
--- the field changes, so once the texts are there the field is changed to
--- another stew quality for a frame and written back.
local function loadStewTexts()
    if stewTextsDone then return end

    stewTextsDone = true
    Text.RequestBlocks(STEW_TEXT_BLOCKS)
    CreateThread(function()
        Text.LoadBlocks(STEW_TEXT_BLOCKS, STEW_TEXT_WAIT_MS)

        local path = TRADER .. ".ProductionOperational"
        local quality = Bind.fields[path]
        if not quality then return end

        local other = quality == StewQualities.base and StewQualities.low or StewQualities.base
        Bind.WriteInt(path, other)
        Wait(0)
        if Bind.fields[path] == other then
            Bind.WriteInt(path, quality)
        end
    end)
end

--- Writes every field of a board's business.
---@param board table The board: { id, owner, business, parts }.
function Render.Apply(board)
    WRITERS[board.business](board.parts)
end

--- Writes a board and puts its panel on screen, switching the HUD context when the
--- board before it was another panel's.
---@param board table The new board.
function Render.Show(board)
    Render.Apply(board)
    if board.business == "stewPot" then
        loadStewTexts()
    end

    local context = Businesses.Get(board.business).context
    if Render.context == context then return end

    setContext(Render.context, false)
    setContext(context, true)
    Render.context = context
end

--- Takes a board's panel off screen.
---@param board table The board.
function Render.Hide(board)
    local context = Render.context or Businesses.Get(board.business).context
    setContext(context, false)
    Render.context = nil
end
