-- Writing the pages into the stats screen's datastore, under the names the game's
-- own script makes: the first screen's tiles at the root, the cards in
-- playerSkillsDatastore, and the open page's rows and info box in
-- playerSkillsInfoboxDatastore. Only what changed reaches the game, and a list is
-- cleared and filled again only when its shape changes, so a refresh keeps the
-- player's place

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Databinding <const> = NativeLib.Natives.Databinding
local Bind <const> = NativeLib.Bind
local Pages <const> = NativeStats.Pages
local Datastore <const> = NativeStats.Datastore

---@class Render
local Render = {}
NativeStats.Render = Render

local SKILLS <const> = "playerSkillsDatastore"
local INFO <const> = "playerSkillsInfoboxDatastore"
local PANELS <const> = SKILLS .. ".playerSkillPanel"
local ROWS <const> = INFO .. ".itemList"
local ATTRIBUTES <const> = INFO .. ".attributes"

-- The most lines a card has, as the game's script makes them
local CARD_LINES <const> = 8

-- The flow link each card goes to, by page
local LINKS <const> = {
    general = "to_general",
    health = "to_health",
    stamina = "to_stamina",
    deadeye = "to_deadeye",
    stats = "to_mp_general_stat",
}

-- The dictionaries the game's script gives an attribute's icon and end icon when
-- none is named
local ATTRIBUTE_ICON_DICT <const> = "pausemenu_player"
local END_ICON_DICT <const> = "pausemenu_player_update"

-- How deep Render.RequestImages looks for pictures: pages, a page, its rows, a
-- row, its info, its attributes, an attribute and its icon
local IMAGE_DEPTH <const> = 8

-- The shape each list was last filled in, by list path
local shapes = {}

-- What each root field holds, as the game has it
local roots = {}

Bind.MarkList(PANELS)
Bind.MarkList(ROWS)
Bind.MarkList(ATTRIBUTES)

--- Writes a string field at the datastore's root, as the game's script writes
--- playerName.
---@param name string
---@param value string
local function writeRoot(name, value)
    if roots[name] == value then return end

    Databinding.AddDataStringFromPath("", name, value)
    roots[name] = value
end

--- Reads an image into its dictionary and texture, as strings: { dict, texture } or
--- a texture alone with a default dictionary.
---@param image any
---@param defaultDict string? The dictionary for a texture name alone.
---@return string dict "" when there is none.
---@return string texture "" when there is none.
---@return string? color
local function readImage(image, defaultDict)
    if type(image) == "string" and defaultDict then return defaultDict, image, nil end

    local dict, texture, color = Bind.ReadImage(image)
    if not dict then return "", "", nil end
    return dict, texture, color
end

--- Writes the first screen: the names, the tiles' pictures and whether the horse's
--- can be picked.
---@param index table The index page.
---@param horseShown boolean Whether the horse page shows.
function Render.Index(index, horseShown)
    writeRoot("playerName", Datastore.ToRaw(index.playerName))
    writeRoot("horseName", Datastore.ToRaw(index.horseName))

    local playerDict, playerTexture = readImage(index.playerImage)
    local horseDict, horseTexture = readImage(index.horseImage)
    Bind.Set("player.multiplayerPlayerTexture", "raw", playerTexture)
    Bind.Set("player.multiplayerPlayerTXD", "raw", playerDict)
    Bind.Set("player.multiplayerHorseTexture", "raw", horseTexture)
    Bind.Set("player.multiplayerHorseTXD", "raw", horseDict)

    Bind.Set("sessionInfo.isHorseAlive", "bool", horseShown and index.horseEnabled ~= false)
    Bind.Set("sessionInfo.characterName", "raw", Datastore.ToRaw(index.characterName))
    Bind.Set("sessionInfo.isCharacterDeleteAvailable", "bool", index.deleteAvailable == true)
end

--- Writes one of a card's conditions: its icon shows when it is set, and is lit
--- when "active".
---@param panel string The card's path.
---@param name string The condition's name in the datastore: "Weight", "Toxicity",
--- ...
---@param value any true, "active" or nil.
local function writeCondition(panel, name, value)
    Bind.Set(("%s.is%sVisible"):format(panel, name), "bool", value == true or value == "active")
    Bind.Set(("%s.is%sActive"):format(panel, name), "bool", value == "active")
