-- Events, on two tabs. After: what the shop reports as you use it, with the last
-- event in the footer and the console. Before: handlers that run ahead of an open,
-- a press or a change and can cancel it, events from every resource's menus, and
-- a slow row that shows debug mode's warning about handlers that hold up the game

local Demo <const> = BaseDemos.Demo

-- The highest volume the before handler lets the player pick
local MAX_VOLUME <const> = 3

-- How long the block row keeps every shop from opening
local BLOCK_MS <const> = 10000

-- The last event reported, whether the door is locked, and the game time the block
-- ends
local state = NativeShop.CreateStore({
    last = "Move, select or change a row",
    locked = true,
    blockedUntil = 0,
})

-- Stops the handlers that report every resource's events; nil while they are off
local stopListening = nil

--- Reports a press or an open from any resource's menu in the console.
---@param event table The event.
local function reportAnyMenu(event)
    Demo.Say("A menu of any resource reported:", {
        { "Menu", event.menu and event.menu.key },
        { "Prompt", event.prompt or "(open)" },
    })
end

NativeShop.CreateMenu({
    id = "events",
    title = "EVENTS",
    scene = "description",
    parent = "menus",
    store = state,
    tabs = {
        { id = "after", label = "After" },
        { id = "before", label = "Before" },
    },
    details = function()
        return { tooltip = state.last }
    end,
    items = {
        {
            id = "a",
            tabs = { "after" },
            label = "A Row",
            description = "Focus and Select report here.",
            -- A row shows Select only with a handler; this one does nothing more
            onSelect = function() end,
        },
        {
            id = "b",
            tabs = { "after" },
            label = "A Row with Options",
            options = { "X", "Y", "Z" },
            description = "Left and right report a change.",
        },
        {
            id = "c",
            tabs = { "after" },
            label = "A Row That Opens a Menu",
            opens = "nav_other",
            sale = false,
            description = "Leave and Enter report here.",
        },
        {
            id = "door",
            tabs = { "before" },
            label = "Locked Door",
            opens = "events_room",
            sale = false,
            description = 'A "before" handler cancels Select while the door is locked, so the menu does not open. Option locks and unlocks it.',
            prompts = function()
                return { option = state.locked and "Unlock" or "Lock" }
            end,
            tooltip = function()
                return state.locked and "~COLOR_RED~Locked" or "Unlocked"
            end,
            onOption = function()
                state.locked = not state.locked
            end,
        },
        {
            id = "volume",
            tabs = { "before" },
            label = "Volume",
            range = { min = 1, max = 5 },
            value = 1,
            description = ('A "before" handler cancels any change past %d, so the value stays.'):format(MAX_VOLUME),
            tooltip = ("Goes up to %d"):format(MAX_VOLUME),
        },
        {
            id = "listen",
            tabs = { "before" },
            label = "Listen to Every Resource",
            toggle = true,
            description = "Reports every open and press in any resource's menus in the F8 console, such as the examples' menus.",
            tooltip = "Watch the F8 console",
            onChange = function(event)
                if stopListening then
                    stopListening()
                    stopListening = nil
                end

                if event.value then
                    local stopOpen = NativeShop.AddEventHandler("open", reportAnyMenu, {
                        allResources = true,
                    })
                    local stopPrompt = NativeShop.AddEventHandler("prompt", reportAnyMenu, {
                        allResources = true,
                    })
                    stopListening = function()
                        stopOpen()
                        stopPrompt()
                    end
                end
            end,
        },
        {
            id = "block",
            tabs = { "before" },
            label = "Block Shops for a While",
            description = "Closes the shop, then cancels every shop that tries to open in the next 10 seconds, from any resource.",
            prompts = { select = "Block" },
            tooltip = "Then try to open one",
            onSelect = function()
                state.blockedUntil = GetGameTimer() + BLOCK_MS
                Demo.CloseShop()
            end,
        },
        {
            id = "slow",
            tabs = { "before" },
            label = "Slow Handler",
            description = "Its handler keeps the game busy for 20 ms. With debug mode on (Settings), the F8 console warns about it.",
            prompts = { select = "Run" },
            tooltip = "Turn on debug mode first",
            onSelect = function()
                -- The accurate network time, as GetSystemTime stands still within a frame
                local startedMs = GetNetworkTimeAccurate()
                local spins = 0
                while GetNetworkTimeAccurate() - startedMs < 20 and spins < 5000000 do
                    spins = spins + 1
                end

                return true, ("Busy for %d ms"):format(GetNetworkTimeAccurate() - startedMs)
            end,
        },
    },
})

