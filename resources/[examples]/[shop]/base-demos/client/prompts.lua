-- The seven prompts at the bottom, in every state. Each press shows which prompt
-- was used as the row's result, so you don't need the console

--- Creates a handler that says which prompt was used, and which way for Modify and
--- Adjust.
---@param name string The prompt's name, as shown in the result.
---@return fun(event: table): boolean, string handler The handler for a prompt.
local function createReporter(name)
    return function(event)
        local what = name
        if event.direction and event.direction > 0 then
            what = name .. " right"
        elseif event.direction then
            what = name .. " left"
        end

        return true, ("You used %s"):format(what)
    end
end

-- How many presses on the unlocked row are still waiting
local waiting = 0

-- How long the made-up server takes to answer
local SERVER_REPLY_MS <const> = 2000

-- A label for every prompt but Back
local ALL <const> = {
    select = "Buy",
    option = "Sell",
    toggle = "Equip",
    info = "Inspect",
    modify = "Rotate",
    adjust = "Color",
}

NativeShop.CreateMenu({
    id = "prompts",
    title = "PROMPTS",
    subtitle = "Seven Buttons",
    scene = "menu",
    parent = "rows",
    -- The menu's handlers run for every row that has none of its own
    onSelect = createReporter("Select"),
    onOption = createReporter("Option"),
    onToggle = createReporter("Toggle"),
    onInfo = createReporter("Info"),
    onModify = createReporter("Modify"),
    onAdjust = createReporter("Adjust"),
    items = {
        {
            id = "all",
            label = "All Seven",
            prompts = ALL,
            description = "Every prompt with its own label",
            tooltip = "Use any prompt",
        },
        {
            id = "back",
            label = "Own Back Label",
            prompts = { select = "Buy", back = "Leave" },
            description = "Back can have its own label too",
            tooltip = "Back reads Leave on this row",
        },
        {
            id = "held",
            label = "Held",
            description = "Select, Option and Toggle can ask to be held",
            prompts = {
                select = { label = "Buy", hold = true },
                option = { label = "Sell", hold = true },
                toggle = { label = "Equip", hold = true },
            },
            tooltip = "Hold a prompt until it fills",
        },
        {
            id = "extras",
            label = "Key Prompts",
            description = "Prompts on keys the seven leave free, next to them, as the game's shops add Offers & Rewards",
            prompts = {
                select = "Buy",
                stick = "Offers",
                secondaryLeft = "Zoom Out",
                secondaryRight = "Zoom In",
            },
            onPrompt = function(event)
                return true, ("You used %s"):format(event.prompt)
            end,
            tooltip = "Use Offers (standing still only), Z or X",
        },
        {
            id = "held_keys",
            label = "Held Key Prompts",
            description = "The key prompts as holds: each fills while held and works once full",
            prompts = {
                select = "Buy",
                stick = { label = "Offers", hold = true },
                secondaryLeft = { label = "Zoom Out", hold = true },
                secondaryRight = { label = "Zoom In", hold = true },
            },
            onPrompt = function(event)
                return true, ("You held %s"):format(event.prompt)
            end,
            tooltip = "Hold Offers (standing still only), Z or X until it fills",
        },
        {
            id = "keys",
            label = "Every Key",
            description = "A prompt on every key that may draw over the shop, each named for its control",
            opens = "prompt_keys",
            tooltip = "Which keys draw, standing still",
        },
        {
            id = "keys_walk",
            label = "Every Key, Walking",
            description = "The same keys while you can walk, which switches the game's controls",
            opens = "prompt_keys_walk",
            tooltip = "Which keys draw while walking",
        },
        {
            id = "grayed",
            label = "Grayed Out",
            description = "Shown but disabled: nothing happens",
            prompts = {
                select = { label = "Buy", enabled = false },
                option = { label = "Sell", enabled = false },
                toggle = { label = "Equip", enabled = false },
                info = { label = "Inspect", enabled = false },
                modify = { label = "Rotate", enabled = false },
                adjust = { label = "Color", enabled = false },
            },
            tooltip = "Every prompt grayed",
        },
        {
            id = "hidden",
            label = "Hidden",
            description = "Every prompt hidden but Back",
            prompts = {
                select = false,
                option = false,
                toggle = false,
                info = false,
                modify = false,
                adjust = false,
            },
            tooltip = "Only Back shows",
        },
        {
            id = "disabled",
            label = "Disabled Row",
            enabled = false,
            prompts = ALL,
            description = "On a disabled row, Select, Option and Toggle gray out; Info, Modify and Adjust still work",
            tooltip = "Try Info, Modify and Adjust",
        },
        {
            id = "own",
            label = "Own Handlers",
            description = "This row has a handler for each prompt, run in place of the menu's",
            prompts = { select = "Buy", option = "Sell", toggle = "Equip" },
            onSelect = function()
                return true, "Its own Select ran"
            end,
            onOption = function()
                return true, "Its own Option ran"
            end,
            onToggle = function()
                return true, "Its own Toggle ran"
            end,
            tooltip = "Its own handlers say so",
        },
        {
            id = "wait",
            label = "Takes a Moment",
            description = "The handler waits two seconds, as when asking a server. The menu is busy until it is done: the prompts hide, nothing takes input and the spinner shows Processing",
            prompts = { select = "Buy" },
            onSelect = function()
                -- Wait as long as a server's reply might take
                Wait(SERVER_REPLY_MS)
                return true, "Bought"
            end,
            tooltip = "The menu locks meanwhile",
        },
        {
            id = "unlocked",
            label = "Without the Lock",
            description = "A menu with busy = false takes input while its handlers run",
            tooltip = "Opens a menu that stays usable while it waits",
            menu = {
                title = "PROMPTS",
                subtitle = "Without the Lock",
                busy = false,
                items = {
                    {
                        id = "wait",
                        label = "Takes a Moment",
                        description = "Each Select waits two seconds, and the menu keeps taking input meanwhile",
                        prompts = { select = "Buy" },
                        onSelect = function(event)
                            waiting = waiting + 1
                            event.item:ShowResult(true, ("Waiting on %d"):format(waiting))
                            Wait(SERVER_REPLY_MS)
                            waiting = waiting - 1
                            event.item:ShowResult(true, waiting > 0 and ("Waiting on %d"):format(waiting) or "Done")
                        end,
                        tooltip = "Press Select a few times: each press counts",
                    },
                },
            },
        },
    },
})

