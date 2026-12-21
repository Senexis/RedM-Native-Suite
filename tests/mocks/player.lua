-- A player driving the shop menu: prompts, focus, tabs and steppers as UI
-- events, and what the menu shows read back from the databinding tree

local Hashes = require("mocks.hashes")

local Player = {}

--- Installs the player driver into the mock as Mock.player.
---@param Mock table The mock, from require("mocks").
---@param context table The state the mock's parts share.
function Player.Install(Mock, context)
    local joaat = Hashes.Joaat
    local u32 = Hashes.U32
    local post = context.post
    local shopApp = Mock.shopApp
    local databinding = Mock.databinding

    --- Gets the signed hash of a name.
    ---@param name string
    ---@return integer
    local function hashOf(name)
        return joaat(name)
    end

    local player = {}

    Mock.player = player

    -- The event hash each prompt sends
    local PROMPT_EVENT = {
        select = "GENERIC_SHOP_UI_SELECT",
        option = "GENERIC_SHOP_UI_SELECT_OPTION",
        toggle = "GENERIC_SHOP_UI_SELECT_TOGGLE",
        info = "GENERIC_SHOP_UI_SELECT_INFO",
        modify = "GENERIC_SHOP_UI_SELECT_MODIFY",
    }

    -- The field name of each prompt under GenericShop.Prompts
    local PROMPT_FIELD = {
        select = "Select",
        option = "Option",
        toggle = "Toggle",
        info = "Info",
        modify = "Modify",
        adjust = "Adjust",
        back = "Back",
    }

    --- Queues a UI event that comes from the player's input, which resets the game's
    --- input timer.
    ---@param ... any What post takes.
    local function input(...)
        Mock.inputAt = Mock.time
        post(...)
    end

    --- Gets the prompt as the player sees it.
    ---@param name string A key of PROMPT_FIELD, such as "select".
    ---@return table? prompt { label, enabled, held }, or nil when the prompt is
    --- hidden.
    function player.prompt(name)
        local fieldPath = "GenericShop.Prompts." .. PROMPT_FIELD[name]
        local visible = Mock.get(fieldPath .. "Visible") == true
        local held = Mock.get(fieldPath .. "HeldVisible") == true
        if not visible and not held then return nil end
        return {
            label = Mock.get(fieldPath .. "Label"),
            enabled = Mock.get(fieldPath .. (held and "HeldEnabled" or "Enabled")) == true,
            held = held,
        }
    end

    --- Presses a prompt on the focused row. Modify also presses the tab input of its
    --- direction, in the same frame.
    ---@param name string A key of PROMPT_FIELD, such as "select".
    ---@param direction integer? For modify: -1 for left, anything else for right.
    ---@return boolean pressed
    ---@return string? reason "hidden" when the prompt is not shown.
    function player.press(name, direction)
        local prompt = player.prompt(name)
        if not prompt then return false, "hidden" end

        if name == "modify" then
            Mock.justPressed[u32(joaat(direction == -1 and "INPUT_GAME_MENU_TAB_LEFT" or "INPUT_GAME_MENU_TAB_RIGHT"))] = true
            input(0, hashOf("ITEM_SELECTED"), shopApp.focus, hashOf(PROMPT_EVENT[name]))
        else
            input(1, hashOf("ITEM_SELECTED"), shopApp.focus, hashOf(PROMPT_EVENT[name]))
        end

        return true
    end

    --- Selects on a palette row, which sends the palette's own hash with the swatch's
    --- index.
    ---@param swatch integer
    function player.paletteSelect(swatch)
        input(1, hashOf("ITEM_SELECTED"), swatch, 0xD47D24A1)
    end

    --- Presses back.
    function player.back()
        input(1, hashOf("ITEM_SELECTED"), shopApp.focus, 0x4C999AAD)
    end

    --- Moves the focus to a row.
    ---@param index integer 0-based.
    function player.focus(index)
        input(1, hashOf("ITEM_UNFOCUSED"), shopApp.focus, 0)
        shopApp.focus = index
        input(1, hashOf("ITEM_FOCUSED"), index, 0)
    end

    --- Moves the focus down a row, stopping at the last.
    function player.down()
        player.focus(math.min(shopApp.focus + 1, shopApp.size - 1))
    end

    --- Moves the focus up a row, stopping at the first.
    function player.up()
        player.focus(math.max(shopApp.focus - 1, 0))
    end

    --- Steps the focused stepper.
    ---@param delta integer
    function player.adjust(delta)
        input(1, 0xBB5C7348, delta, hashOf("GENERIC_SHOP_UI_STEPPER"))
    end

    --- Steps the palette.
    ---@param delta integer
    function player.palette(delta)
        input(1, 0xBB5C7348, delta, 0x82801441)
    end

    --- Clicks a palette swatch.
    ---@param swatch integer
    function player.click(swatch)
        input(1, hashOf("DATA_ADJUSTABLE_CHANGED_ABSOLUTE"), swatch, hashOf("GENERIC_SHOP_UI_PALETTE_FOCUSLESS"))
    end

    --- Switches the category tab, wrapping around. The page index changes before the
    --- event arrives.
    ---@param direction integer 1 for the next tab, -1 for the previous.
    function player.tab(direction)
        local count = Mock.get("GenericShop.CategoryCount") or 1
        local currentIndex = Mock.get("GenericShop.PageFilterCurrentPageIndex") or 0
        local nextIndex = (currentIndex + direction) % count
        local mainEntry = databinding.roots["GenericShop"]
        databinding.entries[mainEntry].fields.PageFilterCurrentPageIndex = {
            kind = "int",
            value = nextIndex,
        }
        input(1, direction > 0 and 0x29EB385C or 0xD4E9057D, 0, 0)
    end

    --- Gets what a row shows: its fields and its hash.
    ---@param index integer 0-based.
    ---@return table? row Nil when there is no row; { invalid = true } when its entry
    --- was removed.
    function player.row(index)
        local row = shopApp.rows[index]
        if not row then return nil end

        local record = databinding.entries[row.entry]
        if not record or not record.valid then return { invalid = true } end

        local out = { hash = row.hash }
        for name, field in pairs(record.fields) do
            out[name] = field.value
        end

        return out
    end

    --- Gets the label a row shows: its raw text, else the text of its label hash.
    ---@param index integer 0-based.
    ---@return string?
    function player.rowLabel(index)
        local row = player.row(index)
        if not row then return nil end

        if row.uiItemRawText and row.uiItemRawText ~= "" then return row.uiItemRawText end
        return Mock.text(row.uiItemLabel)
    end

    --- Gets the shop's title.
    ---@return string?
    function player.title()
        return Mock.text(Mock.get("GenericShop.Title"))
    end

    --- Gets the current category's label.
    ---@return string?
    function player.subtitle()
        return Mock.text(Mock.get("GenericShop.PageFilterCurrentPageLabel"))
    end
end

return Player
