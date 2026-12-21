-- The stats screen's pages, as tables: what the game shows on each, read from the
-- game's values the way the game's pause menu script reads them, then handed to
-- every builder resources added for that page, in the order they were added. A
-- page is plain data, so it crosses resources: a builder gets a copy and gives
-- back the page to show

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Consumers <const> = NativeLib.Consumers

---@class Pages
---@field builders table<string, table[]> The builders of each page, in order: {
--- id, resource }.
local Pages = {
    builders = {},
}
NativeStats.Pages = Pages

-- The pages, in the order of their cards: the four cards of the player's page and
-- General Stats, then the horse's tile. index is the first screen's tiles and
-- names, which builders can change as they change any page
Pages.IDS = { "general", "health", "stamina", "deadeye", "stats", "horse" }
Pages.CARDS = { "general", "health", "stamina", "deadeye", "stats" }

-- The game's attributes of the player's three cores, and of a horse
local CORE_ATTRIBUTES <const> = { health = 0, stamina = 1, deadeye = 2 }
local HORSE_SPEED <const> = 5
local HORSE_ACCELERATION <const> = 6
local HORSE_BONDING <const> = 7

-- The levels a progression icon has a texture for: 2 to 10. The icon shows the
-- rank itself and hides outside these
local LEVEL_ICON_MIN <const> = 2
local LEVEL_ICON_MAX <const> = 10

-- The pictures of the first screen's two tiles, as the game's: { dict, texture }.
-- A builder's playerImage or horseImage wins
local PLAYER_IMAGE <const> = { "pm_player_mp", "MULTIPLAYER_PLAYER" }
local HORSE_IMAGE <const> = { "pm_player_mp", "MULTIPLAYER_PLAYER_HORSES" }

-- The game's texts and pictures of each page, as the pause menu script names them
local GAME <const> = {
    general = {
        label = "PMPLAYER_GENERAL",
        description = "PMPLAYER_GENERAL_DESC_NET",
        image = "MP_PLAYER_PLAYER",
        tooltip = "PMPLAYER_OVERVIEW_TOOLTIP",
    },
    health = {
        label = "PMPLAYER_HEALTH",
        description = "PMPLAYER_HEALTH_DESC",
        image = "MP_PLAYER_HEALTH",
        icon = "ITEMTYPE_PLAYER_HEALTH",
        attributeIcon = "RPG_Health",
        tooltip = "PMPLAYER_HEALTH_OVERVIEW_TOOLTIP",
        progression = "PMPLAYER_HEALTH_PROGRESSION_DESC",
        max = "PMPLAYER_HEALTH_PROGRESSION_STAT_MAX",
        levelDict = "toast_rpg_level_health",
    },
    stamina = {
        label = "PMPLAYER_STAMINA",
        description = "PMPLAYER_STAMINA_DESC",
        image = "MP_PLAYER_STAMINA",
        icon = "ITEMTYPE_PLAYER_STAMINA",
        attributeIcon = "RPG_Stamina",
        tooltip = "PMPLAYER_STAMINA_OVERVIEW_TOOLTIP",
        progression = "PMPLAYER_STAMINA_PROGRESSION_DESC",
        max = "PMPLAYER_STAMINA_PROGRESSION_STAT_MAX",
        levelDict = "toast_rpg_level_stamina",
    },
    deadeye = {
        label = "PMPLAYER_DEADEYE",
        description = "PMPLAYER_DEADEYE_DESC",
        image = "MP_PLAYER_DEAD_EYE",
        icon = "ITEMTYPE_PLAYER_DEADEYE",
        attributeIcon = "RPG_Dead_Eye",
        tooltip = "PMPLAYER_DEADEYE_OVERVIEW_TOOLTIP",
        progression = "PMPLAYER_DEAD_EYE_PROGRESSION_DESC",
        max = "PMPLAYER_DEAD_EYE_PROGRESSION_STAT_MAX",
        levelDict = "toast_rpg_level_deadeye",
    },
    stats = {
        label = "PMPLAYER_GENERAL_STATS",
        description = "PMPLAYER_STATS_DESC",
        image = "MP_PLAYER_GENERAL_STATS",
        rowImage = "MP_PLAYER_GENERAL_LIFE_STATS",
        tooltip = "PMPLAYER_GENERAL_STATS_TOOLTIP",
    },
    horse = {
        label = "PMPLAYER_HORSE",
        description = "PMPLAYER_HORSE_DESC",
        image = "HORSE_GENERAL",
        dict = "pausemenu_player",
        tooltip = "PMPLAYER_HORSE_OVERVIEW_TIP",
    },
}