end

--- Writes a card's line.
---@param path string The line's path.
---@param line table label, value, accent, endIcon, rank.
local function writeLine(path, line)
    local dict, texture, color = readImage(line.endIcon, ATTRIBUTE_ICON_DICT)
    Bind.Set(path .. ".label", "raw", Datastore.ToRaw(line.label))
    Bind.Set(path .. ".value", "raw", Datastore.ToRaw(line.value))
    Bind.Set(path .. ".isActive", "bool", line.accent == true)
    Bind.Set(path .. ".endIconTexture", "raw", texture)
    Bind.Set(path .. ".endIconTXD", "raw", dict)
    Bind.Set(path .. ".endIconColor", "hash", color or "COLOR_WHITE")
    Bind.Set(path .. ".isEndIconVisible", "bool", texture ~= "")
    Bind.Set(path .. ".rank", "raw", Datastore.ToRaw(line.rank))
    Bind.Set(path .. ".rankVisible", "bool", line.rank ~= nil)
end

--- Writes one card.
---@param slot integer The card's place among the five, from 0.
---@param id string The page.
---@param page table The page.
---@return string panel The card's path.
---@return integer lineCount
local function writeCard(slot, id, page)
    local panel = ("%s.rpgPanel%d"):format(SKILLS, slot)
    local card = page.card or {}
    local dict, texture = readImage(card.image)
    local iconDict, iconTexture = readImage(card.icon)
    local conditions = type(card.conditions) == "table" and card.conditions or {}

    Bind.Set(panel .. ".label", "label", Bind.GetLabel(card.label or page.title))
    Bind.Set(panel .. ".textureName", "raw", texture)
    Bind.Set(panel .. ".textureTxd", "raw", dict)
    Bind.Set(panel .. ".iconTextureName", "raw", iconTexture)
    Bind.Set(panel .. ".iconTextureTxd", "raw", iconDict)
    Bind.Set(panel .. ".isIconVisible", "bool", iconTexture ~= "")
    Bind.Set(panel .. ".link", "hash", LINKS[id])
    Bind.Set(panel .. ".isLocked", "bool", card.locked == true)

    writeCondition(panel, "Weight", conditions.weight)
    writeCondition(panel, "Toxicity", conditions.toxicity)
    writeCondition(panel, "Temperature", conditions.temperature)
    writeCondition(panel, "Wellbeing", conditions.wellbeing)
    local _, temperatureTexture = readImage(conditions.temperatureImage, ATTRIBUTE_ICON_DICT)
    Bind.Set(panel .. ".TemperatureTexture", "raw", temperatureTexture)

    local footer = card.footer
    if footer == nil and next(conditions) ~= nil then
        footer = Text.GetGameText("PMPLAYER_CONDITIONS")
    end

    Bind.Set(panel .. ".footerText", "raw", Datastore.ToRaw(footer))

    local lines = type(card.lines) == "table" and card.lines or {}
    local count = math.min(#lines, CARD_LINES)
    for index = 1, count do
        writeLine(("%s.rpgLines%d%d"):format(SKILLS, index - 1, slot), lines[index])
    end

    return panel, count
end

--- Writes the player's page: one card for each page that shows, in the game's
--- order.
---@param pages table<string, table> The built pages, by id.
function Render.Cards(pages)
    local shown = {}
    local shape = {}
    for slot, id in ipairs(Pages.CARDS) do
        local page = pages[id]
        if page and not page.hidden then
            local panel, count = writeCard(slot - 1, id, page)
            shown[#shown + 1] = { panel = panel, slot = slot - 1, count = count }
            shape[#shape + 1] = id .. ":" .. count
        end
    end

    Datastore.FillList(shapes, PANELS, table.concat(shape, ","), function()
        for _, card in ipairs(shown) do
            local attributes = card.panel .. ".attributes"
            Bind.MarkList(attributes)
            Bind.ClearList(attributes)
            for index = 1, card.count do
                Bind.Insert(attributes, ("%s.rpgLines%d%d"):format(SKILLS, index - 1, card.slot), "player_attribute_item")
            end

            Bind.Insert(PANELS, card.panel, "pause_info_panel_list")
        end
    end)
end

--- Writes a page's rows into the list and its title. Rows are groups ({ group }) or
--- stats.
---@param page table The page.
function Render.Rows(page)
    Bind.Set(INFO .. ".pageTitle", "raw", Datastore.ToRaw(page.title))

    local rows = type(page.rows) == "table" and page.rows or {}
    local shape = {}
    for index, row in ipairs(rows) do
        local path = ("%s.rpgItems%d"):format(INFO, index - 1)
        Bind.Set(path .. ".rpg_pause_item_index", "int", index - 1)
        if row.group ~= nil then
            Bind.Set(path .. ".label", "label", Bind.GetLabel(row.group))
            shape[index] = "g"
        else
            local dict, texture = readImage(row.image)
            Bind.Set(path .. ".label", "label", Bind.GetLabel(row.label))
            Bind.Set(path .. ".value", "raw", Datastore.ToRaw(row.value))
            Bind.Set(path .. ".isActive", "bool", row.active ~= false)
            Bind.Set(path .. ".isAccentColorActive", "bool", row.accent == true)
            Bind.Set(path .. ".textureName", "raw", texture)
            Bind.Set(path .. ".textureTxd", "raw", dict)
            Bind.Set(path .. ".textureVisible", "bool", texture ~= "")
            Bind.Set(path .. ".rank", "raw", Datastore.ToRaw(row.rank))
            Bind.Set(path .. ".rankVisible", "bool", row.rank ~= nil)
            shape[index] = "r"
        end
    end

    Datastore.FillList(shapes, ROWS, table.concat(shape), function()
        for index, row in ipairs(rows) do
            local template = row.group ~= nil and "player_group_item" or "player_list_item"
            Bind.Insert(ROWS, ("%s.rpgItems%d"):format(INFO, index - 1), template)
        end
    end)
end

--- Writes one of the info box's attribute lines.
---@param path string The line's path.
---@param attribute table label, value, icon, active, accent, bar, endIcon.
local function writeAttribute(path, attribute)
    local iconDict, iconTexture = readImage(attribute.icon, ATTRIBUTE_ICON_DICT)
    local endDict, endTexture, endColor = readImage(attribute.endIcon, END_ICON_DICT)
    local bar = type(attribute.bar) == "table" and attribute.bar or nil

    Bind.Set(path .. ".isIconVisible", "bool", iconTexture ~= "")
    Bind.Set(path .. ".iconTexture", "raw", iconTexture)
    Bind.Set(path .. ".iconTXD", "raw", iconTexture ~= "" and iconDict or ATTRIBUTE_ICON_DICT)
    Bind.Set(path .. ".label", "raw", Datastore.ToRaw(attribute.label))
    Bind.Set(path .. ".value", "raw", Datastore.ToRaw(attribute.value))
    Bind.Set(path .. ".isActive", "bool", attribute.active == true)
    Bind.Set(path .. ".isRowActive", "bool", attribute.accent == true)
    Bind.Set(path .. ".barVisible", "bool", bar ~= nil)
    Bind.Set(path .. ".statValue", "float", bar and bar.value or 0)
    Bind.Set(path .. ".statEquipmentValue", "float", bar and (bar.equipment or bar.value) or 0)
    Bind.Set(path .. ".statCapacityValue", "float", bar and bar.capacity or 0)
    Bind.Set(path .. ".isEndIconVisible", "bool", endTexture ~= "")
    Bind.Set(path .. ".endIconTexture", "raw", endTexture)
    Bind.Set(path .. ".endIconTXD", "raw", endTexture ~= "" and endDict or END_ICON_DICT)
    Bind.Set(path .. ".endIconColor", "hash", endColor or "COLOR_WHITE")
end

--- Writes one of the horse's rings in the info box.
---@param name string "health" or "stamina".
---@param ring table? value (0-1), max (the unlocked most, as a state) and core
--- (0-15); nil hides it.
local function writeHorseRing(name, ring)
    local path = ("%s.horseRPGStats.%s"):format(INFO, name)
    ring = type(ring) == "table" and ring or nil
    Bind.Set(path .. ".isVisible", "bool", ring ~= nil)
    Bind.Set(path .. ".unlockedMaxAsState", "int", ring and ring.max or 0)
    Bind.Set(path .. ".normalizedValue", "float", ring and Util.Clamp(ring.value or 0, 0, 1) or 0)
    Bind.Set(("%s.%sCore.status.state"):format(path, name), "int", ring and ring.core or 0)
end

--- Gets the info box a row shows: the page's info under the row's own, with the
--- row's label.
---@param page table The page.
---@param row table? The row.
---@return table info
function Render.GetInfo(page, row)
    local info = Util.Copy(type(page.info) == "table" and page.info or {})
    if type(row) == "table" and type(row.info) == "table" then
        for key, value in pairs(row.info) do
            info[key] = value
        end
    end

    if info.label == nil and type(row) == "table" then
        info.label = row.label
    end

    if info.tooltip == nil then
        info.tooltip = page.tooltip
    end

    return info
end

--- Writes the info box for a row of a page.
---@param page table The page.
---@param row table? The focused row; nil shows the page's own info.
function Render.Info(page, row)
    local info = Render.GetInfo(page, row)
    local dict, texture = readImage(info.image)
    local progressionDict, progressionTexture = readImage(info.progression)
    local cores = type(info.cores) == "table" and info.cores or {}
    local horse = type(info.horse) == "table" and info.horse or {}

    Bind.Set(INFO .. ".label", "label", Bind.GetLabel(info.label))
    Bind.Set(INFO .. ".description", "label", Bind.GetLabel(info.description))
    Bind.Set(INFO .. ".textureName", "raw", texture)
    Bind.Set(INFO .. ".textureTxd", "raw", dict)
    Bind.Set(INFO .. ".tooltipText", "label", Bind.GetLabel(info.tooltip))

    Bind.Set(INFO .. ".RPGPlayerHealthVisible", "bool", cores.health == true)
    Bind.Set(INFO .. ".RPGPlayerStaminaVisible", "bool", cores.stamina == true)
    Bind.Set(INFO .. ".RPGPlayerDeadeyeVisible", "bool", cores.deadeye == true)
    Bind.Set(INFO .. ".RPGPlayerProgressionIconVisible", "bool", progressionTexture ~= "")
    Bind.Set(INFO .. ".RPGPlayerProgressionIconTxn", "raw", progressionTexture)
    Bind.Set(INFO .. ".RPGPlayerProgressionIconTxd", "raw", progressionDict)

    writeHorseRing("health", horse.health)
    writeHorseRing("stamina", horse.stamina)
    -- The item's icon follows the engine's playerInfo.horseInfo.bondingLevel;
    -- bonding.bondingRankTexture has no effect in game, so it isn't written
    Bind.Set(INFO .. ".horseRPGStats.bonding.isVisible", "bool", horse.bonding ~= nil and horse.bonding ~= false)

    local attributes = type(info.attributes) == "table" and info.attributes or {}
    for index, attribute in ipairs(attributes) do
        writeAttribute(("%s.rpgInfo%d"):format(INFO, index - 1), attribute)
    end

    Datastore.FillList(shapes, ATTRIBUTES, tostring(#attributes), function()
        for index = 1, #attributes do
            Bind.Insert(ATTRIBUTES, ("%s.rpgInfo%d"):format(INFO, index - 1), "player_attribute_item")
        end
    end)
end

--- Gets the first stat row of a page, to focus when it shows.
---@param page table
---@return integer? index From 1.
function Render.GetFirstRow(page)
    for index, row in ipairs(type(page.rows) == "table" and page.rows or {}) do
        if row.group == nil then return index end
    end

    return nil
end

--- Asks for the dictionaries of every picture in some pages, and gives them back.
---@param pages table
---@return string[] dicts
function Render.RequestImages(pages)
    local dicts = {}
    Bind.RequestImages(pages, dicts, IMAGE_DEPTH)
    local list = {}
    for dict in pairs(dicts) do
        list[#list + 1] = dict
    end

    return list
end

--- Forgets what was written, as when the screen closed: the next open fills the
--- lists again.
function Render.Reset()
    shapes = {}
end
