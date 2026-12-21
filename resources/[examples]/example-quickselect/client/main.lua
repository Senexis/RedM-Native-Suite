-- The quick select example: puts food and horse treats in the item wheel and uses
-- one when the player picks it, names a horse for the horse item wheel's panel,
-- puts bait and a lure in the fishing wheel and marks the one picked as on the
-- line, blocks the wheels, cancels the put away prompt, and prints every wheel
-- event. Only the public API is used:
-- NativeQuickSelect from @native-quickselect/client/api.lua and the library's Text
-- and Feed for the example's texts

local Text <const> = NativeLib.Text
local Feed <const> = NativeLib.Feed
local Config <const> = ExampleQuickselect.Config

-- The example's items and their counts: food for the item wheel, treats for the
-- horse item wheel, tackle for the fishing wheel's bait and lure slots
local ITEMS <const> = {
    CONSUMABLE_BREAD_ROLL = 3,
    CONSUMABLE_APPLE = 2,
    CONSUMABLE_COFFEE = 1,
    CONSUMABLE_CARROT = 4,
    CONSUMABLE_HAYCUBE = 2,
    UPGRADE_FSH_BAIT_WORM = 10,
    UPGRADE_FSH_BAIT_LURE_RIVER = 1,
}

-- The example's tackle, by item: the kind SetTackle marks when it is picked
local TACKLE <const> = {
    UPGRADE_FSH_BAIT_WORM = "bait",
    UPGRADE_FSH_BAIT_LURE_RIVER = "lure",
}

-- The wheel events, each printed while "events" is on
local EVENTS <const> = { "open", "close", "wheel", "slot", "highlight", "select", "putAway" }

-- What the commands switch
local tackle = "bait"
local blocked = false
local keepRod = false
local printing = false

--- Shows a short notice.
---@param key string The example's text key.
---@param values table? The text's placeholders.
local function notify(key, values)
    Feed.PostHelp(Text.Translate(key, values), 3000)
end

--- Puts the example's items in the wheels.
local function reset()
    for item, count in pairs(ITEMS) do
        NativeQuickSelect.SetItem(item, count)
    end
end

reset()
NativeQuickSelect.SetTackle(tackle)

-- Picking the example's tackle puts it on the line; picking its food or treats
-- uses one
NativeQuickSelect.AddEventHandler("select", function(event)
    local kind = TACKLE[event.item]
    if kind then
        tackle = kind
        NativeQuickSelect.SetTackle(tackle)
        notify("tackle." .. tackle)
        return
    end

    local count = NativeQuickSelect.GetItems()[event.item]
    if not count then return end

    NativeQuickSelect.SetItem(event.item, count - 1)
    notify("used", { item = Text.Translate("items." .. event.item) })
end)

-- The put away prompt keeps the rod in hand while "keeprod" is on
NativeQuickSelect.AddEventHandler("putAway", function()
    return not keepRod
end, { phase = "before" })

-- Every event, printed while "events" is on, with every resource's items
for _, name in ipairs(EVENTS) do
    NativeQuickSelect.AddEventHandler(name, function(event)
        if printing then
            print(("[ExampleQuickselect] %s %s"):format(name, json.encode(event)))
        end
    end, { allResources = true })
end

--- Names the horse the player rides or stands next to.
local function nameHorse()
    local ped = PlayerPedId()
    local horse = GetMount(ped)
    if horse == 0 then
        horse = Citizen.InvokeNative(0x0501D52D24EA8934, true, Citizen.ResultAsInteger()) -- _HUD_CHECK_CLOSEST_HORSE
    end

    if horse == 0 or horse == ped then
        notify("horse.none")
        return
    end

    NativeQuickSelect.SetHorseInfo(horse, {
        name = Text.Translate("horse.name"),
        coat = "COAT_PALDAP",
        handling = "HORSE_HANDLING_STANDARD",
        owned = true,
    })
    notify("horse.named")
end

-- What each command does
local COMMANDS <const> = {
    horse = nameHorse,
    tackle = function()
        tackle = tackle == "bait" and "lure" or "bait"
        NativeQuickSelect.SetTackle(tackle)
        notify("tackle." .. tackle)
    end,
    block = function()
        blocked = not blocked
        NativeQuickSelect.SetBlocked(blocked)
        notify(blocked and "blocked" or "unblocked")
    end,
    keeprod = function()
        keepRod = not keepRod
        notify(keepRod and "keepRod" or "putsAway")
    end,
    events = function()
        printing = not printing
        notify(printing and "events" or "eventsOff")
    end,
    reset = function()
        reset()
        notify("reset")
    end,
    clear = function()
        NativeQuickSelect.ClearItems()
        notify("cleared")
    end,
}

RegisterCommand(Config.command, function(_, arguments)
    local command = COMMANDS[arguments[1] or ""]
    if command then
        command()
    else
        notify("help")
    end
end, false)
