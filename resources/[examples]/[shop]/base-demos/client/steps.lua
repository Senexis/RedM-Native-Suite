-- Steps & dialogs, on four tabs. Steps: where Back goes, with steps Back skips
-- (history = false), a menu's back target and focus remembered per context.
-- Closing: the idle interrupt and a close condition of your own (closeWhen).
-- Dialogs: a menu shown as a picker hands the row the player picks back to the
-- handler that asked (menu:Pick()), and NativeShop.Confirm and NativeShop.Ask are
-- short dialogs built on it. Guards: a menu's canEnter and canLeave decide whether
-- the player may go in or out. /demos pick picks a horse from gameplay

local Demo <const> = BaseDemos.Demo

-- How far the player may walk from where Walk Away opened, in meters
local WALK_AWAY_M <const> = 4.0

-- The saddle order, with each step's choices
local SADDLES <const> = { "Hunter", "Ranch", "Mexican" }
local COLORS <const> = { "Black", "Tan", "Oxblood" }

-- The horses in the stable, each opening the same menu with its name as the
-- context
local HORSES <const> = { "Buell", "Kentucky", "Arabian" }

-- The papers a gift can be wrapped in
local PAPERS <const> = { "Brown Paper", "Red Ribbon", "Newsprint" }

-- The last saddle, color and paper picked, for the last steps
local order = {}

--- Creates the rows of one order step, each picking a choice and going on.
---@param choices string[] The choices.
---@param field string The order field a choice sets.
---@param nextMenu string The menu to go on to.
---@param tooltip string Each row's tooltip.
---@return table[] rows The rows.
local function createChoiceRows(choices, field, nextMenu, tooltip)
    local rows = {}
    for _, choice in ipairs(choices) do
        rows[#rows + 1] = {
            label = choice,
            tooltip = tooltip,
            onSelect = function()
                order[field] = choice
                NativeShop.GoTo(nextMenu)
            end,
        }
    end

    return rows
end

NativeShop.CreateMenu({
    id = "flow_saddle",
    title = "SADDLE ORDER",
    subtitle = "Step 1: Saddle",
    parent = "steps",
    items = createChoiceRows(SADDLES, "saddle", "flow_color", "Goes on to the color"),
})

NativeShop.CreateMenu({
    id = "flow_color",
    title = "SADDLE ORDER",
    subtitle = "Step 2: Color",
    parent = "flow_saddle",
    items = createChoiceRows(COLORS, "color", "flow_ordered", "Finishes the order"),
})

-- Back goes to the demo's menu, past both steps
NativeShop.CreateMenu({
    id = "flow_ordered",
    title = "SADDLE ORDER",
    subtitle = "Ordered",
    back = "steps",
    items = function()
        return {
            {
                label = ("%s Saddle"):format(order.saddle or SADDLES[1]),
                rightText = order.color or COLORS[1],
                tooltip = "Back skips both steps",
            },
        }
    end,
})

-- The gift wrap step, gone to with history = false: Back on the receipt skips it
NativeShop.CreateMenu({
    id = "flow_wrap",
    title = "GIFT WRAP",
    subtitle = "Pick a Paper",
    parent = "steps",
    items = function()
        local rows = {}
        for _, paper in ipairs(PAPERS) do
            rows[#rows + 1] = {
                label = paper,
                tooltip = "Goes on to the receipt",
                onSelect = function()
                    order.paper = paper
                    NativeShop.GoTo("flow_receipt")
                end,
            }
        end

        return rows
    end,
})

NativeShop.CreateMenu({
    id = "flow_receipt",
    title = "RECEIPT",
    subtitle = "Gift",
    items = function()
        return {
            {
                label = "Pocket Watch",
                rightText = order.paper or PAPERS[1],
                tooltip = "Back skips the wrap step",
            },
        }
    end,
})

NativeShop.CreateMenu({
    id = "flow_stable",
    title = "STABLE",
    subtitle = "Horses",
    parent = "steps",
    items = function()
        local rows = {}
        for _, name in ipairs(HORSES) do
            rows[#rows + 1] = {
                label = name,
                tooltip = "Remembers your row for this horse",
                onSelect = function()
                    NativeShop.GoTo("flow_horse", { context = name })
                end,
            }
        end

        return rows
    end,
})

-- One menu for every horse: the context names the horse
NativeShop.CreateMenu({
    id = "flow_horse",
    title = "STABLE",
    subtitle = "Horse",
    parent = "flow_stable",
    onEnter = function(event)
        event.menu:SetSubtitle(event.context or "Horse")
    end,
    items = function()
        local rows = {}
        for _, action in ipairs({ "Feed", "Brush", "Clean Hooves", "Rename", "Release" }) do
            rows[#rows + 1] = {
                label = action,
                tooltip = "Move here, go back, then pick another horse",
            }
        end

        return rows
    end,
})

