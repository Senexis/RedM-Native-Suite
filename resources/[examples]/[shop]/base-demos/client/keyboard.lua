-- The game's onscreen keyboard from a handler of your own, from an open shop, in
-- each of the game's text types and with a length limit. The game hides the shop
-- while its keyboard is up; the shop stays open, ignores the keys meanwhile and
-- shows again after. What the player typed shows on the row

local TYPES <const> = {
    "Default",
    "Email",
    "Password",
    "Numeric",
    "Alphabet",
    "Gamertag",
    "Filename",
}

-- What was last typed on each row, by row id
local typed = NativeShop.CreateStore({ over = false, types = false, short = false })

--- Keeps what the player typed on a row, and says how the keyboard ended.
---@param event table The Select event.
---@param text string? What the player typed.
---@param status string How the keyboard ended.
---@return boolean ok
---@return string result
local function keepTyped(event, text, status)
    if text and text ~= "" then
        typed[event.item.id] = text
        return true, ('You typed "%s"'):format(text)
    end

    if status == "done" then
        typed[event.item.id] = false
        return true, "You typed nothing"
    end

    return false, ("The keyboard ended: %s"):format(status)
end

--- Gets what was last typed on a row, for its right text.
---@param event table The bound key's event.
---@return string? text
local function getTyped(event)
    return typed[event.item.id] or nil
end

NativeShop.CreateMenu({
    id = "keyboard",
    title = "KEYBOARD",
    subtitle = "Typing Text",
    scene = "menu",
    parent = "values",
    store = typed,
    items = {
        {
            id = "over",
            label = "From the Shop",
            rightText = getTyped,
            description = "The game hides the menu while its keyboard is up; the menu stays open and shows again once you are done",
            prompts = { select = "Type" },
            tooltip = "What you type shows on the right",
            onSelect = function(event)
                local text, status = NativeShop.ShowKeyboard({
                    title = "Type Anything",
                    description = "What you type shows on the row",
                })
                return keepTyped(event, text, status)
            end,
        },
        {
            id = "types",
            label = "Text Type",
            options = TYPES,
            description = "The game's text types; left and right while typing move the cursor, not this option",
            prompts = { select = "Type" },
            tooltip = "Pick a type, then Type",
            onSelect = function(event)
                local typeName = TYPES[event.item:Get("value") or 1]
                local text, status = NativeShop.ShowKeyboard({
                    title = typeName,
                    description = "Typed with the text type " .. typeName,
                    type = typeName:lower(),
                })
                return keepTyped(event, text, status)
            end,
        },
        {
            id = "short",
            label = "Short Text",
            rightText = getTyped,
            description = "The keyboard takes at most 10 characters",
            prompts = { select = "Type" },
            tooltip = "Up to 10 characters",
            onSelect = function(event)
                local text, status = NativeShop.ShowKeyboard({
                    title = "Up to 10 Characters",
                    maxLength = 10,
                })
                return keepTyped(event, text, status)
            end,
        },
    },
})