-- The dictionary of the page pictures, unless a page names its own
local PAGE_DICT <const> = "pm_player_mp"

--- Makes a game text.
---@param key string
---@return table text
local function game(key)
    return Text.GetGameText(key)
end

--- Fills a game text's ~1~ placeholders with values, as the game's scripts do with
--- VAR_STRING.
---@param key string The text's key.
---@param ... any The values.
---@return string text
local function fill(key, ...)
    return Text.FillNumbered(Text.GetGameString(key, ""), ...)
end

--- Checks whether an entity exists.
---@param entity integer?
---@return boolean
local function exists(entity)
    return entity ~= nil and entity ~= 0 and Util.IsTrue(DoesEntityExist(entity))
end

--- Gets the horse the horse page is about: the player's own horse, as the game's
--- script picks it, else the one they ride, else the last one they rode.
---@param ped integer The player's ped.
---@return integer? horse Nil when there is none.
function Pages.GetHorse(ped)
    for _, horse in ipairs({
        GetMountOwnedByPlayer(PlayerId()),
        GetMount(ped),
        GetLastMount(ped),
    }) do
        if exists(horse) then return horse end
    end

    return nil
end

--- Gets a core's value, from 0 to 100.
---@param entity integer
---@param attribute integer
---@return integer
local function getCore(entity, attribute)
    return math.floor(Util.Clamp(GetAttributeCoreValue(entity, attribute) or 0, 0, 100) + 0.5)
end

--- Makes the first screen's tiles and names.
---@return table index
local function buildIndex()
    local name = GetPlayerName(PlayerId())
    return {
        playerName = name,
        characterName = name,
        playerImage = PLAYER_IMAGE,
        horseName = game("AT_HORSE"),
        horseImage = HORSE_IMAGE,
        horseEnabled = true,
    }
end

--- Makes a page's card and info box defaults from the game's names.
---@param id string The page.
---@return table page
local function newPage(id)
    local names = GAME[id]
    local dict = names.dict or PAGE_DICT
    return {
        title = game(names.label),
        tooltip = game(names.tooltip),
        card = {
            label = game(names.label),
            image = { dict, names.image },
            icon = names.icon and { "itemtype_textures", names.icon } or nil,
            lines = {},
        },
        info = {
            description = game(names.description),
            image = { dict, names.rowImage or names.image },
        },
        rows = {},
    }
end

--- Makes a page's Overview row.
---@param info table The row's info box, without its label.
---@return table row
local function newOverviewRow(info)
    local label = game("PMPLAYER_OVERVIEW")
    info.label = label
    return { label = label, info = info }
end

--- Makes the general page: the Overview row with all three cores.
---@return table page
local function buildGeneral()
    local page = newPage("general")
    page.rows = {
        { group = game("PMPLAYER_STATISTICS") },
        newOverviewRow({ cores = { health = true, stamina = true, deadeye = true } }),
    }

    return page
end

--- Gets the lines of a core's Progression row: the points to the next level while
--- there is one, then the rank out of the highest.
---@param names table The page's game names.
---@param rank integer The core's rank.
---@param maxRank integer The highest rank.
---@param ped integer The player's ped.
---@param attribute integer The core's attribute.
---@return table[] lines
local function getProgressionLines(names, rank, maxRank, ped, attribute)
    local lines = {}
    if rank < maxRank then
        local points = GetAttributePoints(ped, attribute) or 0
        local maxPoints = GetMaxAttributePoints(ped, attribute) or 0
        lines[#lines + 1] = {
            label = fill("PMPLAYER_PROGRESSION_STAT_NEXT"),
            value = fill("PMPLAYER_VALUE_X_OF_Y", points, maxPoints),
        }
    end

    lines[#lines + 1] = {
        label = fill(names.max),
        value = fill("PMPLAYER_VALUE_X_OF_Y", rank, maxRank),
    }

    return lines
end

