-- Server menus: the server side of the Server Menu demo, menus this server sends
-- with NativeShop.OpenFor. Their handlers run here and need no client code: a bell
-- every player rings, the players online built here each time the menu opens, a
-- lantern and a note kept per player, a reward picked with NativeShop.PickFor and
-- a row that closes the menu with NativeShop.CloseFor. Rows' data stays here, so a
-- client can't change it

-- How often the bell was rung since the resource started, by anyone
local rings = 0

-- What each player set, by server id
local lanterns = {}
local notes = {}
local rewards = {}

-- The rewards a player picks from, each with its label as its data, which PickFor
-- hands back
local REWARDS <const> = {
    {
        id = "hat",
        label = "Stetson",
        data = "Stetson",
        description = "Select takes it.",
        tooltip = "A wide brim",
    },
    {
        id = "watch",
        label = "Pocket Watch",
        data = "Pocket Watch",
        description = "Select takes it.",
        tooltip = "Keeps good time",
    },
    {
        id = "harmonica",
        label = "Harmonica",
        data = "Harmonica",
        description = "Select takes it.",
        tooltip = "Plays a tune",
    },
}

-- The open options the client may choose, from its demo settings
local OPEN_OPTIONS <const> = { "allowWalking", "orbitCamera", "holdToClose", "closeOnInterrupt" }

--- Creates the rows of the players online, each waving at that player.
---@return table[] rows
local function createPlayerRows()
    local rows = {}
    for _, id in ipairs(GetPlayers()) do
        local name = GetPlayerName(id) or id
        rows[#rows + 1] = {
            id = id,
            label = name,
            prompts = { select = "Wave" },
            description = "A row the server built; its data, the player's server ID, never leaves the server.",
            tooltip = ("Server ID %s"):format(id),
            data = { name = name },
            onSelect = function(_, event)
                return true, ("Waved at %s"):format(event.data.name)
            end,
        }
    end

    return rows
end

--- Creates the row every player rings, counted on the server.
---@return table row
local function createBellRow()
    return {
        id = "bell",
        label = "Ring the Bell",
        prompts = { select = "Ring" },
        description = "Its handler runs on the server, which counts the rings of every player.",
        tooltip = "Counted on the server",
        onSelect = function()
            rings = rings + 1
            if rings == 1 then return true, "Rung once" end

            return true, ("Rung %d times"):format(rings)
        end,
    }
end

--- Creates the lantern toggle, set to what the player chose before.
---@param player integer The player's server id.
---@return table row
local function createLanternRow(player)
    return {
        id = "lantern",
        label = "Lantern",
        toggle = true,
        value = lanterns[player] == true,
        description = "A toggle whose value the server keeps for you, so it is the same the next time the menu opens.",
        tooltip = "Kept on the server",
        onChange = function(changer, event)
            lanterns[changer] = event.value == true
            return true, event.value and "Lantern lit" or "Lantern out"
        end,
    }
end

--- Creates the note input, which the server refuses when it has numbers.
---@param player integer The player's server id.
---@return table row
local function createNoteRow(player)
    return {
        id = "note",
        label = "Note",
        input = {
            title = "Note",
            description = "Up to 30 letters, no numbers",
            maxLength = 30,
            placeholder = "None",
        },
        value = notes[player],
        description = "An input the server checks: it refuses a note with numbers, and keeps the rest.",
        tooltip = "Try a note with a number",
        validate = function(_, event)
            if tostring(event.value):find("%d") then return false, "Use no numbers." end
        end,
        onChange = function(changer, event)
            notes[changer] = tostring(event.value)
            return true, "Note kept"
        end,
    }
end

--- Creates the row that asks the player to pick a reward with PickFor.
---@param player integer The player's server id.
---@return table row
local function createRewardRow(player)
    return {
        id = "reward",
        label = "Reward",
        rightText = rewards[player],
        prompts = { select = "Choose" },
        description = "Its handler shows a picker with NativeShop.PickFor and waits for your pick, then answers with it. The pick shows on the right once the menu opens again.",
        tooltip = "Picked on the server",
        onSelect = function(picker)
            local _, label = NativeShop.PickFor(picker, {
                id = "rewards",
                title = "REWARDS",
                subtitle = "Pick One",
                scene = "description",
                items = REWARDS,
            })
            if not label then return false, "No reward picked" end

            rewards[picker] = label
            return true, ("Took the %s"):format(label)
        end,
    }
end

--- Creates the menus a player is sent, with what they set before.
---@param player integer The player's server id.
---@return table[] menus The Server Menu first.
local function createMenus(player)
    return {
        {
            id = "main",
            title = "SERVER MENU",
            subtitle = "Sent by the Server",
            scene = "description",
            items = {
                createBellRow(),
                {
                    id = "players",
                    label = "Players Online",
                    opens = "players",
                    description = "Opens a menu whose rows the server builds each time it opens, from the players it has.",
                    tooltip = "Built on the server",
                },
                createLanternRow(player),
                createNoteRow(player),
                createRewardRow(player),
                {
                    id = "close",
                    label = "Close",
                    prompts = { select = "Close" },
                    description = "The server closes its own menu with NativeShop.CloseFor.",
                    tooltip = "Closed by the server",
                    onSelect = function(closer)
                        NativeShop.CloseFor(closer)
                    end,
                },
            },
        },
        {
            id = "players",
            title = "PLAYERS ONLINE",
            subtitle = "Built on the Server",
            scene = "description",
            items = createPlayerRows,
        },
    }
end

--- Picks the open options a client may choose out of what it sent.
---@param clientOptions any What the client sent, which may not be a table.
---@return table<string, boolean> options Only the allowed keys with boolean
--- values.
local function pickOpenOptions(clientOptions)
    local options = {}
    if type(clientOptions) ~= "table" then return options end

    for _, key in ipairs(OPEN_OPTIONS) do
        if type(clientOptions[key]) == "boolean" then
            options[key] = clientOptions[key]
        end
    end

    return options
end

-- Opens the Server Menu for the player who asks, with their demo open options. In
-- the open demos it shows in that shop, so Back goes back there
NativeShop.RegisterCallback("openMenu", function(player, clientOptions)
    local ok = NativeShop.OpenFor(player, createMenus(player), pickOpenOptions(clientOptions))
    if not ok then return false, NativeShop.GetGameText("MPC_ACTION_NOT_AVAILABLE") end
end, { rateLimit = { count = 5, perMs = 10000 } })

-- Forget what a player who left set
AddEventHandler("playerDropped", function()
    lanterns[source] = nil
    notes[source] = nil
    rewards[source] = nil
end)
