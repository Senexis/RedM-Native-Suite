-- The catalog's page layouts: which game template each one is, where its item
-- slots sit and what each slot shows. The same table lays sections out into
-- pages, writes the pages and builds the focus graph of a page
--
-- Slot kinds, after the templates the pages instance:
-- - grid: generic_grid_item, with Header (small line), SubHeader (the name),
--   Description, ItemPrice, PriceLabel, ItemOldPrice, tokens, ItemRank, the
--   picture or an advert picture
-- - advert: generic_advert_item, with an advert picture only
-- - single: the whole page (template_type_*, horse_template_1), with ItemName,
--   the big dollars and cents, ItemOldPrice, ItemRank, stat0..5 under Item0
-- - image: image_page, with a picture and ItemName
--
-- `game` is the game's id for the layout, which names its stamp layout.
-- Each slot's `picture` is the catalog picture an item shows there, in one of
-- the game's three sizes:
-- - a quarter page (GRID_OF_4_LAYOUT_0) for every grid slot, in grid3 and grid3b
--   too
-- - a half page (GRID_OF_3_LAYOUT_0) for the advert slot of grid3 and grid3b
-- - a full page (FULLPAGE_LAYOUT_1 to 6) for a single-item page, each drawn for
--   its own template

local Layouts = {}
NativeCatalog.Layouts = Layouts

-- The pictures of a grid slot and an advert slot
local GRID <const> = "GRID_OF_4_LAYOUT_0"
local ADVERT <const> = "GRID_OF_3_LAYOUT_0"

-- The layouts by name, with each slot's position as col and row. A wide slot
-- spans every column of its row
Layouts.byName = {
    grid3 = {
        game = "GRID_OF_3_LAYOUT_0",
        template = "three_items_type_1",
        slots = {
            { kind = "grid", col = 0, row = 0, picture = GRID },
            { kind = "grid", col = 1, row = 0, picture = GRID },
            { kind = "advert", col = 0, row = 1, wide = true, picture = ADVERT },
        },
    },
    grid3b = {
        game = "GRID_OF_3_LAYOUT_1",
        template = "three_items_type_2",
        slots = {
            { kind = "advert", col = 0, row = 0, wide = true, picture = ADVERT },
            { kind = "grid", col = 0, row = 1, picture = GRID },
            { kind = "grid", col = 1, row = 1, picture = GRID },
        },
    },
    grid4 = {
        game = "GRID_OF_4_LAYOUT_0",
        template = "four_items",
        slots = {
            { kind = "grid", col = 0, row = 0, picture = GRID },
            { kind = "grid", col = 1, row = 0, picture = GRID },
            { kind = "grid", col = 0, row = 1, picture = GRID },
            { kind = "grid", col = 1, row = 1, picture = GRID },
        },
    },
    image = {
        game = "ADVERT_FULLPAGE",
        template = "image_page",
        slots = { { kind = "image", col = 0, row = 0, wide = true, picture = "ADVERT_FULLPAGE" } },
    },
    horse = {
        game = "FULLPAGE_LAYOUT_6",
        template = "horse_template_1",
        slots = {
            {
                kind = "single",
                col = 0,
                row = 0,
                wide = true,
                horse = true,
                picture = "FULLPAGE_LAYOUT_6",
            },
        },
    },
}

for number = 1, 5 do
    Layouts.byName["single" .. number] = {
        game = "FULLPAGE_LAYOUT_" .. number,
        template = "template_type_" .. number,
        slots = {
            {
                kind = "single",
                col = 0,
                row = 0,
                wide = true,
                picture = "FULLPAGE_LAYOUT_" .. number,
            },
        },
    }
end

-- The index page's rows, and how many fit in one column. The index page has its
-- own layout, as no section sets it
Layouts.INDEX_ROWS = 16
Layouts.INDEX_COLUMN = 8

--- Gets the layout of a name.
---@param name any The layout's name, such as "grid4".
---@return table? layout Nil when there is no such layout.
function Layouts.Get(name)
    return Layouts.byName[name]
