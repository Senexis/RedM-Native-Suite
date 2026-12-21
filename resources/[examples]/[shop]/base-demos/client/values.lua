-- Value rows: rows that hold one value the player changes. A toggle flips with
-- Select or left and right, a range steps a number, an input takes what the player
-- types and checks it, an option can explain itself, and debounce runs onChange
-- once the player stops. Type jumps straight to a number or an option. Keyboard
-- shows the game's keyboard from a handler of your own. Remember & Reset keeps
-- values after closing and puts them back on their defaults

-- The towns, a list long enough for the Type prompt
local TOWNS <const> = {
    "Annesburg",
    "Armadillo",
    "Blackwater",
    "Colter",
    "Emerald Ranch",
    "Lagras",
    "Manzanita Post",
    "Rhodes",
    "Saint Denis",
    "Strawberry",
    "Tumbleweed",
    "Valentine",
    "Van Horn",
    "Wapiti",
}

-- The weather options, each with its own description, tooltip or prompt
local WEATHER <const> = {
    { label = "Sunny", description = "Clear skies and a warm sun", tooltip = "Warm & dry" },
    {
        label = "Rain",
        description = "A steady rain that keeps people indoors",
        tooltip = "Wet roads",
    },
    {
        label = "Storm",
        description = "Thunder, wind and heavy rain",
        tooltip = "Stay inside",
        prompts = { select = "Summon" },
    },
    "Fog",
}

NativeShop.CreateMenu({
    id = "values",
    title = "VALUE ROWS",
    subtitle = "Toggles, Ranges & Inputs",
    scene = "description",
    parent = "rows",
    items = {
        {
            id = "lantern",
            label = "Lantern",
            toggle = true,
            value = true,
            description = "A toggle: Select, left or right flips it, and Select says what it does",
            tooltip = "On or Off",
            onChange = function(event)
                return true, event.value and "Lantern lit" or "Lantern out"
            end,
        },
        {
            id = "names",
            label = "Names",
            toggle = { on = "Shown", off = "Hidden" },
            description = "A toggle with its own texts for on and off",
            tooltip = "Shown or Hidden",
        },
        {
            id = "speed",
            label = "Speed",
            range = { min = 0.5, max = 3, step = 0.5, format = "{value}x" },
            value = 1,
            description = "A range: left and right step a number from 0.5 to 3, shown with a format",
            tooltip = "Stops at the ends",
        },
        {
            id = "radius",
            label = "Radius",
            range = { min = 10, max = 500, step = 10, format = "distance" },
            value = 50,
            debounce = 400,
            description = "A distance in the units the game is set to, with debounce: the change runs once you stop stepping",
            tooltip = "Step a few times, then stop",
            onChange = function(event)
                return true, ("Applied once: %s"):format(event.text)
            end,
        },
        {
            id = "hour",
            label = "Hour",
            range = { min = 0, max = 23, format = "{value}:00" },
            value = 12,
            wrap = true,
            description = "A range that wraps from 23:00 back to 0:00",
            tooltip = "Wraps past the ends",
        },
        {
            id = "volume",
            label = "Volume",
            range = { min = 0, max = 100, format = "{value}%" },
            value = 50,
            description = "A percentage from 0 to 100. Select types a number",
            tooltip = "Step or type",
        },
        {
            id = "reward",
            label = "Reward",
            range = { min = 0, max = 5000, step = 5, format = "money" },
            value = 100,
            description = "A long range in steps of $5. Select types an amount in dollars",
            tooltip = "Step or type",
        },
        {
            id = "town",
            label = "Town",
            options = TOWNS,
            description = "A long list of options: Select types a town's name, its start, any part of it or its number",
            tooltip = "Try saint or 12",
        },
        {
            id = "travel",
            label = "Travel",
            options = TOWNS,
            value = 12,
            description = "Select travels here, so Type moves to Option",
            tooltip = "Type on Option",
            onSelect = function(event)
                return true, ("Traveling to %s"):format(TOWNS[event.value])
            end,
        },
        {
            id = "horse_name",
            label = "Horse Name",
            input = {
                title = "Horse Name",
                description = "Letters only",
                maxLength = 20,
                required = true,
                placeholder = "None",
            },
            description = "An input: Select shows the keyboard, and a check of your own refuses names that are too short or have numbers",
            tooltip = "Try a name with a number",
            validate = function(event)
                if #event.value < 3 then return false, "Use 3 letters or more." end
                if event.value:find("[^%a ]") then return false, "Use letters only." end
            end,
            onChange = function(event)
                return true, ("Named %s"):format(event.value)
            end,
        },
        {
            id = "bounty",
            label = "Bounty",
            input = {
                title = "Bounty",
                description = "In dollars, from 1 to 1,000",
                min = 1,
                max = 1000,
                placeholder = "Not Set",
            },
            validate = "integer",
            description = "An input the core checks: a whole number from 1 to 1,000, refused in red otherwise",
            tooltip = "Try 2.5 or 5000",
        },
        {
            id = "spot",
            label = "Spot",
            input = { title = "Spot", description = "x, y, z", placeholder = "x, y, z" },
            validate = "coords",
            description = "An input for coordinates, handed to onChange as a vector3",
            tooltip = "Such as 1200, -1300, 75",
            onChange = function(event)
                local spot = event.value
                if not spot then return end

                return true, ("x %.1f, y %.1f, z %.1f"):format(spot.x, spot.y, spot.z)
            end,
        },
        {
            id = "weather",
            label = "Weather",
            options = WEATHER,
            description = "Options with their own details: each one's description and tooltip show while it is chosen",
            tooltip = "Fog has none of its own",
            onSelect = function(event)
                local option = WEATHER[event.value]
                return true, ("Weather set to %s"):format(type(option) == "table" and option.label or option)
            end,
        },
        {
            id = "locked",
            label = "Locked",
            toggle = true,
            enabled = false,
            reason = "Admins only",
            description = "A disabled toggle keeps its value: its arrows and prompts gray out",
            tooltip = "Can't be changed",
        },
        {
            id = "remember",
            label = "Remember & Reset",
            opens = "values_remember",
            sale = false,
            description = "Rows that keep their value after the shop closes, and rows with a default that Option puts back",
            tooltip = "remember and default",
        },
        {
            id = "keyboard",
            label = "Keyboard",
            opens = "keyboard",
            sale = false,
            description = "The game's onscreen keyboard from a handler of your own: from an open shop, in each of the game's text types and with a length limit",
            tooltip = "NativeShop.ShowKeyboard",
        },
    },
})

