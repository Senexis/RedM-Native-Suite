-- Row results: a short line a row shows as its tooltip after something was done
-- on it, in red when it failed. Results belong to the menu on screen: leaving it
-- or closing the shop forgets them, and a prompt press or value change on a row
-- clears that row's. A new search, sort or filter clears its row's result, and a
-- search the Sort row's too
--
-- A server call that failed or timed out turns the prompt that made it into Retry
-- (Select for a change), which runs the same handler again (Bridge.Retry)

local Util <const> = NativeLib.Util
local Nav <const> = NativeShop.Nav

---@class Results
---@field key string? The menu the results are on.
---@field list table<any, table> Each row's result, by item id: { ok, text, retry
--- }.
local Results = {
    key = nil,
    list = {},
}
NativeShop.Results = Results

--- Redraws the focused row's details and prompts when its result changed.
---@param id any The item id whose result changed.
local function redraw(id)
    if NativeShop.Render.focused and NativeShop.Render.focused.id == id then
        NativeShop.Render.dirty.details = true
        NativeShop.Render.dirty.prompts = true
    end
end

--- Shows a result on a row of the menu on screen, replacing the row's last one.
--- Nothing happens for a menu that is not on screen, as when the player moved on
--- before a server answered.
---@param menu table The menu.
---@param id any The item id.
---@param ok boolean Whether it worked.
---@param text any? The text to show; by default, when it did not work, "Something
--- went wrong."
---@param retry table? The run of a server call that failed, which Retry runs
--- again.
---@return boolean shown Whether the menu is on screen, so the result shows.
function Results.Show(menu, id, ok, text, retry)
    -- A press that failed gives its cooldowns back, so the player can try again
    if not ok and id ~= nil then
        NativeShop.Cooldowns.Clear(menu, id, nil, true)
    end

    if Nav.GetCurrentKey() ~= menu.key or id == nil then return false end

    if Results.key ~= menu.key then
        Results.Forget()
        Results.key = menu.key
    end

    if text == nil and not ok then
        text = Util.GetText("menus.actionFailed")
    end

    if text == nil then
        Results.Clear(menu, id)
        return true
    end

    Results.list[id] = { ok = ok == true, text = text, retry = not ok and retry or nil }
    redraw(id)
    return true
end

--- Clears a row's result, so its own tooltip shows again.
---@param menu table The menu.
---@param id any The item id.
function Results.Clear(menu, id)
    if Results.key ~= menu.key or Results.list[id] == nil then return end

    Results.list[id] = nil
    redraw(id)
end

--- Forgets every result, once the menu they are on is left or the shop closes.
function Results.Forget()
    Results.key = nil
    Results.list = {}
end

--- Gets the tooltip a row's result shows: its text as is when it worked, in red
--- when it did not.
---@param menu table The menu.
---@param item table? The row's item.
---@return string? tooltip Nil when the row has no result.
function Results.GetTooltip(menu, item)
    if not item or Results.key ~= menu.key then return nil end

    local result = Results.list[item.id]
    if not result then return nil end

    local text = Util.GetTextString(result.text)
    if result.ok then return text end
    return Util.GetErrorText(text)
end

--- Gets the run a prompt of a row runs again as Retry, when a server call it made
--- failed.
---@param menu table The menu.
---@param item table? The row's item.
---@param name string The prompt's name, such as "select".
---@return table? retry { owner, slot, event, busy, change, prompt }; nil when the
--- prompt has none.
function Results.GetRetry(menu, item, name)
    if not item or Results.key ~= menu.key then return nil end

    local result = Results.list[item.id]
    local retry = result and result.retry
    if retry and retry.prompt == name then return retry end
end
