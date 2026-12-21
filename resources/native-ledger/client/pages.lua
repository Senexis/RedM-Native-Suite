-- The ledger's pages: what each page of the book shows, as handles with one key
-- per field of the game's UI files (ledger/ledger_root and its templates). The
-- book shows two pages at a time, a spread: the left page is an odd page, the
-- right page the even one after it. The game's ledger reads the spread from
-- Ledger.RtSpreadTop and Ledger.RtSpreadBottom, the two sheets of the open book,
-- each with a PageLeft and a PageRight. Every page holds four parts laid over each
-- other, each shown by its own Visible:
--   ContPage (contributions): a title, a balance carried over, 12 rows of name,
--     description and price, and a total
--   FullPage (upgrades): a title, a subtitle, a sketch, 4 upgrades with notes and
--     a price each, and a restock line with 4 prices
--   HalfPageTop and HalfPageBottom: half a page each, with a title, notes, a
--     sketch and a price
-- Each part, row, upgrade, restock price and half is a handle, by id ("page3",
-- "page3.contributions", "page3.contributions.row2", "page3.upgrades",
-- "page3.upgrades.upgrade1", "page3.upgrades.restock1", "page3.top",
-- "page3.bottom") and the book's own ("book"). The last resource to set a key
-- wins; when it stops, the key goes back to its default

local Util <const> = NativeLib.Util
local Databinding <const> = NativeLib.Natives.Databinding
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local OwnedKeys <const> = NativeLib.OwnedKeys

-- The container the ledger reads, and its two sheets
local ROOT <const> = "Ledger"
local SHEETS <const> = { "RtSpreadTop", "RtSpreadBottom" }

-- How many rows a contributions page has, and how many upgrades and restock
-- prices an upgrades page has
local ROW_COUNT <const> = 12
local UPGRADE_COUNT <const> = 4

--- Checks a text key, which also takes false for none.
---@param value any The value.
---@return boolean ok
---@return string want
local function checkTextOrFalse(value)
    return value == false or Text.IsText(value), "a text or false"
end

--- Checks a texture key: a texture dictionary's name, which is also its texture's,
--- or false for none.
---@param value any
---@return boolean ok
---@return string want
local function checkTexture(value)
    return value == false or (type(value) == "string" and value ~= ""), "a texture name or false"
end

--- Checks an amount of money in dollars, or false for none.
---@param value any
---@return boolean ok
---@return string want
local function checkMoney(value)
    return value == false or (type(value) == "number" and value >= 0), "a number of dollars from 0, or false"
end

--- Checks the book's page count.
---@param value any
---@return boolean ok
---@return string want
local function checkCount(value)
    return math.type(value) == "integer" and value >= 1, "a whole number from 1"
end

