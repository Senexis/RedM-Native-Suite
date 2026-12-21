-- Writes the hub's datastore (hub_root: the rewards tile and the coupons tile's
-- pictures) and the coupons page's (hub_coupons_data: the focused coupon's card
-- and footer, and the rows of its paged list) from the keys resources set,
-- through NativeLib.Bind, which writes only what changed. The coupons list is a
-- paged collection: the UI announces it, then asks for windows of rows, and each
-- row is a container added to the collection under the coupon_entry template

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local Databinding <const> = NativeLib.Natives.Databinding
local State <const> = NativeHub.State

---@class Render
---@field collection integer? The coupons list's collection id, from the UI.
---@field rows table<integer, table> The rows written for the UI's last window, by
--- 0-based index: handle and entries (the fields added so far).
---@field byHandle table<integer, integer> The 0-based index of each row, by its
--- container's unsigned handle.
---@field focus integer The focused coupon's 0-based index.
---@field tileCount integer? How many entries the hub's coupons tile list holds.
local Render = {
    collection = nil,
    rows = {},
    byHandle = {},
    focus = 0,
    tileCount = nil,
}
NativeHub.Render = Render

-- The datastore's containers, lists and row templates
local HUB <const> = "hub_root"
local TILE_LIST <const> = HUB .. ".offer_tile_list"
local TILE_ENTRIES <const> = HUB .. ".offer_tiles"
local TILE_TEMPLATE <const> = "coupon_small_entry"
local CARD <const> = "hub_coupons_data"
local ROWS <const> = CARD .. ".native_rows"
local ROW_TEMPLATE <const> = "coupon_entry"

-- The channel a coupon's hold prompt sends on, and the hash it sends
Render.CHANNEL = "ui_event_channel_offers"
Render.USE_HASH = "HO_UI_EVENT_ITEM_COUPON"

-- The game's empty coupon: its picture and texts, as the game's scripts show it
-- on the hub's coupons tile and on the card when there are none
local EMPTY_IMAGE <const> = { "mp_hub_coupons", "COUPON_OFFER_NO_VALUE" }
local EMPTY_NAME <const> = "COUPON_OFFER_NO_VALUE"
local EMPTY_DESCRIPTION <const> = "COUPON_OFFER_NO_VALUE_DESC"

Bind.MarkList(TILE_LIST)

-- Whether writes go through Bind.ForceSet, so they replace what the game's own
-- scripts wrote to the same fields
local forcing = false

--- Writes one field.
---@param path string The field's path.
---@param kind string The field's kind.
---@param value any The value.
local function set(path, kind, value)
    if forcing then
        Bind.ForceSet(path, kind, value)
    else
        Bind.Set(path, kind, value)
    end
end

--- Reads an image whose dictionary has loaded; the UI never draws one written
--- before that.
---@param image any The image: { dictionary, texture }.
---@return string|integer dict 0 while it isn't ready.
---@return string|integer texture 0 while it isn't ready.
local function readImage(image)
    local dict, texture = Bind.ReadImage(image)
    if not dict or not Bind.IsDictReady(dict) then return 0, 0 end
    return dict, texture
end

--- Asks for the dictionaries of the tile's and the coupons' pictures.
---@return table<string, true> dicts The dictionaries asked for.
function Render.RequestImages()
    local dicts = {}
    Bind.RequestImages(State.tile.image, dicts)
    Bind.RequestImages(EMPTY_IMAGE, dicts)
    for _, coupon in ipairs(State.coupons) do
        Bind.RequestImages(coupon.keys.icon, dicts)
        Bind.RequestImages(coupon.keys.image, dicts)
    end

    return dicts
end

-- ===================================================================
-- The Hub
-- ===================================================================

--- Writes one entry of the hub's coupons tile.
---@param path string The entry's container.
---@param keys table The coupon's keys, or the empty coupon's.
local function writeTileEntry(path, keys)
    local dict, texture = readImage(keys.icon)
    set(path .. ".textureName", "hash", texture)
    set(path .. ".textureTxd", "hash", dict)
    set(path .. ".enabled", "bool", keys.enabled)
    set(path .. ".star_icon_visible", "bool", keys.star)
    set(path .. ".time_icon_visible", "bool", keys.time)
end

-- The empty coupon's tile keys
local EMPTY_TILE <const> = { icon = EMPTY_IMAGE, enabled = true, star = false, time = false }