NativeShop.CreateMenu({
    id = "values_remember",
    title = "REMEMBER & RESET",
    subtitle = "Remembered Values & Defaults",
    scene = "description",
    parent = "values",
    items = {
        {
            id = "lantern",
            label = "Lantern",
            toggle = true,
            default = false,
            remember = true,
            description = "Remembered for the game session: close the shop and come back, it stays as you left it.",
            tooltip = "remember = true",
        },
        {
            id = "speed",
            label = "Speed",
            range = { min = 0.5, max = 3, step = 0.5, format = "{value}x" },
            default = 1,
            remember = "kvp",
            description = "Saved on your machine: it stays after a reconnect or a restart. Off its default, Option reads Restore Default.",
            tooltip = 'remember = "kvp"',
            onChange = function(event)
                if event.reset then return true, "Back to 1.0x" end
                return true, event.changed and "Changed from 1.0x" or "On the default"
            end,
        },
        {
            id = "weather",
            label = "Weather",
            options = { "Sunny", "Rain", "Storm", "Fog" },
            default = 1,
            description = "A default without remember: it starts on Sunny each time the menu is built, and Option puts it back.",
            tooltip = "default = 1",
        },
        {
            id = "horse_name",
            label = "Horse Name",
            input = { title = "Horse Name", maxLength = 20, placeholder = "None" },
            default = "Buttercup",
            remember = true,
            description = "An input with a default and remember: type a name, then Option puts Buttercup back.",
            tooltip = "Starts as Buttercup",
        },
        {
            id = "reset_all",
            label = "Reset All",
            description = "Puts every row of this menu back on its default with menu:ResetValues().",
            tooltip = "menu:ResetValues()",
            prompts = { select = "Reset" },
            onSelect = function(event)
                local count = event.menu:ResetValues()
                return true, count == 1 and "Reset 1 row" or ("Reset %d rows"):format(count)
            end,
        },
    },
})
