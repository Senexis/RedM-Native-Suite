-- Shared pieces for the demos, such as images and swatches. The shared sample the
-- control rows write is in sample.lua
--
-- Every row that opens a menu sets sale = false, so the sale and new marks of the
-- rows inside stay where they are. Only the Sale & New demo lets them carry up

---@class Demo
---@field TICK table The game's tick icon.
---@field ITEM table An inventory icon for sample rows.
---@field YELLOW_TICK table The tick icon in yellow.
---@field HOT table The game's hot climate icon.
---@field COLD table The game's cold climate icon.
---@field OWNED_STAMP table The game's owned stamp.
---@field SALE_STAMP table The game's sale stamp.
---@field SWATCHES table[] Six swatches with every mark a swatch can have.
---@field GENERATED table[] The six tints of one bandolier, drawn by the game.
---@field GENERATED_B table[] The six tints of a second bandolier.
---@field CHOICES table The options of the control rows, by what they choose.
---@field EFFECTS table[] Each effect, its label and whether it is a core.
---@field VIEWS table The views of each view group, with their labels.
---@field sample table The shared sample store the control rows write.
---@field HORSE_CARD table The horse card's definition.
---@field CARD table The info card's definition.
---@field settings table<string, boolean> Whether each setting is on, by key.
local Demo = {}
BaseDemos.Demo = Demo

Demo.TICK = { "generic_textures", "tick" }
Demo.ITEM = { "inventory_items", "consumable_pineapples_can" }
Demo.YELLOW_TICK = { "generic_textures", "tick", color = "COLOR_YELLOW" }
-- The game's hot and cold climate icons, in color
Demo.HOT = { "rpg_textures", "rpg_hot" }
Demo.COLD = { "rpg_textures", "rpg_cold" }
-- The game's stamps, as its own tiles show the owned one on owned items
Demo.OWNED_STAMP = { "elements_stamps_text_en", "stamp_owned" }
Demo.SALE_STAMP = { "elements_stamps_text_en", "stamp_sale" }

-- Six swatches with every mark a swatch can have
Demo.SWATCHES = {}
for swatchNumber = 1, 6 do
    Demo.SWATCHES[swatchNumber] = {
        "overhead",
        "overhead_kill_" .. swatchNumber,
        name = "Color " .. swatchNumber,
        owned = swatchNumber == 2,
        locked = swatchNumber == 5,
        new = swatchNumber == 6,
    }
end

-- The last swatch brings its own Select label
Demo.SWATCHES[6].prompts = { select = "Purchase" }

--- Gets the swatches the game draws from an item, the six tints of one bandolier.
---@param model string The bandolier's model number, such as "000".
---@return table[] swatches One generated swatch per tint.
local function getTints(model)
    local swatches = {}
    for tintNumber = 1, 6 do
        swatches[tintNumber] = {
            generate = ("CLOTHING_ITEM_M_BANDOLIER_%s_TINT_%03d"):format(model, tintNumber),
            ped = "male",
            name = "Tint " .. tintNumber,
        }
    end

    return swatches
end

Demo.GENERATED = getTints("000")
Demo.GENERATED_B = getTints("001")

--- Gets a tile image the game draws from one bandolier tint, as its own tiles show
--- clothing.
---@param tintNumber integer The tint, from 1 to 6.
---@return table image A generated image for a row's tile.
function Demo.GetTile(tintNumber)
    return { generate = Demo.GENERATED[(tintNumber - 1) % 6 + 1].generate, ped = "male" }
end

--- Prints a message to the F8 console, with its detail lines in the same print.
---@param message string A sentence, ending with a colon when details follow.
---@param details table? Detail lines: { label, value } pairs or plain strings.
function Demo.Say(message, details)
    local lines = { "[NativeShopDemos] " .. message }
    for _, detail in ipairs(details or {}) do
        if type(detail) == "table" then
            lines[#lines + 1] = ("  %s: %s"):format(detail[1], tostring(detail[2]))
        else
            lines[#lines + 1] = "  " .. tostring(detail)
        end
    end

    print(table.concat(lines, "\n"))
end

--- Closes the shop when it is open, waiting up to five seconds for it to close.
function Demo.CloseShop()
    if not NativeShop.IsOpen() then return end

    NativeShop.Close()
    NativeShop.WaitFor(function()
        return not NativeShop.IsOpen()
    end, 5000)
end