--- Makes a core's Progression row: the level and, from the level the game has an
--- icon for, the icon.
---@param names table The page's game names.
---@param ped integer The player's ped.
---@param attribute integer The core's attribute.
---@return table row
local function newProgressionRow(names, ped, attribute)
    local rank = GetAttributeRank(ped, attribute) or 0
    local maxRank = GetMaxAttributeRank(ped, attribute) or 0

    local level = math.floor(math.min(rank, LEVEL_ICON_MAX))
    local icon = nil
    if level >= LEVEL_ICON_MIN then
        icon = { names.levelDict, ("TOAST_RPG_LEVEL_%d_0"):format(level) }
    end

    return {
        label = game("PMPLAYER_PROGRESSION"),
        value = fill("PMPLAYER_VALUE_LEVEL", rank),
        info = {
            label = game("PMPLAYER_PROGRESSION"),
            description = game(names.progression),
            progression = icon,
            attributes = getProgressionLines(names, rank, maxRank, ped, attribute),
        },
    }
end

--- Makes a core's page: the card's core line, the Overview row with that core, and
--- the Progression row with the level, as the game reads them.
---@param id string "health", "stamina" or "deadeye".
---@param ped integer The player's ped.
---@return table page
local function buildCore(id, ped)
    local names = GAME[id]
    local attribute = CORE_ATTRIBUTES[id]
    local page = newPage(id)

    local corePercent = fill("PMPLAYER_CORE_PC_VALUE", getCore(ped, attribute))
    page.card.lines = {
        { label = fill("PMPLAYER_CORE_PC"), value = corePercent },
    }

    page.rows = {
        { group = game("PMPLAYER_STATISTICS") },
        newOverviewRow({
            cores = { [id] = true },
            attributes = {
                {
                    label = fill("PMPLAYER_CORE_PC"),
                    value = corePercent,
                    icon = names.attributeIcon,
                },
            },
        }),
        newProgressionRow(names, ped, attribute),
    }

    return page
end

--- Makes the General Stats page: no rows of its own, as the game's are Red Dead
--- Online's stats.
---@return table page
local function buildStats()
    return newPage("stats")
end

--- Gets a horse attribute's bar, as the game's script fills it: the base rank plus
--- one, then with the bonus rank, both out of 100, and the most it can reach.
---@param horse integer
---@param attribute integer
---@return table bar
local function getHorseBar(horse, attribute)
    local value = ((GetAttributeBaseRank(horse, attribute) or 0) + 1) * 10.0
    return {
        value = value,
        equipment = value + (GetAttributeBonusRank(horse, attribute) or 0) * 10.0,
        capacity = (value + 20.0) * 0.01,
    }
end

--- Gets a horse core ring: its level as a fraction of 10 and its core in 16 states.
---@param horse integer
---@param attribute integer
---@return table ring
local function getHorseRing(horse, attribute)
    return {
        value = Util.Clamp(((GetAttributeBaseRank(horse, attribute) or 0) + 1) / 10, 0, 1),
        core = math.floor(getCore(horse, attribute) / 100 * 15 + 0.5),
    }
end

--- Makes one of the horse page's rows with only a title in its info box.
---@param title string The game's text key of the row's title.
---@param value string? The row's value.
---@return table row
local function newHorseRow(title, value)
    return { label = game(title), value = value, info = { label = game(title) } }
end

--- Makes the horse page's Overview row: the health and stamina rings, bonding and
--- the speed and acceleration bars.
---@param horse integer The horse.
---@return table row
local function newHorseOverviewRow(horse)
    return newOverviewRow({
        horse = {
            health = getHorseRing(horse, CORE_ATTRIBUTES.health),
            stamina = getHorseRing(horse, CORE_ATTRIBUTES.stamina),
            bonding = true,
        },
        attributes = {
            {
                label = fill("PMPLAYER_HORSE_PHYSIQUE_STAT_SPEED"),
                bar = getHorseBar(horse, HORSE_SPEED),
            },
            {
                label = fill("PMPLAYER_HORSE_PHYSIQUE_STAT_ACCELERATION"),
                bar = getHorseBar(horse, HORSE_ACCELERATION),
            },
        },
    })
end

