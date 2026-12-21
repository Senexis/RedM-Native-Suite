-- What the hub and coupons pages show: the hub's rewards tile, the coupons the
-- resources added (in order), and the open page. Every key goes to one field the
-- game's UI reads; nothing is worked out from another key, and nothing here
-- decides what a player may do

local Text <const> = NativeLib.Text
local Util <const> = NativeLib.Util
local Records <const> = NativeLib.Records

---@class State
---@field tile table The rewards tile's keys.
---@field tileOwner string? The resource that last set the tile.
---@field coupons table[] The coupons, in the order they show: id, owner and keys.
---@field serial integer The last id given to a coupon.
---@field dirty boolean Whether anything changed since the pages were last written.
---@field reshaped boolean Whether coupons were added or removed since the coupons
--- page's list was last sized.
---@field open table<string, boolean> Which pages are open: hub, coupons. The hub
--- stays open under the coupons page it launched.
local State = {
    tile = {},
    tileOwner = nil,
    coupons = {},
    serial = 0,
    dirty = false,
    reshaped = false,
    open = { hub = false, coupons = false },
}
NativeHub.State = State

-- The coupons the hub's coupons tile shows, as the game's hub script caps it
State.TILE_COUPONS = 6

--- Checks that a value is a text the suite takes.
---@param value any
---@return boolean
local function isText(value)
    return Text.IsText(value)
end

--- Checks that a value is a text, or false for none.
---@param value any
---@return boolean
local function isTextOrFalse(value)
    return value == false or Text.IsText(value)
end

--- Checks that a value is a boolean.
---@param value any
---@return boolean
local function isBoolean(value)
    return type(value) == "boolean"
end

--- Checks that a value is an image: { dictionary, texture }.
---@param value any
---@return boolean
local function isImage(value)
    return type(value) == "table" and type(value[1]) == "string" and type(value[2]) == "string"
end

--- Checks that a value is an image, or false for none.
---@param value any
---@return boolean
local function isImageOrFalse(value)
    return value == false or isImage(value)
end

--- Checks that a value is one of the game's color names, such as "COLOR_VIP".
---@param value any
---@return boolean
local function isColor(value)
    return type(value) == "string" and value:match("^COLOR_[%u%d_]+$") ~= nil
end

-- The kinds of value the keys take, each with its check and what a wrong value
-- should be
local TEXT <const> = { check = isText, want = "a text" }
local TEXT_OR_FALSE <const> = { check = isTextOrFalse, want = "a text or false" }
local BOOLEAN <const> = { check = isBoolean, want = "a boolean" }
local IMAGE <const> = { check = isImage, want = "{ dictionary, texture }" }
local IMAGE_OR_FALSE <const> = { check = isImageOrFalse, want = "{ dictionary, texture } or false" }
local COLOR <const> = { check = isColor, want = 'one of the game\'s colors, such as "COLOR_VIP"' }

-- The keys of the hub's rewards tile
local TILE_KEYS <const> = {
    image = IMAGE,
    text = TEXT,
    color = COLOR,
    vip = BOOLEAN,
    enabled = BOOLEAN,
}

-- What the tile's keys start as: the tile's own picture and no rank text
local TILE_DEFAULTS <const> = {
    image = { "pm_hub", "MULTIPLAYER_HUB_CLUB_REWARDS" },
    text = "",
    color = "COLOR_WHITE",
    vip = false,
    enabled = true,
}

-- The keys of a coupon: its tile in the lists, its card and the footer while it
-- has the focus, and its hold prompt
local COUPON_KEYS <const> = {
    name = TEXT,
    description = TEXT_OR_FALSE,
    location = TEXT_OR_FALSE,
    locked = TEXT_OR_FALSE,
    icon = IMAGE,
    image = IMAGE_OR_FALSE,
    enabled = BOOLEAN,
    star = BOOLEAN,
    time = BOOLEAN,
    tooltip = TEXT,
    tooltipTime = BOOLEAN,
    prompt = TEXT_OR_FALSE,
    promptEnabled = BOOLEAN,
}

-- What a coupon's keys start as: the game's empty coupon picture
local COUPON_DEFAULTS <const> = {
    name = "",
    description = false,
    location = false,
    locked = false,
    icon = { "mp_hub_coupons", "COUPON_OFFER_NO_VALUE" },
    image = false,
    enabled = true,
    star = false,
    time = false,
    tooltip = "",
    tooltipTime = false,
    prompt = false,
    promptEnabled = true,
}