NativeShop.CreateMenu({
    id = "flow_idle",
    title = "IDLE",
    subtitle = "Ten Seconds",
    interrupts = { idle = 10000 },
    items = {
        { label = "Wait Here", tooltip = "Closes after 10 seconds without input" },
        { label = "Or Move Around", tooltip = "Every move starts the 10 seconds over" },
    },
})

-- The player can walk while it shows, and it closes once they are more than
-- WALK_AWAY_M from where it opened (the context)
NativeShop.CreateMenu({
    id = "flow_walk",
    title = "WALK AWAY",
    subtitle = "Close Condition",
    allowWalking = true,
    closeWhen = function(event)
        local start = event.context
        if type(start) ~= "table" then return nil end

        local position = GetEntityCoords(PlayerPedId())
        if #(position - vector3(start.x, start.y, start.z)) > WALK_AWAY_M then
            return "walkedAway", "You walked away from the shop."
        end

        return nil
    end,
    items = {
        { label = "Walk Away", tooltip = "Closes four meters from here" },
        {
            label = "Go Deeper",
            opens = "flow_walk_deep",
            sale = false,
            tooltip = "Still closes from a deeper menu",
        },
    },
})

NativeShop.CreateMenu({
    id = "flow_walk_deep",
    title = "WALK AWAY",
    subtitle = "Deeper",
    parent = "flow_walk",
    orbitCamera = true,
    items = {
        { label = "Keep Walking", tooltip = "The condition of the menu behind still counts" },
        { label = "Orbit Camera", tooltip = "This menu turns the orbit camera on" },
    },
})

-- The horses the picker lists, and the breeds of its sub-menu
local PICKER_HORSES <const> = { "Buell", "Kentucky", "Arabian" }
local BREEDS <const> = { "Morgan", "Tennessee Walker", "Nokota" }

-- The saddles to choose from: Mexican shows grayed with its reason
local SADDLE_CHOICES <const> = {
    "Hunter",
    { label = "Ranch", tooltip = "Sturdy and plain" },
    { label = "Mexican", enabled = false, reason = "Sold out" },
}

-- The colors the ledger's row steps through
local LEDGER_COLORS <const> = { "Black", "Tan", "Oxblood" }

-- Whether the player took the key the back room needs
local state = NativeShop.CreateStore({ hasKey = false })

-- Whether the ledger has changes it has not saved
local unsaved = false

