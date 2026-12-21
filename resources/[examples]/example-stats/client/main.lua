-- The stats example: builders that add live values, example levels and a horse to
-- the stats screen, /stats_example to open it or one of its pages, and demos of
-- the pause menu's flags, the Total Completion page and the benchmark overlay.
-- Only the public API is used: NativeStats from @native-stats/client/api.lua and
-- the library's Util, Text and Format

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format

-- Below and above these temperatures the player is cold or hot, in degrees Celsius
local COLD_C <const> = 0
local HOT_C <const> = 30

-- The Total Completion page's picture: the game's player tile
local COMPLETION_IMAGE <const> = { "pm_player_mp", "MULTIPLAYER_PLAYER" }

-- The session goals of the Total Completion page
local HOUR_GOAL_S <const> = 3600
local DISTANCE_GOAL_M <const> = 100
local JUMPS_GOAL <const> = 10

-- How often the session's counts are updated
local COUNT_INTERVAL_MS <const> = 500

-- The level each core page shows while the character's own is lower: the game's
-- attribute, the level, its points toward the next and the level icons'
-- dictionary, and the session rows the page gets
local DEMO_CORES <const> = {
    health = {
        attribute = 0,
        level = 4,
        points = 35,
        pointsMax = 100,
        dict = "toast_rpg_level_health",
        rows = { "deaths", "time" },
    },
    stamina = {
        attribute = 1,
        level = 3,
        points = 60,
        pointsMax = 100,
        dict = "toast_rpg_level_stamina",
        rows = { "distance", "jumps" },
    },
    deadeye = {
        attribute = 2,
        level = 2,
        points = 15,
        pointsMax = 100,
        dict = "toast_rpg_level_deadeye",
        rows = { "time" },
    },
}
local DEMO_MAX_LEVEL <const> = 10

-- The lowest level with a level icon: below it the game's level shows as 0 or 1
-- with no icon
local LEVEL_ICON_MIN <const> = 2

-- The horse the horse page shows when the player has none: rings ({ value from
-- 0 to 1, core from 0 to 15 }), bars (out of 100) and levels
local DEMO_HORSE <const> = {
    health = { value = 0.6, core = 12 },
    stamina = { value = 0.5, core = 9 },
    speed = { value = 60, equipment = 70, capacity = 0.8 },
    acceleration = { value = 50, equipment = 50, capacity = 0.7 },
    bonding = 3,
    healthLevel = 6,
    staminaLevel = 5,
}

-- The session's counts, kept while the screen is closed too
local session = {
    startedAt = GetGameTimer(),
    distanceM = 0,
    jumps = 0,
    deaths = 0,
}

-- The builders this example added, so off can remove them
local builders = {}

--- Gets one of this resource's texts, read when it shows.
---@param key string
---@param values table?
---@return table text
local function text(key, values)
    return Text.GetText(key, values)
end

--- Gets a game text.
---@param key string
---@return table text
local function game(key)
    return NativeStats.GetGameText(key)
end

--- Gets the air temperature where the player stands and how it feels.
---@param ped integer
---@return number celsius
---@return string? condition "cold", "hot" or nil.
local function getTemperature(ped)
    local coords = GetEntityCoords(ped)
    local celsius = GetTemperatureAtCoords(coords.x, coords.y, coords.z)
    if celsius < COLD_C then return celsius, "cold" end
    if celsius > HOT_C then return celsius, "hot" end
    return celsius, nil
end