--- Writes the hub's coupons tile: the first coupons' pictures, or the empty
--- coupon's when there are none. The list is filled again only when its size
--- changed.
local function writeCouponsTile()
    local count = math.min(#State.coupons, State.TILE_COUPONS)
    local entries = math.max(count, 1)
    for index = 1, entries do
        local coupon = State.coupons[index]
        writeTileEntry(("%s.offer_item_%d"):format(TILE_ENTRIES, index - 1), coupon and coupon.keys or EMPTY_TILE)
    end

    if Render.tileCount == entries then return end

    Bind.ClearList(TILE_LIST)
    for index = 1, entries do
        Bind.Insert(TILE_LIST, ("%s.offer_item_%d"):format(TILE_ENTRIES, index - 1), TILE_TEMPLATE)
    end

    Render.tileCount = entries
end

--- Writes the hub page: the rewards tile and the coupons tile.
function Render.Hub()
    local tile = State.tile
    local dict, texture = readImage(tile.image)
    set(HUB .. ".hubRewardsTileTexture", "hash", texture)
    set(HUB .. ".hubRewardsTileTextureDictionary", "hash", dict)
    set(HUB .. ".hubRewardsTileRankText", "raw", Text.ToString(tile.text))
    set(HUB .. ".hubRewardsTileRankTextColor", "hash", tile.color)
    set(HUB .. ".hubRewardsTileHasVipPass", "bool", tile.vip)
    set(HUB .. ".hubRewardsTilePromptEnabled", "bool", tile.enabled)
    writeCouponsTile()
end

-- ===================================================================
-- The Coupons Page
-- ===================================================================

--- Gets the hash of a label's key as the int the card's label fields are: the
--- game's script adds them as ints, and the UI's visibility conversions compare an
--- int, so a hash field never shows the location or hides the lock.
---@param text any The text, as Bind.GetLabel takes it.
---@return integer hash 0 for no text.
local function getLabelInt(text)
    return Util.ToSigned(Util.ToHash(Bind.GetLabel(text)))
end

--- Writes the card and footer of a coupon, or the empty card when there is none.
---@param coupon table? The coupon.
local function writeCard(coupon)
    local keys = coupon and coupon.keys
    local dict, texture = readImage(keys and (keys.image or keys.icon) or EMPTY_IMAGE)
    set(CARD .. ".largeTextureName", "hash", texture)
    set(CARD .. ".largeTextureTxd", "hash", dict)

    if not keys then
        set(CARD .. ".item_name_raw_text", "raw", Text.GetGameString(EMPTY_NAME, ""))
        set(CARD .. ".item_description_label_hash", "label", Bind.GetLabel(Text.GetGameText(EMPTY_DESCRIPTION)))
        set(CARD .. ".item_use_location_label_hash", "int", 0)
        set(CARD .. ".item_locked_reason_label_hash", "int", 0)
        set(CARD .. ".enabled", "bool", false)
        set(CARD .. ".tooltipRawText", "raw", "")
        set(CARD .. ".tooltip_time_icon_visible", "bool", false)
        return
    end

    set(CARD .. ".item_name_raw_text", "raw", Text.ToString(keys.name))
    set(CARD .. ".item_description_label_hash", "label", Bind.GetLabel(keys.description))
    set(CARD .. ".item_use_location_label_hash", "int", getLabelInt(keys.location))
    set(CARD .. ".item_locked_reason_label_hash", "int", getLabelInt(keys.locked))
    set(CARD .. ".enabled", "bool", keys.enabled)
    set(CARD .. ".tooltipRawText", "raw", Text.ToString(keys.tooltip))
    set(CARD .. ".tooltip_time_icon_visible", "bool", keys.tooltipTime)
end

--- Writes the focused coupon's card and footer.
function Render.Card()
    writeCard(State.coupons[Render.focus + 1])
end

--- Writes a row's fields through its writer: added the first time, written in
--- place after.
---@param row table The row: handle and entries.
---@param keys table The coupon's keys.
local function writeRow(row, keys)
    local writer = Bind.CreateRowWriter(row.handle, row.entries)
    local dict, texture = readImage(keys.icon)
    local prompt = keys.prompt ~= false
    writer:Set("textureName", "hash", texture)
    writer:Set("textureTxd", "hash", dict)
    writer:Set("enabled", "bool", keys.enabled)
    writer:Set("star_icon_visible", "bool", keys.star)
    writer:Set("time_icon_visible", "bool", keys.time)
    writer:Set("dynamic_list_item_visible", "bool", true)
    writer:Set("dynamic_list_item_event_channel_hash", "hash", Render.CHANNEL)
    writer:Set("dynamic_list_item_select_hash", "hash", Render.USE_HASH)
    writer:Set("dynamic_list_item_prompt_visible", "bool", prompt)
    writer:Set("dynamic_list_item_prompt_enabled", "bool", prompt and keys.promptEnabled)
    writer:Set("dynamic_list_item_raw_text_entry", "raw", prompt and Text.ToString(keys.prompt) or "")
end

--- Gets the number of rows the coupons list has.
---@return integer count
function Render.GetCount()
    return #State.coupons
end

--- Takes the collection the UI made (or reset): sizes it and points it at the
--- focus.
---@param id integer The collection id.
function Render.TakeCollection(id)
    Render.collection = id
    State.reshaped = false
    local count = Render.GetCount()
    Render.focus = Util.Clamp(Render.focus, 0, math.max(count - 1, 0))
    Util.Trace("The UI made or reset the coupons list:", {
        { "Collection", Util.ToHex(id) },
        { "Rows", count },
        { "Focus", Render.focus },
    })

    if not Databinding.HasVirtualCollection(id) then return end

    Databinding.SetVirtualCollectionSize(id, count)
    if count > 0 then
        Databinding.SetVirtualCollectionInterestIndex(id, Render.focus)
    end
end

--- Writes the rows the UI asked for, range + 1 rows from start, wrapping, and adds
--- them to the collection.
---@param start integer A 0-based index.
---@param range integer One less than the number of rows.
function Render.WriteRows(start, range)
    local count = Render.GetCount()
    local id = Render.collection
    Util.Trace("The UI asked for coupons:", {
        { "Start", start },
        { "Range", range },
        { "Rows", count },
    })

    -- Start the rows' container again on every request, as the game's script
    -- starts its list again
    Bind.Remove(ROWS)
    Render.rows = {}
    Render.byHandle = {}
    if count <= 0 or not id or not Databinding.HasVirtualCollection(id) then return end

    local parent = Bind.GetContainer(ROWS)
    local index = start % count
    for _ = 1, math.min(range, count - 1) + 1 do
        local name = "row_" .. index
        local handle = Bind.AddContainer(parent, ROWS .. "." .. name, name)
        local row = { handle = handle, entries = {} }
        writeRow(row, State.coupons[index + 1].keys)
        Databinding.AddVirtualCollectionItem(id, index, ROW_TEMPLATE, handle)

        Render.rows[index] = row
        Render.byHandle[Util.ToUnsigned(handle)] = index
        index = (index + 1) % count
    end
end

--- Gets the 0-based index of the row a UI event is about: its datastore when it
--- is one of the rows, else its int.
---@param datastore integer The event's datastore.
---@param intParam integer The event's int.
---@return integer? index Nil when it is no coupon's row.
function Render.FindIndex(datastore, intParam)
    local index = Render.byHandle[Util.ToUnsigned(datastore or 0)]
    if index == nil then
        index = intParam
    end

    if math.type(index) ~= "integer" or not State.coupons[index + 1] then return nil end
    return index
end

--- Writes the coupons page after the coupons changed: a list that changed size is
--- reset, so the UI asks for its rows again; else the rows on screen are written
--- in place.
local function writeCoupons()
    local id = Render.collection
    if State.reshaped and id and Databinding.HasVirtualCollection(id) then
        State.reshaped = false
        Render.focus = Util.Clamp(Render.focus, 0, math.max(Render.GetCount() - 1, 0))
        -- The size is set when the UI answers the reset: setting it first makes the
        -- UI ask for rows that the reset then throws away, and the list stays empty
        Databinding.ResetVirtualCollection(id)
    else
        for index, row in pairs(Render.rows) do
            local coupon = State.coupons[index + 1]
            if coupon and Databinding.IsEntryValid(row.handle) then
                writeRow(row, coupon.keys)
            end
        end
    end

    Render.Card()
end

--- Writes the hub's fields, and the coupons page's while it is open, after any
--- change.
function Render.All()
    State.dirty = false
    Render.Hub()
    if State.open.coupons then
        writeCoupons()
    end
end

--- Writes a page's own fields again through Bind.ForceSet: the app's flow starts
--- the game's own script for it (hub, hub_offers), which writes them too.
---@param page string "hub" or "coupons".
function Render.Reassert(page)
    forcing = true
    local ok, problem = pcall(page == "coupons" and Render.Card or Render.Hub)
    forcing = false
    if not ok then
        error(problem, 0)
    end
end

--- Forgets the coupons list's collection and rows, as when the page closed.
function Render.Reset()
    Render.collection = nil
    Render.rows = {}
    Render.byHandle = {}
    Render.focus = 0
end

--- Removes what the resource wrote, as when it stops.
function Render.Release()
    Bind.Remove(ROWS)
    Bind.Remove(TILE_ENTRIES)
    Render.Reset()
    Render.tileCount = nil
end
