-- /native_shelf: the resource's own command, for integrators checking what the
-- shelves answer
--   /native_shelf state   prints the store mode and every item with its answer

local Util <const> = NativeLib.Util
local Items <const> = NativeShelf.Items

--- Prints the mode and the items.
local function printState()
    local details = {
        { "Mode", Items.mode or "the game's" },
        { "Mode set by", Items.modeOwner or "nobody" },
    }
    for _, id in ipairs(Items.GetIds()) do
        local entry = Items.Get(id)
        local flags, price = Items.BuildAnswer(id)
        details[#details + 1] = {
            entry.name or Util.ToHex(id),
            ("price %d, flags %d (%s)"):format(price, flags, entry.owner),
        }
    end

    Util.Log("The shelves:", details)
end

RegisterCommand("native_shelf", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_shelf state")
end, false)