-- The pages the resource opens
State.PAGES = { hub = true, coupons = true }

--- Marks the pages to be written again.
local function changed()
    State.dirty = true
end

--- Sets one key of the rewards tile.
---@param key string The key.
---@param value any The value.
---@param owner string The resource that set it, which resets the tile when it
--- stops.
---@return boolean ok
---@return string? problem
function State.SetTileKey(key, value, owner)
    local ok, problem = Records.Set(State.tile, TILE_KEYS, key, value)
    if ok then
        State.tileOwner = owner
        changed()
    end

    return ok, problem
end

--- Gets one key of the rewards tile.
---@param key string The key.
---@return any value
function State.GetTileKey(key)
    if not TILE_KEYS[key] then return nil end
    return Util.Copy(State.tile[key])
end

--- Gets a coupon by its id.
---@param id integer The coupon's id.
---@return table? coupon
---@return integer? position Its place in the list, from 1.
function State.GetCoupon(id)
    for position, coupon in ipairs(State.coupons) do
        if coupon.id == id then return coupon, position end
    end
end

--- Adds a coupon from its keys.
---@param definition table The coupon's keys.
---@param owner string The resource that added it, which removes it when it stops.
---@param position integer? Its place in the list, from 1; the end by default.
---@return integer? id The coupon's id; nil when the definition was refused.
---@return string? problem What was wrong.
function State.AddCoupon(definition, owner, position)
    if type(definition) ~= "table" then return nil, "a coupon is a table" end

    local problem = Records.Check(definition, COUPON_KEYS, {})
    if problem then return nil, problem end

    State.serial = State.serial + 1
    local coupon = {
        id = State.serial,
        owner = owner,
        keys = Records.Create(COUPON_DEFAULTS, definition),
    }
    local count = #State.coupons
    if math.type(position) == "integer" then
        position = Util.Clamp(position, 1, count + 1)
    else
        position = count + 1
    end

    table.insert(State.coupons, position, coupon)
    State.reshaped = true
    changed()
    return coupon.id
end

--- Removes a coupon.
---@param id integer The coupon's id.
---@return boolean removed Whether it was there.
function State.RemoveCoupon(id)
    local _, position = State.GetCoupon(id)
    if not position then return false end

    table.remove(State.coupons, position)
    State.reshaped = true
    changed()
    return true
end

--- Sets one key of a coupon.
---@param id integer The coupon's id.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetCouponKey(id, key, value)
    local coupon = State.GetCoupon(id)
    if not coupon then return false, "the coupon was removed" end

    local ok, problem = Records.Set(coupon.keys, COUPON_KEYS, key, value)
    if ok then
        changed()
    end

    return ok, problem
end

--- Gets one key of a coupon.
---@param id integer The coupon's id.
---@param key string The key.
---@return any value
function State.GetCouponKey(id, key)
    local coupon = State.GetCoupon(id)
    if not coupon or not COUPON_KEYS[key] then return nil end
    return Util.Copy(coupon.keys[key])
end

--- Gets the ids of the coupons, in the order they show.
---@return integer[] ids
function State.GetCouponIds()
    local ids = {}
    for _, coupon in ipairs(State.coupons) do
        ids[#ids + 1] = coupon.id
    end

    return ids
end

--- Removes every coupon, or those a resource added.
---@param owner string? The resource; nil removes them all.
---@return integer count How many were removed.
function State.ClearCoupons(owner)
    local kept = {}
    for _, coupon in ipairs(State.coupons) do
        if owner ~= nil and coupon.owner ~= owner then
            kept[#kept + 1] = coupon
        end
    end

    local count = #State.coupons - #kept
    if count > 0 then
        State.coupons = kept
        State.reshaped = true
        changed()
    end

    return count
end

--- Forgets what a resource set, as when it stopped: its coupons, and the tile when
--- it set it last.
---@param owner string The resource.
function State.ClearOwned(owner)
    State.ClearCoupons(owner)
    if State.tileOwner == owner then
        State.tile = Records.Create(TILE_DEFAULTS, {})
        State.tileOwner = nil
        changed()
    end
end

State.tile = Records.Create(TILE_DEFAULTS, {})