--- Adds the session time and the temperature to the General card, lights its
--- temperature icon when it is cold or hot, and adds a Conditions group with a
--- Temperature row to the page.
---@param page table
---@param context table
---@return table page
local function buildGeneral(page, context)
    local celsius, condition = getTemperature(context.ped)
    local feels = text("temperature." .. (condition or "fair"))
    local seconds = (GetGameTimer() - session.startedAt) // 1000

    page.card.lines[#page.card.lines + 1] = {
        label = text("session.time"),
        value = Format.Duration(seconds),
    }
    page.card.lines[#page.card.lines + 1] = {
        label = text("temperature.label"),
        value = feels,
        accent = condition ~= nil,
    }
    page.card.conditions = {
        temperature = condition and "active" or nil,
        temperatureImage = condition and ("rpg_" .. condition) or nil,
    }

    page.rows[#page.rows + 1] = { group = game("PMPLAYER_CONDITIONS") }
    page.rows[#page.rows + 1] = {
        label = text("temperature.label"),
        value = feels,
        accent = condition ~= nil,
        image = condition and { "pausemenu_player", "rpg_" .. condition } or nil,
        info = {
            description = text("temperature.description"),
            tooltip = text("temperature.tooltip"),
            attributes = {
                {
                    label = text("temperature.exact"),
                    value = Format.Temperature(celsius),
                    accent = condition ~= nil,
                },
            },
        },
    }

    return page
end

--- Fills General Stats with the session's counts.
---@param page table
---@return table page
local function buildStats(page)
    local seconds = (GetGameTimer() - session.startedAt) // 1000
    local info = { description = text("session.description") }
    page.rows = {
        { group = game("PMPLAYER_LIFE_STATS") },
        { label = text("session.time"), value = Format.Duration(seconds), info = info },
        {
            label = text("session.distance"),
            value = Format.Distance(session.distanceM),
            info = info,
        },
        { label = text("session.jumps"), value = tostring(session.jumps), info = info },
        { label = text("session.deaths"), value = tostring(session.deaths), info = info },
    }

    return page
end

--- Fills a game text's ~1~ placeholders with values.
---@param key string
---@param ... any
---@return string
local function fill(key, ...)
    return Text.FillNumbered(Text.GetGameString(key, ""), ...)
end

--- Finds a page's row by the game text key of its label.
---@param page table
---@param key string
---@return table? row
local function findRow(page, key)
    for _, row in ipairs(page.rows or {}) do
        if Text.GetGameTextKey(row.label) == key then return row end
    end

    return nil
end

--- Shows a core's level from DEMO_CORES on its Progression row while the
--- character's own level has no level icon, and adds a level card line and session
--- rows.
---@param page table
---@param context table
---@return table page
local function buildCore(page, context)
    local demo = DEMO_CORES[context.page]
    local progression = findRow(page, "PMPLAYER_PROGRESSION")
    local rank = GetAttributeRank(context.ped, demo.attribute) or 0
    if progression and rank < LEVEL_ICON_MIN then
        local attributes = progression.info.attributes or {}
        local max = attributes[#attributes] or {}
        progression.value = fill("PMPLAYER_VALUE_LEVEL", demo.level)
        progression.info.progression = { demo.dict, ("TOAST_RPG_LEVEL_%d_0"):format(demo.level) }
        progression.info.attributes = {
            {
                label = fill("PMPLAYER_PROGRESSION_STAT_NEXT"),
                value = fill("PMPLAYER_VALUE_X_OF_Y", demo.points, demo.pointsMax),
            },
            {
                label = max.label,
                value = fill("PMPLAYER_VALUE_X_OF_Y", demo.level, DEMO_MAX_LEVEL),
            },
        }
    end

    page.card.lines[#page.card.lines + 1] = {
        label = game("PMPLAYER_PROGRESSION"),
        value = fill("PMPLAYER_VALUE_LEVEL", rank < LEVEL_ICON_MIN and demo.level or rank),
    }

    local seconds = (GetGameTimer() - session.startedAt) // 1000
    local info = { description = text("session.description") }
    page.rows[#page.rows + 1] = { group = text("session.group") }
    for _, name in ipairs(demo.rows) do
        local value = ({
            time = Format.Duration(seconds),
            distance = Format.Distance(session.distanceM),
            jumps = tostring(session.jumps),
            deaths = tostring(session.deaths),
        })[name]
        page.rows[#page.rows + 1] = {
            label = text("session." .. name),
            value = value,
            accent = name == "deaths" and session.deaths > 0,
            info = info,
        }
    end

    return page
end

--- Fills the horse page with DEMO_HORSE when the player has no horse, so the
--- page shows its rings, bars and levels.
---@param page table
---@param context table
---@return table page
local function buildHorse(page, context)
    if context.horse then return page end

    local overview = {
        label = game("PMPLAYER_OVERVIEW"),
        info = {
            label = game("PMPLAYER_OVERVIEW"),
            description = text("horse.description"),
            horse = {
                health = DEMO_HORSE.health,
                stamina = DEMO_HORSE.stamina,
                bonding = true,
            },
            attributes = {
                { label = fill("PMPLAYER_HORSE_PHYSIQUE_STAT_SPEED"), bar = DEMO_HORSE.speed },
                {
                    label = fill("PMPLAYER_HORSE_PHYSIQUE_STAT_ACCELERATION"),
                    bar = DEMO_HORSE.acceleration,
                },
            },
        },
    }

    page.title = text("horse.name")
    page.rows = {
        { group = game("PMPLAYER_STATS") },
        overview,
        {
            label = game("PMPLAYER_HORSE_BONDING_TITLE"),
            value = fill("HORSE_BONDING_LEVEL", DEMO_HORSE.bonding),
            info = { description = text("horse.bonding") },
        },
        {
            label = game("PMPLAYER_HORSE_HEALTH_TITLE"),
            value = fill("PMPLAYER_VALUE_LEVEL", DEMO_HORSE.healthLevel),
        },
        {
            label = game("PMPLAYER_HORSE_STAMINA_TITLE"),
            value = fill("PMPLAYER_VALUE_LEVEL", DEMO_HORSE.staminaLevel),
        },
    }

    return page
end

--- Names the horse's tile after DEMO_HORSE when the player has no horse.
---@param index table
---@param context table
---@return table index
local function buildIndex(index, context)
    if not context.horse then
        index.horseName = text("horse.name")
    end

    return index
end

--- Adds the example's builders.
local function addBuilders()
    if #builders > 0 then return end

    builders[#builders + 1] = NativeStats.AddBuilder("general", buildGeneral)
    builders[#builders + 1] = NativeStats.AddBuilder("stats", buildStats)
    for id in pairs(DEMO_CORES) do
        builders[#builders + 1] = NativeStats.AddBuilder(id, buildCore)
    end
    builders[#builders + 1] = NativeStats.AddBuilder("horse", buildHorse)
    builders[#builders + 1] = NativeStats.AddBuilder("index", buildIndex)
end

--- Removes the example's builders.
local function removeBuilders()
    for _, builder in ipairs(builders) do
        NativeStats.RemoveBuilder(builder)
    end

    builders = {}
end

-- Count the session's distance, jumps and deaths
CreateThread(function()
    local last = nil
    local jumping = false
    local dead = false
    while true do
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        if last then
            session.distanceM = session.distanceM + #(coords - last)
        end

        last = coords

        local nowJumping = Util.IsTrue(IsPedJumping(ped))
        if nowJumping and not jumping then
            session.jumps = session.jumps + 1
        end

        jumping = nowJumping

        local nowDead = Util.IsTrue(IsEntityDead(ped))
        if nowDead and not dead then
            session.deaths = session.deaths + 1
            last = nil
        end

        dead = nowDead
        Wait(COUNT_INTERVAL_MS)
    end
end)

--- Opens the stats screen, or one of its pages alone.
---@param page string?
local function open(page)
    CreateThread(function()
        local ok, reason = NativeStats.Open({ page = page })
        if not ok then
            print("[ExampleStats] " .. Text.Translate("demos.opened", {
                reason = tostring(reason),
            }))
        end
    end)
end

--- Turns the pause menu's photo mode item on or off.
local function togglePhotoMode()
    local on = NativeStats.GetPauseFlags().photoMode ~= true
    NativeStats.SetPauseFlags({
        photoMode = on and true or NativeStats.unset,
        photoModeVisible = on and true or NativeStats.unset,
    })
    print("[ExampleStats] " .. Text.Translate(on and "demos.photoOn" or "demos.photoOff"))
end

--- Turns the pause menu's new-content stars next to Benefits and Progress on or
--- off.
local function toggleStars()
    local on = NativeStats.GetPauseFlags().hubStar ~= true
    NativeStats.SetPauseFlags({
        hubStar = on and true or NativeStats.unset,
        progressStar = on and true or NativeStats.unset,
    })
    print("[ExampleStats] " .. Text.Translate(on and "demos.starsOn" or "demos.starsOff"))
end

--- Sets the Total Completion page from the session's goals and opens the story
--- progress pages, whose Total Completion tile shows it. Opening it ticks the first
--- goal, so the page always shows some progress.
local function openCompletion()
    local seconds = (GetGameTimer() - session.startedAt) // 1000
    local hourDone = seconds >= HOUR_GOAL_S
    local distanceDone = session.distanceM >= DISTANCE_GOAL_M
    local jumpsDone = session.jumps >= JUMPS_GOAL
    local goals = {
        { key = "opened", done = true },
        { key = "distance", done = distanceDone },
        { key = "jumps", done = jumpsDone },
        { key = "hour", done = hourDone },
    }

    local checklist = {}
    local done = 0
    for _, goal in ipairs(goals) do
        checklist[#checklist + 1] = { label = text("completion." .. goal.key), done = goal.done }
        done = done + (goal.done and 1 or 0)
    end

    NativeStats.SetCompletion({
        percent = done * 100 // #goals,
        title = text("completion.title"),
        tooltip = text("completion.tooltip"),
        image = COMPLETION_IMAGE,
        checklist = checklist,
        rows = {
            { group = text("completion.title") },
            { label = text("session.time"), value = Format.Duration(seconds), accent = hourDone },
            {
                label = text("session.distance"),
                value = Format.Distance(session.distanceM),
                accent = distanceDone,
            },
            {
                label = text("session.jumps"),
                value = tostring(session.jumps),
                accent = jumpsDone,
                info = { description = text("completion.jumpsDescription") },
            },
        },
    })

    CreateThread(function()
        local ok, reason = NativeStats.OpenCompletion()
        if not ok then
            print("[ExampleStats] " .. Text.Translate("demos.opened", {
                reason = tostring(reason),
            }))
        end
    end)
end

--- Shows or hides the benchmark overlay; with endScreen, shows its end screen.
---@param endScreen boolean
local function toggleBenchmark(endScreen)
    if NativeStats.IsBenchmarkShown() and not endScreen then
        NativeStats.HideBenchmark()
        return
    end

    NativeStats.ShowBenchmark({ endScreen = endScreen })
end

--- Prints the commands.
local function printUsage()
    print(table.concat({
        "[ExampleStats] /stats_example <demo>:",
        "  open       the stats screen: the player's and the horse's tiles",
        "  general    the General page alone, as the game's hostility toast opens it",
        "  health     the Health page alone (stamina, deadeye and horse open theirs)",
        "  off        removes the example's builders",
        "  on         adds them again",
        "  photo      turns the pause menu's photo mode item on or off",
        "  stars      turns the pause menu's new-content stars on or off",
        "  completion the story progress pages, with a Total Completion page",
        "  benchmark  shows or hides the benchmark overlay's frame rate",
        "  endscreen  shows the benchmark overlay's end screen",
    }, "\n"))
end

-- The pages a demo opens alone
local PAGES <const> = {
    general = true,
    health = true,
    stamina = true,
    deadeye = true,
    horse = true,
}

RegisterCommand("stats_example", function(_, arguments)
    local name = arguments[1]
    if name == "open" then
        open(nil)
    elseif PAGES[name] then
        open(name)
    elseif name == "off" then
        removeBuilders()
    elseif name == "on" then
        addBuilders()
    elseif name == "photo" then
        togglePhotoMode()
    elseif name == "stars" then
        toggleStars()
    elseif name == "completion" then
        openCompletion()
    elseif name == "benchmark" or name == "endscreen" then
        toggleBenchmark(name == "endscreen")
    else
        printUsage()
    end
end, false)

addBuilders()
