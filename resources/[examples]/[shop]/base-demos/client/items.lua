-- What the game's item database gives for an item, without opening a shop.
-- /demos item <name> prints every field to the console (F8) and shows the item's
-- pictures on screen for a while, numbered: its inventory icon, then every
-- texture entry as the game lists it (dictionary/texture). A missing picture
-- draws nothing. /demos item alone hides them

local Demo <const> = BaseDemos.Demo

-- How long the pictures stay on screen
local SHOW_MS <const> = 20000

-- How long to wait for the pictures' texture dictionaries to load
local LOAD_MS <const> = 3000

-- The item on screen, with its pictures ({ dict, texture, caption } each), its
-- text lines and the game time it hides at
local shown = nil

-- The screen's render id, asked once (see setScreenRenderTarget)
local screenRenderId = nil

--- Points script draws at the screen; call it each frame before drawing. The
--- game resets the render id every frame and draws 2D only on the screen's id.
local function setScreenRenderTarget()
    if not screenRenderId then
        local ok, renderId = pcall(Citizen.InvokeNative, 0x52F0982D7FD156B6, Citizen.ResultAsInteger()) -- GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID
        screenRenderId = (ok and math.type(renderId) == "integer" and renderId >= 0) and renderId or 0
    end

    SetTextRenderId(screenRenderId)
end

--- Creates a text the game's text natives draw.
---@param text string The text to draw.
---@return integer varString The game's text handle.
local function createVarString(text)
    return Citizen.InvokeNative(0xFA925AC00EB830B9, 10, "LITERAL_STRING", text, Citizen.ResultAsLong()) -- VAR_STRING
end

--- Draws a line of text.
---@param text string The text to draw.
---@param x number 0 to 1 from the left.
---@param y number 0 to 1 from the top.
---@param scale number The text's scale.
---@param centered boolean Whether the text is centered on x.
local function drawText(text, x, y, scale, centered)
    -- DisplayText and SetTextColor do nothing since build 1436, so draw with their
    -- _BG_ versions
    BgSetTextScale(scale + 0.0, scale + 0.0)
    BgSetTextColor(255, 255, 255, 235)
    SetTextCentre(centered)
    BgDisplayText(createVarString(text), x + 0.0, y + 0.0)
end

--- Adds a field to the console's detail lines, tables one level deep.
---@param details string[] The detail lines to add to.
---@param name string The field's name.
---@param value any The field's value.
local function addField(details, name, value)
    if type(value) ~= "table" then
        details[#details + 1] = ("%s: %s"):format(name, tostring(value))
        return
    end

    -- Add the table's fields under its name, sorted by key
    details[#details + 1] = name .. ":"
    local keys = {}
    for key in pairs(value) do
        keys[#keys + 1] = key
    end

    table.sort(keys, function(first, second)
        return tostring(first) < tostring(second)
    end)

    for _, key in ipairs(keys) do
        local field = value[key]
        if type(field) == "table" then
            local parts = {}
            for fieldKey, fieldValue in pairs(field) do
                parts[#parts + 1] = ("%s=%s"):format(tostring(fieldKey), type(fieldValue) == "number" and fieldValue > 0xFFFF and ("0x%08X"):format(fieldValue) or tostring(fieldValue))
            end

            table.sort(parts)
            details[#details + 1] = ("  %s: %s"):format(tostring(key), table.concat(parts, " "))
        else
            details[#details + 1] = ("  %s: %s"):format(tostring(key), tostring(field))
        end
    end
end

--- Gets the pictures to show for an item: its icon and its raw entries.
---@param info table The item's database entry.
---@return table[] pictures { dict, texture, caption }
local function getPictures(info)
    local pictures = {}
    if info.image then
        pictures[#pictures + 1] = { info.image[1], info.image[2], "icon" }
    end

    -- Add every texture entry, in the game's order
    for entryIndex, texture in ipairs(info.textures or {}) do
        if texture.dict then
            pictures[#pictures + 1] = { texture.dict, texture.texture, "entry " .. entryIndex }
        end
    end

    return pictures
end

--- Looks an item up, prints it and shows its pictures.
---@param name string The item's name, such as "CONSUMABLE_APPLE".
local function inspectItem(name)
    local info = NativeShop.GetItemDatabase(name)
    if not info then
        Demo.Say(("The game has no item '%s'. Hiding the pictures."):format(name))
        shown = nil
        return
    end

    -- Print every field, sorted by name
    local fields = {}
    for key in pairs(info) do
        fields[#fields + 1] = key
    end

    table.sort(fields)
    local details = {}
    for _, key in ipairs(fields) do
        addField(details, key, info[key])
    end

    Demo.Say(("Item '%s':"):format(name), details)

    -- Load the pictures' texture dictionaries
    local pictures = getPictures(info)
    for _, picture in ipairs(pictures) do
        RequestStreamedTxd(picture[1], false)
    end

    NativeShop.WaitFor(function()
        for _, picture in ipairs(pictures) do
            local loaded = HasStreamedTxdLoaded(picture[1])
            if loaded ~= true and loaded ~= 1 then return false end
        end

        return true
    end, LOAD_MS)

    -- Show the pictures with the item's texts under them
    local lines = {
        ("%s  |  %s  |  brand: %s"):format(name, tostring(info.label), tostring(info.brand)),
        "Catalog description: " .. tostring(info.catalogDescription),
        "Description: " .. tostring(info.description),
    }
    for lineIndex, line in ipairs(info.readLines or {}) do
        lines[#lines + 1] = ("Read %d: %s"):format(lineIndex, line)
    end

    shown = { pictures = pictures, lines = lines, untilTime = GetGameTimer() + SHOW_MS }
end

--- Draws the shown item every frame while it is shown.
local function drawShownItem()
    while shown and GetGameTimer() < shown.untilTime do
        -- Point the draws at the screen: the game resets the target every frame
        setScreenRenderTarget()

        -- Draw the pictures in a grid, each with its number and texture name
        local columns = 6
        for pictureIndex, picture in ipairs(shown.pictures) do
            local column = (pictureIndex - 1) % columns
            local row = (pictureIndex - 1) // columns
            local x = 0.1 + column * 0.16
            local y = 0.2 + row * 0.26
            DrawRect(x + 0.0, y + 0.0, 0.14, 0.2, 0, 0, 0, 160, false, true)
            DrawSprite(picture[1], picture[2], x + 0.0, y + 0.0, 0.13, 0.18, 0.0, 255, 255, 255, 255, false)
            drawText(("%d: %s"):format(pictureIndex, picture[3]), x, y + 0.1, 0.25, true)
            drawText(("%s/%s"):format(picture[1], picture[2]), x, y + 0.115, 0.2, true)
        end

        -- Draw the texts on a dark band under the grid
        DrawRect(0.5, 0.72 + #shown.lines * 0.011, 0.96, #shown.lines * 0.022 + 0.01, 0, 0, 0, 160, false, true)
        for lineIndex, line in ipairs(shown.lines) do
            drawText(line, 0.03, 0.72 + (lineIndex - 1) * 0.022, 0.25, false)
        end

        Wait(0)
    end

    shown = nil
end

--- Prints an item's data and shows its pictures, for /demos item; with no name,
--- hides them.
---@param name string? The item's name, such as "CONSUMABLE_APPLE".
function Demo.InspectItem(name)
    if not name then
        shown = nil
        return
    end

    local running = shown ~= nil
    inspectItem(name)
    if shown and not running then
        drawShownItem()
    end
end
