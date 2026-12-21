-- The bounty board: the posters the game draws on the board's props, and the
-- flow block that draws them. The board's scene (mp_bounty_board/bounty_board)
-- renders to the bounty poster models' render target: slot 1 on
-- mp005_p_mp_bountyposter01x, 2 on 02x and 3 on 03x. Each slot holds a wanted
-- poster (Poster0-2) and a legendary poster (legendaryPoster0-2), and the third
-- an advert (advertPoster2), all read from the bounty_board_data container. The
-- last resource to set a key wins; when it stops, the key goes back to its
-- default

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys
local Flow <const> = NativeLib.Flow
local Config <const> = NativeBounties.Config

-- The container the board's scene reads
local ROOT <const> = "bounty_board_data"

-- The board's flow block, the entry the game's scripts enter it at, and the state
-- machine they create on it, known by its hash alone
local FLOW <const> = "mp_bounty_board/bounty_board_flow"
local ENTRY <const> = "bounty_board"
local MACHINE <const> = 0xAA5FE152

-- How many slots the board has, and the slot that also takes the advert
local SLOT_COUNT <const> = 3
local ADVERT_SLOT <const> = 3

-- The poster templates the wanted poster's style picks (POSTER_TEMPLATE_1 to 5)
local STYLE_COUNT <const> = 5

-- The most stars a legendary poster shows
local STAR_COUNT <const> = 5

--- Checks a wanted poster's style.
---@param value any
---@return boolean ok
---@return string want
local function checkStyle(value)
    return math.type(value) == "integer" and value >= 1 and value <= STYLE_COUNT, "a whole number from 1 to 5"
end

--- Checks a wanted poster's difficulty, which only the game's scripts read.
---@param value any
---@return boolean ok
---@return string want
local function checkDifficulty(value)
    return math.type(value) == "integer" and value >= 0, "a whole number from 0"
end

--- Checks a legendary poster's stars.
---@param value any
---@return boolean ok
---@return string want
local function checkStars(value)
    return math.type(value) == "integer" and value >= 0 and value <= STAR_COUNT, "a whole number from 0 to 5"
end

--- Checks an image: { dict, texture }, or false for none.
---@param value any
---@return boolean ok
---@return string want
local function checkImage(value)
    return value == false or Bind.ReadImage(value) ~= nil, "{ dict, texture } or false"
end

