-- The book's stamps (SALE, OWNED, the gold icon by a gold price, ...), which are
-- not databinding fields. As the game does, they are drawn every frame into three
-- render targets on the book prop, each a 2 by 2 atlas with one quarter per layer.
-- The targets hold the stamp's shape (ct), its color (ab) and its material (ma,
-- gold for gold stamps). Positions come per page layout and item slot from the
-- game's stamp layout file (stamp_layouts.lua)

local Languages <const> = NativeLib.Enums.Languages
local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local StampLayouts <const> = NativeCatalog.StampLayouts
local Layouts <const> = NativeCatalog.Layouts

---@class Stamps
---@field registered table<string, boolean> The registered render targets, by
--- name.
---@field model integer The model the targets link to: the book's, or the
--- counter's store model.
---@field targetSet boolean? Whether a stamp target is set since the last reset.
---@field byName table<string, table> The game's stamps by their name in the API: {
--- id, dict }.
local Stamps = {
    registered = {},
    model = `MP001_S_MP_CATALOGUE01X`,
}
NativeCatalog.Stamps = Stamps

local SHAPE <const> = "cata_mp_stamp_ct"
local COLOR <const> = "cata_mp_stamp_ab"
local MATERIAL <const> = "cata_mp_stamp_ma"
local TARGETS <const> = { SHAPE, COLOR, MATERIAL }

-- The game's stamps by their name in the API, with the stamp id (also its texture
-- name) and the dictionary it is in
Stamps.byName = {
    sale = { id = "STAMP_SALE", dict = "text" },
    bestvalue = { id = "STAMP_BESTVALUE", dict = "text" },
    coupon = { id = "STAMP_COUPON", dict = "text" },
    lastchance = { id = "STAMP_LAST_CHANCE", dict = "text" },
    justforyou = { id = "STAMP_JUSTFORYOU", dict = "text" },
    limitedstock = { id = "STAMP_LIMITEDSTOCK", dict = "text" },
    options = { id = "STAMP_OPTIONS", dict = "text" },
    owned = { id = "STAMP_OWNED", dict = "text" },
    popular = { id = "STAMP_POPULAR", dict = "text" },
    soldout = { id = "STAMP_SOLDOUT", dict = "text" },
    outofstock = { id = "STAMP_OUTOFSTOCK", dict = "textUpdate" },
    comingsoon = { id = "STAMP_COMINGSOON", dict = "textUpdate" },
    cash = { id = "STAMP_CASH", dict = "icons" },
    gold = { id = "STAMP_GOLD", dict = "icons" },
    horsegold = { id = "STAMP_HORSE_GOLD", dict = "iconsUpdate" },
    lock = { id = "STAMP_LOCK", dict = "icons" },
    lockedrank = { id = "STAMP_LOCKED_RANK", dict = "icons" },
    new = { id = "STAMP_NEW", dict = "icons" },
    unlockedrank = { id = "STAMP_UNLOCKED_RANK", dict = "icons" },
    wishlist = { id = "STAMP_WISHLIST", dict = "icons" },
    collectorlocked = { id = "STAMP_ROLES_COLLECTOR_LOCKED", dict = "iconsUpdate" },
    bountyhunterlocked = { id = "STAMP_ROLES_BOUNTY_HUNTER_LOCKED", dict = "iconsUpdate" },
    traderlocked = { id = "STAMP_ROLES_TRADER_LOCKED", dict = "iconsUpdate" },
    moonshinerlocked = { id = "STAMP_ROLES_MOONSHINER_LOCKED", dict = "iconsUpdate" },
}

--- Gets the stamp dictionaries for the game's language.
---@return table<string, string> dicts { text, textUpdate, icons, iconsUpdate }
function Stamps.GetDicts()
    local language = Languages:GetStampSuffix(GetCurrentLanguage()) or "en"
    return {
        text = "elements_stamps_text_" .. language,
        textUpdate = "elements_stamps_text_" .. language .. "_tu",
        icons = "elements_stamps_icons",
        iconsUpdate = "elements_stamps_icons_tu",
    }
end

--- Sets the render target to draw into, registering and linking it to the book's
--- model first. Linking can fail while the prop streams in; it is retried next
--- frame.
---@param name string The render target's name.
---@return boolean ready Whether the target is set.
local function setTarget(name)
    if not Util.IsTrue(IsNamedRendertargetRegistered(name)) then
        RegisterNamedRendertarget(name, false)
        LinkNamedRendertarget(Stamps.model)
        if not Util.IsTrue(IsNamedRendertargetLinked(Stamps.model)) then
            ReleaseNamedRendertarget(name)
            return false
        end
    end

    Stamps.registered[name] = true
    Stamps.targetSet = true
    SetTextRenderId(GetNamedRendertargetRenderId(name))
    return true