--- Creates the rows of a list of names, each with the same tooltip.
---@param names string[] The names.
---@param tooltip string Each row's tooltip.
---@return table[] rows The rows.
local function createNameRows(names, tooltip)
    local rows = {}
    for _, name in ipairs(names) do
        rows[#rows + 1] = { id = name, label = name, tooltip = tooltip }
    end

    return rows
end

-- The picker: Select on a row picks it, and More Breeds is a sub-menu whose rows
-- are picked too
local horseRows = createNameRows(PICKER_HORSES, "Select picks this horse")
horseRows[#horseRows + 1] = {
    id = "breeds",
    label = "More Breeds",
    opens = "dialogs_breeds",
    sale = false,
    tooltip = "A sub-menu of the picker",
}

local horses = NativeShop.CreateMenu({
    id = "dialogs_horses",
    title = "STABLE",
    subtitle = "Pick a Horse",
    items = horseRows,
})

NativeShop.CreateMenu({
    id = "dialogs_breeds",
    title = "STABLE",
    subtitle = "More Breeds",
    parent = "dialogs_horses",
    items = createNameRows(BREEDS, "Picked from the sub-menu"),
})

-- canEnter: the back room lets the player in only with the key
NativeShop.CreateMenu({
    id = "dialogs_back_room",
    title = "BACK ROOM",
    subtitle = "Behind the Counter",
    parent = "steps",
    canEnter = function()
        if not state.hasKey then return false, "The door is locked" end
    end,
    items = {
        { label = "Strongbox", tooltip = "You got in with the key" },
    },
})

-- canLeave: leaving with unsaved changes asks first, on Back and when closing
NativeShop.CreateMenu({
    id = "dialogs_ledger",
    title = "LEDGER",
    subtitle = "Unsaved Changes",
    parent = "steps",
    canLeave = function()
        if not unsaved then return true end

        local discard = NativeShop.Confirm("Discard Changes?", {
            description = "The ledger has changes you have not saved.",
            tooltip = "Discard or keep the changes",
            confirm = "Discard",
            cancel = "Keep Editing",
        })
        if discard then
            unsaved = false
        end

        return discard
    end,
    items = {
        {
            id = "color",
            label = "Cover Color",
            options = LEDGER_COLORS,
            description = "Changing the color leaves the ledger with unsaved changes.",
            tooltip = "Step to change it",
            onChange = function()
                unsaved = true
            end,
        },
        {
            id = "save",
            label = "Save",
            description = "Saves the changes, so leaving asks nothing.",
            tooltip = "Then leave freely",
            onSelect = function()
                unsaved = false
                return true, "Saved"
            end,
        },
    },
})

NativeShop.CreateMenu({
    id = "steps",
    title = "STEPS & DIALOGS",
    scene = "description",
    parent = "menus",
    store = state,
    tabs = {
        { id = "steps", label = "Steps" },
        { id = "closing", label = "Closing" },
        { id = "dialogs", label = "Dialogs" },
        { id = "guards", label = "Guards" },
    },
    items = {
        {
            id = "order",
            tabs = { "steps" },
            label = "Order a Saddle",
            opens = "flow_saddle",
            sale = false,
            description = "Two steps, then a last menu whose back key names this menu, so Back skips the steps.",
            tooltip = "A back target",
        },
        {
            id = "wrap",
            tabs = { "steps" },
            label = "Wrap a Gift",
            sale = false,
            description = "The wrap step opens with history = false, so Back on the receipt comes straight back here.",
            tooltip = "A step without history",
            onSelect = function()
                NativeShop.GoTo("flow_wrap", { history = false })
            end,
        },
        {
            id = "stable",
            tabs = { "steps" },
            label = "Stable",
            opens = "flow_stable",
            sale = false,
            description = "Every horse opens the same menu with its name as the context, and the menu remembers your row for each horse.",
            tooltip = "Focus per context",
        },
        {
            id = "idle",
            tabs = { "closing" },
            label = "Close When Idle",
            opens = "flow_idle",
            sale = false,
            description = "Goes to a menu with interrupts = { idle = 10000 }: the shop closes after ten seconds without input while it shows.",
            tooltip = "The idle interrupt",
        },
        {
            id = "walk",
            tabs = { "closing" },
            label = "Walk Away to Close",
            sale = false,
            description = "Goes to a menu with allowWalking = true, whose closeWhen closes the shop once you are four meters away, with a text of its own.",
            tooltip = "A close condition",
            onSelect = function()
                local position = GetEntityCoords(PlayerPedId())
                NativeShop.GoTo("flow_walk", {
                    context = { x = position.x, y = position.y, z = position.z },
                })
            end,
        },
        {
            id = "pick",
            tabs = { "dialogs" },
            label = "Pick a Horse",
            prompts = { select = "Pick" },
            description = "Shows the stable as a picker: Select on a horse comes back here with it, and Back picks nothing.",
            tooltip = "menu:Pick()",
            onSelect = function()
                local item = horses:Pick()
                if not item then return true, "Nothing picked" end

                return true, ("Picked %s"):format(item.id)
            end,
        },
        {
            id = "confirm",
            tabs = { "dialogs" },
            label = "Release a Horse",
            prompts = { select = "Release" },
            description = "Asks to confirm on a short menu of its own, then comes back here with the answer.",
            tooltip = "NativeShop.Confirm",
            onSelect = function()
                local released = NativeShop.Confirm("Release Buell?", {
                    description = "Buell is gone for good once released.",
                    tooltip = "Release or keep Buell",
                    confirm = "Release",
                    cancel = "Keep",
                })
                return true, released and "Released Buell" or "Kept Buell"
            end,
        },
        {
            id = "ask",
            tabs = { "dialogs" },
            label = "Choose a Saddle",
            prompts = { select = "Choose" },
            description = "Asks the player to choose one of a few saddles. A choice can be grayed with a reason.",
            tooltip = "NativeShop.Ask",
            onSelect = function()
                local index, choice = NativeShop.Ask("Which Saddle?", SADDLE_CHOICES, {
                    tooltip = "Fits any horse in the stable",
                })
                if not index then return true, "No saddle chosen" end

                return true, ("Chose %s"):format(type(choice) == "table" and choice.label or choice)
            end,
        },
        {
            id = "key",
            tabs = { "guards" },
            label = "Key",
            toggle = { on = "Taken", off = "On the Hook" },
            bind = "hasKey",
            description = "Takes the key the back room needs, or puts it back.",
            tooltip = "Then try the back room",
        },
        {
            id = "back_room",
            tabs = { "guards" },
            label = "Back Room",
            opens = "dialogs_back_room",
            sale = false,
            description = "Its canEnter keeps the player out without the key, and says why on this row.",
            tooltip = "canEnter",
        },
        {
            id = "ledger",
            tabs = { "guards" },
            label = "Ledger",
            opens = "dialogs_ledger",
            sale = false,
            description = "Change its color, then press Back or hold it: its canLeave asks before the changes are lost.",
            tooltip = "canLeave",
        },
    },
})

--- Picks a horse from gameplay, for /demos pick: the shop opens on the picker and
--- closes once one is picked.
function Demo.PickHorse()
    local item = horses:Pick(Demo.GetOpenOptions())
    NativeShop.Notify(item and ("You picked %s."):format(item.id) or "You picked no horse.")
end
