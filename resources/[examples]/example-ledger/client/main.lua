-- The ledger example: /ledger lays the camp's ledger in front of the player, on a
-- crate, and the player reads it: the previous and next page controls turn the
-- pages, the arrows or the mouse point at a price and Accept or a click buys it
-- from the camp's funds. Back closes the book.
--   /ledger                  opens the ledger
--   /ledger donate [dollars] gives money to the camp, which the ledger lists
--   /ledger close            closes the ledger
-- The camp, its rules and what the pages say are ExampleLedger.Camp
-- (client/camp.lua); native-ledger only shows the pages, through NativeLedger
-- from @native-ledger/client/api.lua

local Util <const> = NativeLib.Util
local Config <const> = ExampleLedger.Config
local Camp <const> = ExampleLedger.Camp

-- What /ledger can do, for its usage line
local USAGE <const> = "/ledger [donate [dollars] | close]"

-- How long we wait for the crate's model to load
local MODEL_TIMEOUT_MS <const> = 5000

---@class Place
---@field table integer? The crate under the book while the ledger is open.
local Place = { table = nil }

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleLedger] " .. text)
end

--- Gets where the book lies: in front of the player, at the height the game's
--- scene reads a book at, facing the player.
---@return vector3 coords
---@return number heading
local function getPlace()
    local ped = PlayerPedId()
    local heading = GetEntityHeading(ped)
    local coords = GetEntityCoords(ped, true, false)
    local floor = coords.z - (tonumber(GetEntityHeightAboveGround(ped)) or 0.0)

    -- The game's heading turns counterclockwise from north
    local radians = math.rad(heading)
    local x = coords.x - math.sin(radians) * Config.bookDistanceM
    local y = coords.y + math.cos(radians) * Config.bookDistanceM
    return vector3(x, y, floor + Config.bookHeightM), heading
end

--- Puts a crate under the book, when the config names one.
---@param coords vector3 Where the book lies.
---@param heading number The way it faces.
local function placeTable(coords, heading)
    if not Config.tableModel then return end

    local model = joaat(Config.tableModel)
    RequestModel(model, false)
    local loaded = Util.WaitFor(function()
        return Util.IsTrue(HasModelLoaded(model))
    end, MODEL_TIMEOUT_MS)
    if not loaded then return end

    local floor = coords.z - Config.bookHeightM
    Place.table = CreateObjectNoOffset(model, coords.x, coords.y, floor, false, true, false, true)
    SetEntityHeading(Place.table, heading + 0.0)
    PlaceObjectOnGroundProperly(Place.table, false)
    FreezeEntityPosition(Place.table, true)
    SetModelAsNoLongerNeeded(model)
end

--- Takes the crate away.
local function removeTable()
    if Place.table and Util.IsTrue(DoesEntityExist(Place.table)) then
        DeleteEntity(Place.table)
    end

    Place.table = nil
end

--- Opens the ledger in front of the player.
local function open()
    if NativeLedger.IsOpen() then
        say("The ledger is open already (busy). /ledger close closes it.")
        return
    end

    Camp.Write()
    local coords, heading = getPlace()
    placeTable(coords, heading)
    local ok, reason = NativeLedger.Open({
        coords = coords,
        heading = heading,
        onFocus = function(event)
            say(("Pointing at %s%s."):format(event.handle.id, event.mouse and " with the mouse" or ""))
        end,
        onSelect = function(event)
            Camp.Buy(event.handle)
        end,
        onTurn = function(event)
            say(("Turned to pages %d & %d."):format(event.page, event.page + 1))
        end,
        onClose = function(event)
            removeTable()
            say(("The ledger closed (%s)."):format(event.reason))
        end,
    })
    if not ok then
        removeTable()
        say(("The ledger didn't open (%s)."):format(tostring(reason)))
    end
end

RegisterCommand("ledger", function(_, arguments)
    local action = arguments[1]
    if action == nil then
        CreateThread(open)
    elseif action == "donate" then
        Camp.Donate(tonumber(arguments[2]) or Config.donationDollars)
    elseif action == "close" then
        NativeLedger.Close()
    else
        say(USAGE)
    end
end, false)

-- When native-ledger starts, the keys this example set are there again, so only
-- a notice is printed
NativeLedger.AddEventHandler("start", function()
    say("native-ledger started again.")
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        removeTable()
    end
end)

-- Writes the ledger from a thread, once every script has loaded
CreateThread(Camp.Write)