end

--- Points script draws back at the screen (render id 0), when a stamp target was
--- set since the last reset. Every resource shares one script thread, so a
--- render id left on a book target would take every resource's 2D draws.
function Stamps.ResetTarget()
    if not Stamps.targetSet then return end

    Stamps.targetSet = false
    Util.SetScreenRenderTarget()
end

--- Gets the stamps in an item's `stamps` key, which holds one stamp or a list.
---@param item table The catalog item.
---@return table[] stamps Each a name or a custom stamp table; empty when the item
--- has none.
local function getOwnStamps(item)
    local own = item.stamps
    if type(own) == "string" or (type(own) == "table" and own.image) then return { own } end
    if type(own) == "table" then return own end
    return {}
end

--- Gets the game's stamps an item gets from its own keys, then its `stamps`
--- list.
---@param item table The catalog item.
---@param seen boolean Whether an "unseen" item was focused and left.
---@return table[] stamps Each a name or a custom stamp table.
function Stamps.GetStamps(item, seen)
    local stamps = {}

    -- Add the stamps the item's own keys give
    if item.owned == true then
        stamps[#stamps + 1] = "owned"
    elseif item.new == true or (item.new == "unseen" and not seen) then
        stamps[#stamps + 1] = "new"
    end

    local price = type(item.price) == "table" and item.price or nil
    if item.locked == true or (price and price.locked == true) then
        stamps[#stamps + 1] = "lock"
    elseif price and NativeLib.Details.ReadRank(price.rank) then
        stamps[#stamps + 1] = "lockedrank"
    end

    if price and type(price.gold) == "number" and price.cash == nil and price.text == nil then
        stamps[#stamps + 1] = "gold"
    end

    -- Add the item's own stamps
    for _, stamp in ipairs(getOwnStamps(item)) do
        stamps[#stamps + 1] = stamp
    end

    return stamps
end

-- The stamps that sit where a grid cell's price label is, under which the game
-- writes no label
local ON_LABEL <const> = {
    lock = true,
    lockedrank = true,
    unlockedrank = true,
    collectorlocked = true,
    bountyhunterlocked = true,
    traderlocked = true,
    moonshinerlocked = true,
}

--- Checks whether an item has a stamp in its price label's place.
---@param item table The catalog item.
---@return boolean
function Stamps.HasLabelStamp(item)
    for _, stamp in ipairs(Stamps.GetStamps(item, true)) do
        local name = type(stamp) == "table" and stamp.like or stamp
        if type(name) == "string" and ON_LABEL[name:lower()] then return true end
    end

    return false
end

--- Resolves where a stamp sits and how it looks: the game's stamp, or a custom
--- one that borrows the place of the game stamp it names in `like`.
---@param stamp string|table The stamp's name, or a custom stamp table.
---@param slots table The stamp layout's stamps for the item's slot.
---@param dicts table The stamp dictionaries, as Stamps.GetDicts gives them.
---@return table? drawn { dict, texture, x, y, w, h, rot, r, g, b, a, gold }; nil
--- when the slot has no such stamp.
local function resolveStamp(stamp, slots, dicts)
    -- Find the game stamp and its place in the slot
    local name = type(stamp) == "table" and stamp.like or stamp
    local game = Stamps.byName[type(name) == "string" and name:lower() or ""]
    if not game then return nil end

    local place = slots[game.id]
    if not place then return nil end

    -- Take the game stamp's look and place
    local drawn = {
        dict = dicts[game.dict],
        texture = game.id,
        x = place[1],
        y = place[2],
        w = place[3],
        h = place[4],
        rot = place[5],
        r = place[6],
        g = place[7],
        b = place[8],
        a = place[9],
        gold = place[10],
    }

    -- Let a custom stamp change the picture, the color and the gold
    if type(stamp) == "table" then
        local image = stamp.image
        if type(image) == "table" and image[1] and image[2] then
            drawn.dict = image[1]
            drawn.texture = image[2]
        end

        local color = stamp.color
        if type(color) == "table" then
            drawn.r = color[1] or drawn.r
            drawn.g = color[2] or drawn.g
            drawn.b = color[3] or drawn.b
            drawn.a = color[4] or drawn.a
        end

        if stamp.gold ~= nil then
            drawn.gold = stamp.gold == true
        end
    end

    return drawn
end

--- Gets the stamp layout of a page, when it is an items page of a known layout.
---@param page table? The catalog page.
---@return table? layout The layout's stamps by slot.
local function getPageLayout(page)
    if not page or page.kind ~= "items" then return nil end
    return StampLayouts[(Layouts.Get(page.layout) or {}).game or ""]
end

--- Moves a stamp to its layer's quarter of the atlas.
---@param stamp table The stamp, as resolveStamp gives it.
---@param layer integer The layer, 0 to 3.
---@param flip boolean? Whether to draw it on the atlas's other row.
local function moveToLayer(stamp, layer, flip)
    stamp.x = stamp.x + 0.5 * (layer % 2)
    stamp.y = stamp.y + 0.5 * (layer // 2)
    if flip then
        stamp.y = stamp.y > 0.5 and stamp.y - 0.5 or stamp.y + 0.5
    end
end

--- Adds the stamps of one item to the stamps to draw.
---@param drawn table[] The stamps to draw so far.
---@param item table The catalog item.
---@param slots table The stamp layout's stamps for the item's slot.
---@param layer integer The layer the item's page is on.
---@param options table { dicts, seen, flip }, as Stamps.Collect takes them.
local function addItemStamps(drawn, item, slots, layer, options)
    for _, stamp in ipairs(Stamps.GetStamps(item, options.seen[item.id] == true)) do
        local placed = resolveStamp(stamp, slots, options.dicts)
        if placed then
            moveToLayer(placed, layer, options.flip)
            drawn[#drawn + 1] = placed
        end
    end
end

--- Collects the stamps to draw for the pages on the book's layers, with their
--- atlas positions.
---@param catalog table The catalog.
---@param layers table<integer, integer> The page number on each layer, by layer.
---@param seen table<any, boolean> The item ids seen this session.
---@param flip boolean? Whether to draw each stamp on the atlas's other row (the
--- counter's first turn frame).
---@return table[] drawn The stamps, as resolveStamp gives them.
function Stamps.Collect(catalog, layers, seen, flip)
    local options = { dicts = Stamps.GetDicts(), seen = seen, flip = flip }
    local drawn = {}
    for layer = 0, 3 do
        local page = layers[layer] and catalog.pages[layers[layer]]
        local layout = getPageLayout(page)
        for slot, item in pairs(layout and page.items or {}) do
            local slots = type(item) == "table" and layout[slot - 1]
            if slots then
                addItemStamps(drawn, item, slots, layer, options)
            end
        end
    end

    return drawn
end

--- Asks for the custom stamps' dictionaries of a catalog.
---@param catalog table The catalog.
function Stamps.RequestCustom(catalog)
    for _, entry in pairs(catalog.items or {}) do
        for _, stamp in ipairs(getOwnStamps(entry.item)) do
            local image = type(stamp) == "table" and stamp.image
            if type(image) == "table" and type(image[1]) == "string" then
                Bind.IsDictReady(image[1])
            end
        end
    end
end

--- Draws one frame of stamps: clears the three targets as the game does, then
--- draws each stamp, and points script draws back at the screen.
---@param drawn table[] The stamps, as Stamps.Collect gives them.
function Stamps.Draw(drawn)
    -- Clear the three targets, preparing the shape target first as the game does
    if setTarget(SHAPE) then
        Citizen.InvokeNative(0x9D37EB5003E0F2CF, GetNamedRendertargetRenderId(SHAPE), 1) -- _0x9D37EB5003E0F2CF
        DrawRect(0.5, 0.5, 2.0, 2.0, 0, 0, 0, 255, false, true)
    end

    if setTarget(COLOR) then
        DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 255, false, true)
    end

    if setTarget(MATERIAL) then
        DrawRect(0.5, 0.5, 1.0, 1.0, 0, 102, 255, 255, false, true)
    end

    for _, stamp in ipairs(drawn) do
        local x = stamp.x + 0.0
        local y = stamp.y + 0.0
        local width = stamp.w + 0.0
        local height = stamp.h + 0.0
        if setTarget(SHAPE) then
            DrawSprite(stamp.dict, stamp.texture, x, y, width, height, stamp.rot + 0.0, stamp.a, 0, 0, 255, false)
        end

        if setTarget(COLOR) then
            DrawRect(x, y, width, height, stamp.r, stamp.g, stamp.b, 255, false, true)
        end

        if stamp.gold and setTarget(MATERIAL) then
            DrawRect(x, y, width, height, 255, 130, 255, 255, false, true)
        end
    end

    Stamps.ResetTarget()
end

--- Releases the render targets.
function Stamps.Release()
    Stamps.ResetTarget()
    for _, name in ipairs(TARGETS) do
        if Stamps.registered[name] and Util.IsTrue(IsNamedRendertargetRegistered(name)) then
            ReleaseNamedRendertarget(name)
        end
    end

    Stamps.registered = {}
end
