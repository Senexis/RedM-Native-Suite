-- /native_playermenu: the resource's own command, for integrators checking the
-- menu
--   /native_playermenu [page]
--       prints whether the menu is open, and every key of a page (or of every
--       page) with who set it

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Menu <const> = NativePlayerMenu.Menu
local Pages <const> = NativePlayerMenu.Pages

--- Gets a key's value as a line.
---@param value any
---@return string
local function describeValue(value)
    if type(value) ~= "table" or Text.IsTextValue(value) then return Text.ToString(value) end
    if value.values then return ("%d values, at %d"):format(#value.values, value.index or 1) end
    if value[1] ~= nil and type(value[1]) == "table" then return ("%d rows"):format(#value) end
    if value.cash or value.gold then
        return ("price %s"):format(tostring(value.cash or value.gold))
    end
    return ("%s/%s"):format(tostring(value.dict or value[1]), tostring(value.texture or value[2]))
end

RegisterCommand("native_playermenu", function(_, arguments)
    local open, owner = Menu.IsOpen()
    local details = { { "Open", open and ("yes, by %s"):format(owner) or "no" } }
    for _, page in ipairs(Pages.ORDER) do
        if arguments[1] == nil or arguments[1] == page then
            for _, key in ipairs(Pages.KEY_ORDER[page]) do
                details[#details + 1] = {
                    page .. "." .. key,
                    ("%s (%s)"):format(describeValue(Menu.Get(page, key)), Menu.keys[page]:GetOwner(key) or "default"),
                }
            end
        end
    end

    Util.Log("The player menu:", details)
end, false)