--- Creates the rows of a key test menu: the key prompts, then extras on other
--- controls the shop's or the walking player's controls may reach, each labeled
--- with its control.
---@return table[] rows
local function createKeyRows()
    return {
        {
            id = "shop_keys",
            label = "Key Prompts",
            description = "The three key prompts: see which draw, then use each",
            prompts = {
                secondaryLeft = { label = "TAB_LEFT_SECONDARY", order = 1 },
                secondaryRight = { label = "TAB_RIGHT_SECONDARY", order = 2 },
                stick = { label = "GAME_MENU_LS", order = 3 },
            },
            tooltip = "Each use names its prompt here",
        },
        {
            id = "other_keys",
            label = "Other Keys",
            description = "Extras on other controls: the menu's scroll and keys of the player on foot",
            prompts = {
                scrollForward = {
                    label = "SCROLL_FORWARD",
                    control = "INPUT_GAME_MENU_SCROLL_FORWARD",
                    order = 1,
                },
                scrollBackward = {
                    label = "SCROLL_BACKWARD",
                    control = "INPUT_GAME_MENU_SCROLL_BACKWARD",
                    order = 2,
                },
                whistle = { label = "WHISTLE", control = "INPUT_WHISTLE", order = 3 },
                reload = { label = "RELOAD", control = "INPUT_RELOAD", order = 4 },
                interact = {
                    label = "INTERACT_OPTION1",
                    control = "INPUT_INTERACT_OPTION1",
                    order = 5,
                },
            },
            tooltip = "Each use names its prompt here",
        },
    }
end

--- Creates a key test menu, whose rows put a prompt on each key that may draw.
---@param id string The menu's id.
---@param subtitle string The menu's subtitle.
---@param walking boolean Whether the player can walk while it shows.
local function createKeyMenu(id, subtitle, walking)
    NativeShop.CreateMenu({
        id = id,
        title = "PROMPT KEYS",
        subtitle = subtitle,
        scene = "menu",
        parent = "prompts",
        allowWalking = walking,
        onPrompt = function(event)
            return true, ("You used %s"):format(event.prompt)
        end,
        items = createKeyRows(),
    })
end

createKeyMenu("prompt_keys", "Standing Still", false)
createKeyMenu("prompt_keys_walk", "Walking", true)