end

--- Gets the slots of a layout that hold items, in order: every slot but its
--- advert slots.
---@param name string The layout's name.
---@return integer[] slots Slot indexes (1-based).
function Layouts.GetItemSlots(name)
    local layout = Layouts.byName[name]
    local slots = {}
    if not layout then return slots end

    for index, slot in ipairs(layout.slots) do
        if slot.kind ~= "advert" then
            slots[#slots + 1] = index
        end
    end

    return slots
end

--- Gets the catalog picture an item shows on a layout: the picture of its first
--- item slot.
---@param name string The layout's name.
---@return string? picture The game's layout id the picture is named after.
function Layouts.GetPicture(name)
    local layout = Layouts.byName[name]
    local slot = layout and layout.slots[Layouts.GetItemSlots(name)[1]]
    return slot and slot.picture
end

--- Checks whether a layout is a single-item page, whose template follows the
--- item's picture.
---@param name any The layout's name.
---@return boolean
function Layouts.IsSingle(name)
    local layout = Layouts.byName[name]
    return layout ~= nil and layout.slots[1].kind == "single"
end

--- Checks whether a layout has an advert slot.
---@param name string The layout's name.
---@return boolean
function Layouts.HasAdvert(name)
    local layout = Layouts.byName[name]
    if not layout then return false end

    for _, slot in ipairs(layout.slots) do
        if slot.kind == "advert" then return true end
    end

    return false
end

--- Checks whether two slots share a column, counting wide slots as every column.
---@param first table A slot, with col and wide.
---@param second table The other slot.
---@return boolean
local function isSameColumn(first, second)
    return first.wide or second.wide or first.col == second.col
end

--- Adds the link from a slot to a neighbour, when the neighbour is the first one
--- found on that side.
---@param links table The links of the slot so far: { up, down, left, right }.
---@param slot table The slot.
---@param other table The neighbour to consider.
---@param otherIndex integer The neighbour's slot index.
local function addLink(links, slot, other, otherIndex)
    local sameColumn = isSameColumn(slot, other)
    if sameColumn and other.row == slot.row - 1 and not links.up then
        links.up = otherIndex
    elseif sameColumn and other.row == slot.row + 1 and not links.down then
        links.down = otherIndex
    elseif other.row == slot.row and not slot.wide and not other.wide then
        if other.col == slot.col - 1 then
            links.left = otherIndex
        elseif other.col == slot.col + 1 then
            links.right = otherIndex
        end
    end
end

--- Builds the focus graph of a page: for each slot index (1-based), the slot
--- reached by up, down, left and right inside the page.
---@param slots table[] The page's focusable slots, each with col, row and wide.
---@return table graph The links of each slot index: { up, down, left, right }.
function Layouts.GetGraph(slots)
    local graph = {}
    for index, slot in ipairs(slots) do
        local links = {}
        for otherIndex, other in ipairs(slots) do
            if otherIndex ~= index then
                addLink(links, slot, other, otherIndex)
            end
        end

        graph[index] = links
    end

    return graph
end

--- Gets the slot of a page nearest to a row, on its left or right edge: where
--- focus lands when it crosses over from the other page.
---@param slots table[] The page's focusable slots, each with col, row and wide.
---@param row integer The row focus leaves the other page from.
---@param edge string The edge of this page that faces the other page: "left" or
--- "right".
---@return integer? index The slot index (1-based); nil for a page with no slots.
function Layouts.GetEntry(slots, row, edge)
    local best = nil
    local bestScore = math.huge
    for index, slot in ipairs(slots) do
        local col = slot.col
        if slot.wide and edge == "left" then
            col = 0
        elseif slot.wide then
            col = 99
        end

        local edgeDistance = edge == "left" and col or (99 - col)
        local score = math.abs(slot.row - row) * 100 + edgeDistance
        if score < bestScore then
            best = index
            bestScore = score
        end
    end

    return best
end