--- Makes the horse page from the horse the player rides or last rode: Overview
--- with its rings and bars, and its bonding, health and stamina levels. Without a
--- horse the page still opens, with its heading and an empty Overview.
---@param horse integer? The horse.
---@return table page
local function buildHorse(horse)
    local page = newPage("horse")
    page.title = game("AT_HORSE")
    if not horse then
        page.rows = {
            { group = game("PMPLAYER_STATS") },
            newOverviewRow({}),
        }
        return page
    end

    local bonding = GetAttributeRank(horse, HORSE_BONDING) or 0
    local healthLevel = (GetAttributeBaseRank(horse, CORE_ATTRIBUTES.health) or 0) + 1
    local staminaLevel = (GetAttributeBaseRank(horse, CORE_ATTRIBUTES.stamina) or 0) + 1
    page.rows = {
        { group = game("PMPLAYER_STATS") },
        newHorseOverviewRow(horse),
        newHorseRow("PMPLAYER_HORSE_BONDING_TITLE", fill("HORSE_BONDING_LEVEL", bonding)),
        newHorseRow("PMPLAYER_HORSE_HEALTH_TITLE", fill("PMPLAYER_VALUE_LEVEL", healthLevel)),
        newHorseRow("PMPLAYER_HORSE_STAMINA_TITLE", fill("PMPLAYER_VALUE_LEVEL", staminaLevel)),
    }

    return page
end

--- Makes the context every builder of one build gets.
---@param id string The page.
---@return table context { page, ped, horse, player }.
function Pages.GetContext(id)
    local ped = PlayerPedId()
    return {
        page = id,
        ped = ped,
        horse = Pages.GetHorse(ped),
        player = PlayerId(),
    }
end

--- Makes a page from the game's values, before any builder.
---@param id string A page, or "index".
---@param context table The build's context.
---@return table page
local function buildDefault(id, context)
    if id == "index" then return buildIndex() end
    if id == "general" then return buildGeneral() end
    if id == "stats" then return buildStats() end
    if id == "horse" then return buildHorse(context.horse) end
    return buildCore(id, context.ped)
end

--- Checks whether a page id is known.
---@param id any
---@return boolean
function Pages.IsKnown(id)
    return id == "index" or Util.Contains(Pages.IDS, id)
end

--- Makes a page: the game's values, then each builder in order. A builder's error
--- leaves the page as the builders before it made it.
---@param id string A page, or "index".
---@return table page
---@return table context
function Pages.Build(id)
    local context = Pages.GetContext(id)
    local page = buildDefault(id, context)

    for _, builder in ipairs(Pages.builders[id] or {}) do
        local result = Consumers.Call(builder.resource, {
            call = "build",
            builder = builder.id,
            page = page,
            context = context,
        })

        if type(result) == "table" then
            page = result
        end
    end

    if id ~= "index" then
        page.hidden = page.hidden == true or (id == "stats" and #(page.rows or {}) == 0)
    end

    return page, context
end

-- The id the next builder gets
local nextBuilder = 0

--- Adds a builder of a resource for a page, after the ones before it.
---@param resource string The resource whose dispatcher runs it.
---@param id string A page, or "index".
---@return integer builder
function Pages.AddBuilder(resource, id)
    nextBuilder = nextBuilder + 1
    local list = Pages.builders[id] or {}
    list[#list + 1] = { id = nextBuilder, resource = resource }
    Pages.builders[id] = list
    return nextBuilder
end

--- Removes a builder, when its resource owns it.
---@param resource string The resource asking.
---@param builder integer The builder.
---@return boolean removed
function Pages.RemoveBuilder(resource, builder)
    for _, list in pairs(Pages.builders) do
        for index, entry in ipairs(list) do
            if entry.id == builder and entry.resource == resource then
                table.remove(list, index)
                return true
            end
        end
    end

    return false
end

--- Removes every builder of a resource, as when it stops.
---@param resource string
---@return integer count How many it removed.
function Pages.RemoveBuildersOf(resource)
    local count = 0
    for _, list in pairs(Pages.builders) do
        for index = #list, 1, -1 do
            if list[index].resource == resource then
                table.remove(list, index)
                count = count + 1
            end
        end
    end

    return count
end

--- Counts the builders of each page.
---@return table<string, integer> counts
function Pages.CountBuilders()
    local counts = {}
    for id, list in pairs(Pages.builders) do
        counts[id] = #list
    end

    return counts
end
