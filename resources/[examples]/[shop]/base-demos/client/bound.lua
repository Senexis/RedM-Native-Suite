-- Live & bound: rows whose keys are functions of a store and follow it by
-- themselves: rows that change when the store does, a toggle and a range bound
-- both ways, a poll of the player's speed, a list built from the store and menus
-- that refresh on an event or a timer. By Hand shows the same kind of changes made
-- with Update calls from a timer (live.lua)

-- Every outlaw the list can hold: it starts with the first two, and "Add Outlaw"
-- adds the first one not on it yet
local OUTLAWS <const> = {
    "Arthur Morgan",
    "Hosea Matthews",
    "Micah Bell",
    "Bill Williamson",
    "Javier Escuella",
    "Joe",
    "Cleet",
    "Colm O'Driscoll",
}

-- How often the timed menu refreshes, in milliseconds
local REFRESH_MS <const> = 5000

-- The demo's data: every bound key below reads it, and the handlers only write to
-- it
local state = NativeShop.CreateStore({
    gold = 0,
    lantern = false,
    settings = { volume = 5 },
    speed = 0,
    wanted = { OUTLAWS[1], OUTLAWS[2] },
})

--- Gets where an outlaw is on the wanted list.
---@param name string The outlaw's name.
---@return integer? index Nil when the outlaw is not on it.
local function getWantedIndex(name)
    for index, wanted in ipairs(state.wanted) do
        if wanted == name then return index end
    end

    return nil
end

--- Gets the first outlaw not yet on the wanted list.
---@return string? name Nil when everyone is on it.
local function getNextOutlaw()
    for _, name in ipairs(OUTLAWS) do
        if not getWantedIndex(name) then return name end
    end

    return nil
end

-- How many times the event menu has rung, and been built
local rings = 0
local eventBuilds = 0

-- Keep the player's speed in the store, but only while a menu that shows it is on
-- screen
state:Poll("speed", function()
    return GetEntitySpeed(PlayerPedId())
end, 250)