-- The fields of each kind of handle: each key's field in the handle's container,
-- its kind ("bool", "label" for a text the UI shows by its key, "raw" for a plain
-- string, "hash" for a texture, "cents" for dollars written as cents, or "book"
-- for the book's own), how it's checked and its default. The book's handle's
-- fields lie in the container itself, written while the book is open. A key
-- whose default is nil is written only once it is set, so the UI file's own
-- value shows until then
local KINDS <const> = {
    book = {
        pages = { kind = "book", check = checkCount, default = 2 },
        -- The camp money HUD (hud/money_ammo): the funds and the supplies level
        campMoney = {
            field = "CampMoneyDonated",
            kind = "cents",
            check = checkMoney,
            default = false,
        },
        campLevel = {
            field = "CampMoneyLevel",
            kind = "raw",
            check = checkTextOrFalse,
            default = false,
        },
    },
    contributions = {
        visible = {
            field = "Visible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        title = { field = "Title", kind = "label", check = checkTextOrFalse, default = false },
        carriedVisible = {
            field = "Carried.Visible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        carried = { field = "Carried.Price", kind = "raw", check = checkTextOrFalse, default = "" },
        totalVisible = {
            field = "Total.Visible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        total = { field = "Total.Price", kind = "raw", check = checkTextOrFalse, default = "" },
    },
    row = {
        visible = {
            field = "Visible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        name = { field = "Name", kind = "label", check = checkTextOrFalse, default = false },
        description = {
            field = "Description",
            kind = "label",
            check = checkTextOrFalse,
            default = false,
        },
        price = { field = "Price", kind = "raw", check = checkTextOrFalse, default = "" },
    },
    upgrades = {
        visible = {
            field = "Visible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        title = { field = "Title", kind = "label", check = checkTextOrFalse, default = false },
        subtitle = {
            field = "SubTitle",
            kind = "label",
            check = checkTextOrFalse,
            default = false,
        },
        sketch = { field = "SketchTexture", kind = "hash", check = checkTexture, default = false },
        restock = {
            field = "ShowRestock",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        restockDivider = { field = "Texture", kind = "hash", check = checkTexture },
    },
    upgrade = {
        visible = {
            field = "Visible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        title = { field = "Title", kind = "label", check = checkTextOrFalse, default = false },
        notes = { field = "Notes", kind = "label", check = checkTextOrFalse, default = false },
        crossedOut = {
            field = "CrossedOut",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        crossOut = { field = "CrossedOutTexture", kind = "hash", check = checkTexture },
        price = { field = "Price.Price", kind = "raw", check = checkTextOrFalse, default = "" },
        priceVisible = { field = "Price.Visible", kind = "bool", check = OwnedKeys.CheckBoolean },
        priceCrossedOut = {
            field = "Price.CrossedOut",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        priceCrossOut = { field = "Price.CrossedOutTexture", kind = "hash", check = checkTexture },
    },
    restock = {
        visible = {
            field = "Visible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        price = { field = "Price", kind = "raw", check = checkTextOrFalse, default = "" },
        crossedOut = {
            field = "CrossedOut",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        crossOut = { field = "CrossedOutTexture", kind = "hash", check = checkTexture },
    },
    half = {
        visible = {
            field = "Visible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        title = { field = "Title", kind = "label", check = checkTextOrFalse, default = false },
        notes = { field = "Notes", kind = "label", check = checkTextOrFalse, default = false },
        sketch = { field = "SketchTexture", kind = "hash", check = checkTexture, default = false },
        crossedOut = {
            field = "CrossedOut",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        price = { field = "Price.Price", kind = "raw", check = checkTextOrFalse, default = "" },
        priceVisible = { field = "Price.Visible", kind = "bool", check = OwnedKeys.CheckBoolean },
        priceCrossedOut = {
            field = "Price.CrossedOut",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        priceCrossOut = { field = "Price.CrossedOutTexture", kind = "hash", check = checkTexture },
    },
}

-- The key names of each kind, for the problem texts
local KEY_NAMES <const> = {}
for kind, keys in pairs(KINDS) do
    local names = {}
    for key in pairs(keys) do
        names[#names + 1] = key
    end

    table.sort(names)
    KEY_NAMES[kind] = table.concat(names, ", ")
end

---@class Pages
---@field keys table<string, NativeLibOwnedKeysInstance> The keys resources set, by
--- handle id, made when a resource first sets one.
---@field spread integer? The spread on the open book's sheets, from 1; nil while
--- the book is closed.
---@field focus string? The id of the price the player points at.
local Pages = {
    keys = {},
    spread = nil,
    focus = nil,
}
NativeLedger.Pages = Pages

Pages.ROOT = ROOT
Pages.ROW_COUNT = ROW_COUNT
Pages.UPGRADE_COUNT = UPGRADE_COUNT

--- Reads a handle's id: its kind, its page, and its number or half.
---@param id any The handle's id.
---@return string? kind Nil for an id that isn't a handle's.
---@return integer? page
---@return any part The row, upgrade or restock number, or "top" or "bottom".
function Pages.ParseId(id)
    if id == "book" then return "book" end
    if type(id) ~= "string" then return nil end

    local page, rest = id:match("^page(%d+)(.*)$")
    page = tonumber(page)
    if not page or page < 1 then return nil end
    if rest == ".contributions" or rest == ".upgrades" then return rest:sub(2), page end
    if rest == ".top" or rest == ".bottom" then return "half", page, rest:sub(2) end

    local kind, number = rest:match("^%.%a+%.(%a+)(%d+)$")
    number = tonumber(number)
    if not number or number < 1 then return nil end
    if kind == "row" and rest:match("^%.contributions%.") and number <= ROW_COUNT then
        return kind, page, number
    end

    if (kind == "upgrade" or kind == "restock") and rest:match("^%.upgrades%.") and number <= UPGRADE_COUNT then
        return kind, page, number
    end

    return nil
end

--- Gets the container of a handle on one side of a sheet.
---@param base string The side's container, such as Ledger.RtSpreadTop.PageLeft.
---@param kind string The handle's kind.
---@param part any Its number or half.
---@return string path
local function getContainer(base, kind, part)
    if kind == "book" then return base end
    if kind == "contributions" then return base .. ".ContPage" end
    if kind == "row" then return ("%s.ContPage.Contribution%d"):format(base, part - 1) end
    if kind == "upgrades" then return base .. ".FullPage" end
    if kind == "upgrade" then return ("%s.FullPage.Upgrade%d"):format(base, part - 1) end
    if kind == "restock" then return ("%s.FullPage.Restock%d"):format(base, part - 1) end
    if part == "top" then return base .. ".HalfPageTop" end
    return base .. ".HalfPageBottom"
end

--- Gets a key as it shows: the one a resource set, or its default.
---@param id string The handle's id.
---@param key string The key.
---@return any value
function Pages.Get(id, key)
    local kind = Pages.ParseId(id)
    local definition = kind and KINDS[kind][key]
    if not definition then return nil end

    local keys = Pages.keys[id]
    if keys then return keys:Get(key) end
    return definition.default
end

--- Gets the ids of every handle on a page, the page's parts first.
---@param page integer The page.
---@return string[] ids
function Pages.GetIds(page)
    local prefix = "page" .. page
    local ids = {
        prefix .. ".contributions",
        prefix .. ".upgrades",
        prefix .. ".top",
        prefix .. ".bottom",
    }
    for row = 1, ROW_COUNT do
        ids[#ids + 1] = ("%s.contributions.row%d"):format(prefix, row)
    end

    for number = 1, UPGRADE_COUNT do
        ids[#ids + 1] = ("%s.upgrades.upgrade%d"):format(prefix, number)
        ids[#ids + 1] = ("%s.upgrades.restock%d"):format(prefix, number)
    end

    return ids
end

--- Gets where a page lies on the open book: its side's container on each sheet.
--- A page off the open spread lies nowhere.
---@param page integer The page.
---@return string[]? bases The side's container on each sheet; nil off the spread.
local function getBases(page)
    if not Pages.spread or math.ceil(page / 2) ~= Pages.spread then return nil end

    local side = page % 2 == 1 and "PageLeft" or "PageRight"
    return {
        ("%s.%s.%s"):format(ROOT, SHEETS[1], side),
        ("%s.%s.%s"):format(ROOT, SHEETS[2], side),
    }
end

--- Writes one key of a handle on a side of a sheet, as it shows.
---@param base string The side's container.
---@param id string The handle's id.
---@param key string The key.
local function writeKey(base, id, key)
    local kind, _, part = Pages.ParseId(id)
    local definition = KINDS[kind][key]
    local value = Pages.Get(id, key)
    if definition.kind == "book" or value == nil then return end

    local path = getContainer(base, kind, part) .. "." .. definition.field
    if definition.kind == "label" then
        Bind.Set(path, "label", Bind.GetLabel(value or nil))
    elseif definition.kind == "raw" then
        Bind.Set(path, "raw", Text.ToString(value or ""))
    elseif definition.kind == "cents" then
        Bind.Set(path, "int", Format.ToCents(value or 0))
    else
        Bind.Set(path, definition.kind, value)
    end
end

--- Gets the container of a price on a side of a sheet: the price template the
--- circle and the mouse's Hovered belong to.
---@param base string The side's container.
---@param id string The price's handle id.
---@return string path
local function getPriceContainer(base, id)
    local kind, _, part = Pages.ParseId(id)
    local container = getContainer(base, kind, part)
    if kind == "restock" then return container end
    return container .. ".Price"
end

--- Writes a price's highlight on a side of a sheet: whether the player points at
--- it. Hovered is added once as false, as the UI writes it while the mouse is over
--- the price.
---@param base string The side's container.
---@param id string The price's handle id.
local function writeHighlight(base, id)
    local container = getPriceContainer(base, id)
    Bind.Set(container .. ".Highlighted", "bool", Pages.focus == id)
    if Bind.fields[container .. ".Hovered"] == nil then
        Bind.Set(container .. ".Hovered", "bool", false)
    end
end

-- The kinds whose price the player can point at
local PRICED <const> = { upgrade = true, restock = true, half = true }

--- Writes every key of a page on one side of both sheets.
---@param page integer The page.
---@param sheets integer[]? The sheets to write, 1 (top) and 2 (bottom); both by
--- default.
function Pages.WritePage(page, sheets)
    local bases = getBases(page)
    if not bases then return end

    for _, sheet in ipairs(sheets or { 1, 2 }) do
        for _, id in ipairs(Pages.GetIds(page)) do
            local kind = Pages.ParseId(id)
            for key in pairs(KINDS[kind]) do
                writeKey(bases[sheet], id, key)
            end

            if PRICED[kind] then
                writeHighlight(bases[sheet], id)
            end
        end
    end
end

--- Gets where a handle's keys are written: the container on each sheet its page
--- lies on, or the ledger's container for the book's own while the book is open.
---@param id string The handle's id.
---@return string[]? bases Nil when it isn't on the open book.
local function getKeyBases(id)
    local kind, page = Pages.ParseId(id)
    if kind == "book" then return Pages.spread and { ROOT } or nil end
    return page and getBases(page)
end

--- Writes the open spread's two pages, and the book's own fields.
---@param sheets integer[]? The sheets to write; both by default.
function Pages.WriteSpread(sheets)
    if not Pages.spread then return end

    for key in pairs(KINDS.book) do
        writeKey(ROOT, "book", key)
    end

    Pages.WritePage(Pages.spread * 2 - 1, sheets)
    Pages.WritePage(Pages.spread * 2, sheets)
end

--- Moves the player's pointer to a price, writing the highlights it changes.
---@param id string? The price's handle id; nil for none.
function Pages.SetFocus(id)
    local previous = Pages.focus
    Pages.focus = id
    -- The previous pointer can be nil, which would stop ipairs early
    local changes = { previous, id }
    for index = 1, 2 do
        local changed = changes[index]
        local _, page = Pages.ParseId(changed)
        local bases = page and getBases(page)
        for _, base in ipairs(bases or {}) do
            writeHighlight(base, changed)
        end
    end
end

--- Checks whether a price shows on the open spread, so the player can point at it.
---@param id string The price's handle id.
---@return boolean
function Pages.IsPriceShown(id)
    local kind, page = Pages.ParseId(id)
    if not PRICED[kind] then return false end

    local price = Pages.Get(id, "price")
    if not Pages.Get(id, "visible") or price == "" or price == false then return false end
    if kind == "half" then return Pages.Get(id, "priceVisible") ~= false end

    local part = ("page%d.upgrades"):format(page)
    if not Pages.Get(part, "visible") then return false end
    if kind == "restock" then return Pages.Get(part, "restock") == true end
    return Pages.Get(id, "priceVisible") ~= false
end

--- Gets every price on the open spread, shown or not, in reading order: the left
--- page's, then the right page's, each from the top half, through the levels and
--- the restock line to the bottom half.
---@return string[] ids
local function getSpreadPrices()
    local ids = {}
    if not Pages.spread then return ids end

    for page = Pages.spread * 2 - 1, Pages.spread * 2 do
        local prefix = "page" .. page
        ids[#ids + 1] = prefix .. ".top"
        for number = 1, UPGRADE_COUNT do
            ids[#ids + 1] = ("%s.upgrades.upgrade%d"):format(prefix, number)
        end

        for number = 1, UPGRADE_COUNT do
            ids[#ids + 1] = ("%s.upgrades.restock%d"):format(prefix, number)
        end

        ids[#ids + 1] = prefix .. ".bottom"
    end

    return ids
end

--- Gets the prices the player can point at on the open spread, in reading order.
---@return string[] ids
function Pages.GetPrices()
    local ids = {}
    for _, id in ipairs(getSpreadPrices()) do
        if Pages.IsPriceShown(id) then
            ids[#ids + 1] = id
        end
    end

    return ids
end

--- Checks whether the UI marks a price as under the mouse, on either sheet.
---@param id string The price's handle id.
---@return boolean
local function isHovered(id)
    for _, base in ipairs(getBases(select(2, Pages.ParseId(id))) or {}) do
        local handle = Bind.containers[getPriceContainer(base, id)]
        if Bind.IsValid(handle) then
            if Databinding.ReadDataBoolFromParent(handle, "Hovered") then return true end
        end
    end

    return false
end

--- Gets the price under the mouse on the open spread: the first price that shows
--- whose Hovered the UI set.
---@return string? id Nil when the mouse is over no price.
function Pages.GetHovered()
    for _, id in ipairs(Pages.GetPrices()) do
        if isHovered(id) then return id end
    end

    return nil
end

--- Gets the price to point at in place of one that no longer shows, such as a
--- level's price once it is bought: the next price that shows in reading order,
--- else the last one before it.
---@param id string The price's handle id.
---@return string? id Nil when no price shows on the spread.
function Pages.GetNearestPrice(id)
    local prices = getSpreadPrices()
    local index = nil
    for position, candidate in ipairs(prices) do
        if candidate == id then
            index = position
        end
    end

    if not index then return Pages.GetPrices()[1] end

    for position = index + 1, #prices do
        if Pages.IsPriceShown(prices[position]) then return prices[position] end
    end

    for position = index - 1, 1, -1 do
        if Pages.IsPriceShown(prices[position]) then return prices[position] end
    end

    return nil
end

--- Sets one of a handle's keys, checking it, and writes it at once while its page
--- is on the open book.
---@param id string The handle's id.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Pages.Set(id, key, value, resource)
    local kind = Pages.ParseId(id)
    if not kind then return false, ("%q isn't a handle of the ledger"):format(tostring(id)) end

    Pages.keys[id] = Pages.keys[id] or OwnedKeys.New(KINDS[kind], id, KEY_NAMES[kind])
    local ok, problem = Pages.keys[id]:Set(key, value, resource)
    if not ok then return false, problem end

    -- Write it on both sheets while its page shows
    for _, base in ipairs(getKeyBases(id) or {}) do
        writeKey(base, id, key)
    end

    Util.Trace("A ledger key was set:", {
        { "Handle", id },
        { "Key", key },
        { "Value", value == nil and "default" or Text.ToString(value) },
        { "Resource", resource },
    })
    return true
end

--- Gives back every key a resource set.
---@param resource string The resource.
function Pages.Forget(resource)
    for id, keys in pairs(Pages.keys) do
        local bases = getKeyBases(id)
        for _, key in ipairs(keys:Forget(resource)) do
            for _, base in ipairs(bases or {}) do
                writeKey(base, id, key)
            end
        end
    end
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    Pages.WriteSpread()
end)