-- Each wanted poster key: its field in the poster's container, its kind, how it's
-- checked and its default. The image writes two fields, txd and tex. The game's
-- scripts write difficulty and isDiffVisible too, which no poster shows
local POSTER_KEYS <const> = {
    visible = {
        field = "isVisible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    style = { field = "type", kind = "int", check = checkStyle, default = 1 },
    header = { field = "header", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    reward = { field = "price", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    name = { field = "name", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    body = { field = "body", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    image = { kind = "image", check = checkImage, default = false },
    difficulty = { field = "difficulty", kind = "int", check = checkDifficulty, default = 0 },
    difficultyVisible = {
        field = "isDiffVisible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
}

-- Each legendary poster key. Its poster reads only the picture and the stars: the
-- game's scripts write the header too, which no poster shows, so a legendary
-- bounty's name goes in its picture
local LEGENDARY_KEYS <const> = {
    visible = {
        field = "isVisible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    header = { field = "header", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    image = { kind = "image", check = checkImage, default = false },
    stars = { field = "setDifficulty", kind = "int", check = checkStars, default = 0 },
}

-- The advert's one key. The board's flow streams a template for it,
-- template_advert_poster, that no file in the game holds, so it draws nothing: the
-- slot shows a blank sheet
local ADVERT_KEYS <const> = {
    visible = {
        field = "isVisible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
}

-- The key names, for the problem texts
local KEY_NAMES <const> = {
    poster = "visible, style, header, reward, name, body, image, difficulty and difficultyVisible",
    legendary = "visible, header, image and stars",
    advert = "visible",
}

-- Each handle: its kind, its slot and its container
local HANDLES <const> = {
    advert = { kind = "advert", slot = ADVERT_SLOT, container = "advertPoster2" },
}
for slot = 1, SLOT_COUNT do
    HANDLES["poster" .. slot] = {
        kind = "poster",
        slot = slot,
        container = ("Poster%d"):format(slot - 1),
    }
    HANDLES["legendary" .. slot] = {
        kind = "legendary",
        slot = slot,
        container = ("legendaryPoster%d"):format(slot - 1),
    }
end

-- The keys of each kind
local KIND_KEYS <const> = {
    poster = POSTER_KEYS,
    legendary = LEGENDARY_KEYS,
    advert = ADVERT_KEYS,
}

---@class Board
---@field keys table<string, NativeLibOwnedKeysInstance> The keys resources set, by
--- handle.
---@field shownBy table<string, boolean> The resources that show the board.
---@field block integer? The board's flow block, while it is requested.
---@field machine boolean Whether we created the board's state machine.
---@field loading boolean Whether the flow block is loading.
---@field generation integer Counts the shows and hides, so a load that a hide
--- overtook stops.
local Board = {
    keys = {},
    shownBy = {},
    block = nil,
    machine = false,
    loading = false,
    generation = 0,
}
NativeBounties.Board = Board

Board.SLOT_COUNT = SLOT_COUNT
Board.ADVERT_SLOT = ADVERT_SLOT

for id, handle in pairs(HANDLES) do
    Board.keys[id] = OwnedKeys.New(KIND_KEYS[handle.kind], id, KEY_NAMES[handle.kind])
end

--- Checks whether a handle is one of the board's.
---@param id any
---@return boolean
function Board.IsHandle(id)
    return HANDLES[id] ~= nil
end

--- Gets a handle's kind and slot.
---@param id string The handle.
---@return string? kind "poster", "legendary" or "advert"; nil for no handle.
---@return integer? slot 1 to 3.
function Board.Describe(id)
    local handle = HANDLES[id]
    if not handle then return nil end
    return handle.kind, handle.slot
end

--- Gets a key as it shows: the one a resource set, or its default.
---@param id string The handle.
---@param key string The key.
---@return any value
function Board.Get(id, key)
    local keys = Board.keys[id]
    if not keys then return nil end
    return keys:Get(key)
end

--- Gets the handle a slot shows: its wanted poster when that shows, else its
--- legendary poster, else the advert, as the game shows one at a time.
---@param slot integer 1 to 3.
---@return string? id Nil when the slot shows nothing.
function Board.GetShown(slot)
    if Board.Get("poster" .. slot, "visible") then return "poster" .. slot end
    if Board.Get("legendary" .. slot, "visible") then return "legendary" .. slot end
    if slot == ADVERT_SLOT and Board.Get("advert", "visible") then return "advert" end
    return nil
end

--- Writes an image's two fields once its texture dictionary has loaded, as the
--- game's scripts wait for it, and none until then.
---@param id string The handle.
---@param path string The container's dotted path.
local function writeImage(id, path)
    local value = Board.Get(id, "image")
    local dict, texture = Bind.ReadImage(value)
    if not dict or Bind.IsDictReady(dict) then
        Bind.Set(path .. ".txd", "hash", dict)
        Bind.Set(path .. ".tex", "hash", texture)
        return
    end

    Bind.Set(path .. ".txd", "hash", 0)
    Bind.Set(path .. ".tex", "hash", 0)
    CreateThread(function()
        local loaded = Util.WaitFor(function()
            return Board.Get(id, "image") ~= value or Bind.IsDictReady(dict)
        end, Config.loadTimeoutMs)

        if Board.Get(id, "image") ~= value then return end
        if not loaded then
            Util.Warn("A poster's texture dictionary did not load. Showing no image.", {
                { "Handle", id },
                { "Dictionary", dict },
            })
            return
        end

        Bind.Set(path .. ".txd", "hash", dict)
        Bind.Set(path .. ".tex", "hash", texture)
    end)
end

--- Writes one key to its field, as it shows.
---@param id string The handle.
---@param key string The key.
local function write(id, key)
    local handle = HANDLES[id]
    local definition = KIND_KEYS[handle.kind][key]
    local path = ROOT .. "." .. handle.container
    if definition.kind == "image" then
        writeImage(id, path)
        return
    end

    local value = Board.Get(id, key)
    if definition.kind == "raw" then
        value = Text.ToString(value)
    end

    Bind.Set(path .. "." .. definition.field, definition.kind, value)
end

--- Writes every key of every handle, as they show.
local function writeAll()
    for id, handle in pairs(HANDLES) do
        for key in pairs(KIND_KEYS[handle.kind]) do
            write(id, key)
        end
    end
end

--- Sets one of a handle's keys, checking it, and writes it at once.
---@param id string The handle: poster1 to poster3, legendary1 to legendary3, or
--- advert.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Board.Set(id, key, value, resource)
    local handle = HANDLES[id]
    if not handle then
        return false, ('%q isn\'t a handle of the board: "poster1" to "poster3", "legendary1" to "legendary3" or "advert"'):format(tostring(id))
    end

    local ok, problem = Board.keys[id]:Set(key, value, resource)
    if not ok then return false, problem end

    write(id, key)
    Util.Trace("A bounty board key was set:", {
        { "Handle", id },
        { "Key", key },
        { "Value", value == nil and "default" or Text.ToString(value) },
        { "Resource", resource },
    })
    return true
end

-- ===================================================================
-- Showing the Board
-- ===================================================================

--- Checks whether the board draws on the poster props now: its flow block is
--- entered and its state machine runs.
---@return boolean
function Board.IsShown()
    return Board.machine
end

--- Checks whether any resource shows the board.
---@return boolean
local function isWanted()
    return next(Board.shownBy) ~= nil
end

--- Loads the board's flow block, enters it and creates its state machine, as the
--- game's scripts do when the player nears a board. Runs in its own thread.
local function load()
    local generation = Board.generation
    Board.loading = true
    Board.block = Board.block or Flow.Request(FLOW)
    local loaded = Util.WaitFor(function()
        return Board.generation ~= generation or Flow.IsLoaded(Board.block)
    end, Config.loadTimeoutMs)

    Board.loading = false
    if Board.generation ~= generation then return end
    if not loaded then
        Util.Warn("The bounty board's flow block did not load. Not showing the board.", {
            { "Flow", FLOW },
        })
        Flow.Release(Board, MACHINE)
        return
    end

    local entered = Flow.Enter(Board.block, ENTRY, MACHINE)
    Board.machine = entered and Flow.StateMachineExists(MACHINE)
    if not Board.machine then
        Util.Warn("The bounty board's flow block could not be entered. Not showing the board.", {
            { "Flow", FLOW },
            { "Entry", ENTRY },
        })
    end
end

--- Shows the board on the poster props for a resource: the first show loads the
--- flow block. The board shows while any resource shows it.
---@param resource string The resource that shows it.
function Board.Show(resource)
    local wasWanted = isWanted()
    Board.shownBy[resource] = true
    if wasWanted then return end

    Board.generation = Board.generation + 1
    CreateThread(load)
end

--- Stops showing the board for a resource; the last one to stop takes it off the
--- props and releases the flow block.
---@param resource string The resource that showed it.
function Board.Hide(resource)
    if not Board.shownBy[resource] then return end

    Board.shownBy[resource] = nil
    if isWanted() then return end

    Board.generation = Board.generation + 1
    Flow.Release(Board, MACHINE)
end

--- Gets the resources that show the board.
---@return string[] resources Sorted by name.
function Board.GetShownBy()
    local resources = {}
    for resource in pairs(Board.shownBy) do
        resources[#resources + 1] = resource
    end

    table.sort(resources)
    return resources
end

-- ===================================================================
-- Start & Stop
-- ===================================================================

--- Writes every key's default, so the board's scene has its container from the
--- start with every poster hidden.
function Board.Start()
    writeAll()
end

--- Gives back every key a resource set, and stops showing the board for it.
---@param resource string The resource.
function Board.Forget(resource)
    for id, keys in pairs(Board.keys) do
        for _, key in ipairs(keys:Forget(resource)) do
            write(id, key)
        end
    end

    Board.Hide(resource)
end

--- Hides every poster and takes the board off the props, when this resource
--- stops.
function Board.Release()
    for _, keys in pairs(Board.keys) do
        keys:Clear()
    end

    writeAll()
    Board.shownBy = {}
    Board.generation = Board.generation + 1
    Flow.Release(Board, MACHINE)
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    writeAll()
end)
