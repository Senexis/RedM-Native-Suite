-- By hand: text, values, states, prompts, panels and the list itself change while
-- the menu is on screen, from its timer (onTick) and from the player, with Update
-- calls instead of a store. Live & Bound does the same with bound keys

-- How many times Count Up was pressed
local count = 0

-- How many rows "Add a Row" has added, in order under it
local added = 0

-- How many seconds the menu has been on screen
local seconds = 0

-- How long the cooldown row stays grayed out after use
local COOLDOWN_MS <const> = 5000

-- The game time the cooldown row can be used again
local readyAt = 0

--- Grays out the cooldown row with a countdown while it is cooling down, and
--- enables it again once it is ready.
---@param menu table The live menu.
local function updateCooldown(menu)
    local row = menu:GetItem("cooldown")
    local secondsLeft = math.ceil((readyAt - GetGameTimer()) / 1000)
    if secondsLeft > 0 then
        row:Update({
            enabled = false,
            rightText = NativeShop.FormatDuration(secondsLeft),
            reason = NativeShop.GetText("lists.cooldown", {
                time = NativeShop.FormatDuration(secondsLeft),
            }),
        })
    elseif row:GetEnabled() == false then
        row:Update({
            enabled = true,
            rightText = NativeShop.unset,
        })
    end
end

--- Updates the menu's timer, option, toggle, title and cooldown each second.
---@param menu table The live menu.
local function updateMenu(menu)
    seconds = seconds + 1
    menu:GetItem("clock"):Update({
        rightText = NativeShop.FormatDuration(seconds),
        description = NativeShop.GetText("lists.onScreen", {
            time = NativeShop.FormatDuration(seconds),
        }),
        price = { cash = seconds / 10 },
    })

    -- Move the option and gray the toggle row in or out every 2 seconds
    if seconds % 2 == 0 then
        local optionRow = menu:GetItem("option")
        optionRow:SetValue((optionRow:GetValue() or 1) % 3 + 1)

        local toggleRow = menu:GetItem("toggle")
        toggleRow:SetEnabled(toggleRow:GetEnabled() == false)
    end

    -- Rename the menu every 5 seconds
    if seconds % 5 == 0 then
        menu:SetTitle(NativeShop.GetText("lists.title", {
            count = NativeShop.FormatNumber(seconds),
        }))
    end

    updateCooldown(menu)
end

NativeShop.CreateMenu({
    id = "live",
    title = "BY HAND",
    subtitle = "Changes While Open",
    scene = "description",
    parent = "bound",
    -- Run every second while the menu shows, and not at all while it is closed
    tickInterval = 1000,
    onTick = function(event)
        updateMenu(event.menu)
    end,
    onEnter = function(event)
        updateCooldown(event.menu)
    end,
    items = {
        {
            id = "clock",
            label = "Timer",
            description = "Counting the seconds",
            rightText = NativeShop.FormatDuration(0),
            price = { cash = 0 },
            tooltip = "Text, description & price count up",
        },
        {
            id = "counter",
            label = "Count Up",
            rightText = NativeShop.FormatNumber(0),
            description = "Select adds one; the price follows",
            prompts = { select = "Add" },
            price = { cash = 0 },
            tooltip = "Select to count",
            onSelect = function(event)
                count = count + 1
                event.item:Update({
                    rightText = NativeShop.FormatNumber(count),
                    price = { cash = count },
                })
            end,
        },
        {
            id = "cooldown",
            label = "Cooldown",
            description = "After use, the row is grayed out for 5 seconds with a countdown",
            prompts = { select = "Use" },
            tooltip = "Ready: use it to start a 5 second cooldown",
            onSelect = function(event)
                readyAt = GetGameTimer() + COOLDOWN_MS
                updateCooldown(event.menu)
            end,
        },
        {
            id = "option",
            label = "Moves by Itself",
            options = { "One", "Two", "Three" },
            description = "The option changes every 2 seconds",
            tooltip = "You can move it too",
        },
        {
            id = "toggle",
            label = "Grays Itself Out",
            description = "The row turns on and off every 2 seconds; so does Select",
            prompts = { select = "Select" },
            reason = "Disabled: Select does nothing",
            tooltip = "Enabled: Select works",
            onSelect = function()
                return true, "Selected while enabled"
            end,
        },
        {
            id = "rows",
            label = "Add a Row",
            description = "Adds a row under this one; Option removes the last one added",
            prompts = { select = "Add", option = "Remove" },
            tooltip = "The list grows and shrinks while open",
            onSelect = function(event)
                added = added + 1
                event.menu:AddItem({
                    id = "added_" .. added,
                    label = "Added Row " .. added,
                    tooltip = "Added while the menu was open",
                }, event.index + added)
            end,
            onOption = function(event)
                if added == 0 then return end

                event.menu:RemoveItem("added_" .. added)
                added = added - 1
            end,
        },
        {
            id = "text",
            label = "Rename a Game Text",
            toggle = true,
            description = "Changes the game's own 'Damage' label on the weapon stats, for every shop until changed back. See it in Layout > Scenes > Weapon Menu",
            tooltip = "While on, Damage reads Stopping Power",
            onChange = function(event)
                NativeShop.SetText("SHOP_WEAPON_STAT_DAMAGE", event.value and "Stopping Power" or nil)
            end,
        },
    },
})