NativeShop.CreateMenu({
    id = "bound",
    title = "LIVE & BOUND",
    subtitle = function()
        return NativeShop.GetText("lists.gold", { count = state.gold })
    end,
    scene = "description_no_price",
    parent = "lists",
    store = state,
    items = {
        {
            id = "earn",
            label = "Earn Gold",
            rightText = function()
                return NativeShop.FormatNumber(state.gold)
            end,
            prompts = { select = "Earn" },
            description = "Select only adds 5 to the store; this row's right text and the subtitle follow by themselves.",
            tooltip = "No Update call",
            onSelect = function()
                state.gold = state.gold + 5
            end,
        },
        {
            id = "spend",
            label = "Spend Gold",
            enabled = function()
                return state.gold >= 10
            end,
            reason = "Earn 10 gold first",
            prompts = { select = "Spend" },
            description = "Its enabled key reads the store, so it grays out below 10 gold and comes back by itself.",
            tooltip = "Costs 10 gold",
            onSelect = function()
                state.gold = state.gold - 10
            end,
        },
        {
            id = "lantern",
            label = "Lantern",
            toggle = true,
            bind = "lantern",
            description = "A toggle bound to the store both ways: flipping it writes the store, and the row under it reads it.",
            tooltip = 'bind = "lantern"',
        },
        {
            id = "lantern_state",
            label = function()
                return state.lantern and "Lantern Lit" or "Lantern Out"
            end,
            description = function()
                return state.lantern and "The lantern is lit. Flip it off above." or "The lantern is out. Flip it on above."
            end,
            tooltip = "Reads the lantern",
        },
        {
            id = "volume",
            label = "Volume",
            range = { min = 0, max = 10 },
            bind = "settings.volume",
            description = "A range bound to a key in a table of the store, by its path.",
            tooltip = 'bind = "settings.volume"',
        },
        {
            id = "meter",
            label = "Meter",
            rightText = function()
                return ("%s%s"):format(("|"):rep(state.settings.volume), ("."):rep(10 - state.settings.volume))
            end,
            prompts = { select = "Reset" },
            description = "Draws the volume. Select sets the store back to 5, and the range above follows.",
            tooltip = "Reads the volume",
            onSelect = function()
                state.settings.volume = 5
            end,
        },
        {
            id = "speed",
            label = "Your Speed",
            rightText = function()
                return NativeShop.FormatSpeed(state.speed)
            end,
            description = "A poll reads your speed every 250 ms, but only while a menu that shows it is on screen. Walk around to see it change.",
            tooltip = "store:Poll",
        },
        {
            id = "wanted",
            label = "Wanted List",
            opens = "bound_wanted",
            sale = false,
            number = function()
                return #state.wanted
            end,
            description = "A menu built from a list in the store. Adding or removing an outlaw builds it again, while it is open too.",
            tooltip = "A builder that reads the store",
        },
        {
            id = "add",
            label = "Add Outlaw",
            enabled = function()
                return getNextOutlaw() ~= nil
            end,
            reason = "Everyone is on the list",
            prompts = { select = "Add" },
            description = "Adds the next outlaw who is not on the list to the list in the store.",
            tooltip = "table.insert on the store",
            onSelect = function()
                local name = getNextOutlaw()
                if name then
                    table.insert(state.wanted, name)
                end
            end,
        },
        {
            id = "triggers",
            label = "Refresh Triggers",
            opens = "bound_triggers",
            sale = false,
            description = "A menu without a store, built again on an event and on a timer while it shows.",
            tooltip = "refreshOn & refreshEvery",
        },
        {
            id = "by_hand",
            label = "By Hand",
            opens = "live",
            sale = false,
            description = "The same kind of changes without a store: a timer (onTick) that updates rows with Update calls, and rows added and removed while the menu shows.",
            tooltip = "onTick & Update",
        },
    },
})

NativeShop.CreateMenu({
    id = "bound_wanted",
    title = "WANTED LIST",
    subtitle = function()
        return NativeShop.GetText("lists.outlaws", { count = #state.wanted })
    end,
    scene = "description_no_price",
    parent = "bound",
    empty = { label = "Nobody", tooltip = "Add outlaws in the menu before" },
    items = function()
        local rows = {}
        for index, name in ipairs(state.wanted) do
            rows[#rows + 1] = {
                id = name,
                label = name,
                prompts = { select = "Remove" },
                description = "Select removes this outlaw from the store, and the list builds again.",
                tooltip = ("Number %d on the list"):format(index),
                onSelect = function()
                    local position = getWantedIndex(name)
                    if position then
                        table.remove(state.wanted, position)
                    end
                end,
            }
        end

        return rows
    end,
})

NativeShop.CreateMenu({
    id = "bound_triggers",
    title = "REFRESH TRIGGERS",
    subtitle = "Built Again by Itself",
    scene = "description_no_price",
    parent = "bound",
    refreshOn = { BaseDemos.NAME .. ":bound:ring" },
    refreshEvery = REFRESH_MS,
    items = function()
        eventBuilds = eventBuilds + 1
        return {
            {
                id = "ring",
                label = "Ring the Bell",
                rightText = NativeShop.FormatNumber(rings),
                prompts = { select = "Ring" },
                description = "Fires an event this menu refreshes on. The count to the right comes from the builder.",
                tooltip = "refreshOn",
                onSelect = function()
                    rings = rings + 1
                    TriggerEvent(BaseDemos.NAME .. ":bound:ring")
                end,
            },
            {
                id = "builds",
                label = "Times Built",
                rightText = NativeShop.FormatNumber(eventBuilds),
                description = NativeShop.GetText("lists.refresh", {
                    time = NativeShop.FormatDuration(REFRESH_MS / 1000),
                }),
                tooltip = "refreshEvery",
            },
        }
    end,
})