NativeShop.CreateMenu({
    id = "events_room",
    title = "BEHIND THE DOOR",
    subtitle = "Unlocked",
    scene = "description_no_price",
    parent = "events",
    items = {
        {
            label = "Inside",
            description = "The door was unlocked, so Select opened this menu.",
            tooltip = "Back to the door",
        },
    },
})

--- Creates a listener that shows one kind of event in the Events menu's footer and
--- the console.
---@param name string The event name, such as "focus".
---@return fun(event: table) listener The handler for NativeShop.AddEventHandler.
local function createListener(name)
    return function(event)
        -- Skip other menus' events, but not open and close, which name any menu shown
        if name ~= "open" and name ~= "close" and event.menu ~= nil and event.menu.id ~= "events" then
            return
        end

        -- Collect what the event carries, for the footer and the console's detail lines
        local parts = { name }
        local details = {}
        if event.item then
            parts[#parts + 1] = "row " .. tostring(event.item.id)
            details[#details + 1] = { "Row", event.item.id }
        end

        if event.prompt then
            parts[#parts + 1] = "prompt " .. event.prompt
            details[#details + 1] = { "Prompt", event.prompt }
        end

        if event.value ~= nil then
            -- A prompt event carries the row's value but no previous one
            local value = tostring(event.value)
            if event.previous ~= nil then
                value = ("%s (was %s)"):format(value, tostring(event.previous))
            end

            parts[#parts + 1] = "value " .. value
            details[#details + 1] = { "Value", value }
        end

        if event.to then
            parts[#parts + 1] = "to " .. event.to.id
            details[#details + 1] = { "To", event.to.id }
        end

        if event.from then
            parts[#parts + 1] = "from " .. event.from.id
            details[#details + 1] = { "From", event.from.id }
        end

        if event.reason then
            parts[#parts + 1] = "reason " .. event.reason
            details[#details + 1] = { "Reason", event.reason }
        end

        if #details > 0 then
            Demo.Say(("The shop reported '%s':"):format(name), details)
        else
            Demo.Say(("The shop reported '%s'."):format(name))
        end

        state.last = table.concat(parts, ", ")
    end
end

for _, name in ipairs({
    "open",
    "close",
    "enter",
    "leave",
    "focus",
    "blur",
    "prompt",
    "change",
    "tab",
}) do
    NativeShop.AddEventHandler(name, createListener(name))
end

-- Cancel Select on the locked door, and changes past the highest volume
NativeShop.AddEventHandler("prompt", function(event)
    if event.prompt ~= "select" or not event.item or event.menu.id ~= "events" then return end
    if event.item.id == "door" and state.locked then
        Demo.Say('A "before" handler canceled Select on the locked door.')
        return false
    end
end, { phase = "before" })

NativeShop.AddEventHandler("change", function(event)
    if not event.item or event.menu.id ~= "events" or event.item.id ~= "volume" then return end
    if event.value > MAX_VOLUME then
        event.item:ShowResult(false, ("%d is the highest"):format(MAX_VOLUME))
        event:Cancel()
    end
end, { phase = "before" })

-- Cancel every resource's shop while the block row's time runs
NativeShop.AddEventHandler("open", function()
    local secondsLeft = math.ceil((state.blockedUntil - GetGameTimer()) / 1000)
    if secondsLeft <= 0 then return end

    NativeShop.Notify(NativeShop.GetText("events.blocked", { count = secondsLeft }))
    return false
end, { phase = "before", allResources = true })
