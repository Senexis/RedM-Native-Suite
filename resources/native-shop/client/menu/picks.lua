-- Picker menus: menu:Pick() shows a menu and waits until the player picks a row
-- with Select, then returns to the menu before it and hands the row back. Rows
-- that open a menu still open it, so a picker can have sub-menus: a pick covers
-- the picker and every menu gone to from it. Back from the picker itself, or
-- anything else that leaves it, ends the pick with nothing picked
--
-- A pick is { id, owner, busy, opensShop, key, depth }. Its depth is the number of
-- stack entries below the picker (key): a menu belongs to the pick while the stack
-- under it is at least that deep. Results reach the caller once the menu the
-- player returns to shows, so what the caller does next lands on that menu

local Util <const> = NativeLib.Util
local List <const> = NativeShop.List
local Nav <const> = NativeShop.Nav

---@class Picks
---@field serial integer The last pick id handed out.
---@field results table<integer, table> The result of each finished pick until its
--- caller takes it, by id.
local Picks = {
    serial = 0,
    results = {},
}
NativeShop.Picks = Picks

--- Starts a pick for a resource. The running handlers stop keeping the shop busy
--- until the pick ends, so the player can use the picker.
---@param owner string The resource that waits for the pick.
---@param opensShop boolean Whether the pick opens the shop, so picking closes it
--- again.
---@return table pick The new pick.
function Picks.Create(owner, opensShop)
    Picks.serial = Picks.serial + 1
    return {
        id = Picks.serial,
        owner = owner,
        opensShop = opensShop,
        busy = NativeShop.Busy.Suspend(),
    }
end

--- Ends a pick and keeps its result for the caller. Picks that already ended are
--- ignored.
---@param pick table The pick.
---@param result table? { menu, item, index } for a picked row; nil when nothing
--- was picked.
function Picks.Finish(pick, result)
    if pick.done then return end

    pick.done = true
    NativeShop.Busy.Restore(pick.busy)
    Picks.results[pick.id] = Util.Assign({
        picked = result ~= nil,
        owner = pick.owner,
    }, result or {})
end

--- Takes the result of a pick once it ended.
---@param id integer The pick's id.
---@return table? result { picked, menu, item, index }; nil while the pick goes on.
function Picks.Take(id)
    local result = Picks.results[id]
    Picks.results[id] = nil
    return result
end

--- Gets the pick the menu on screen belongs to: the newest pick, while the menu is
--- the picker or one gone to from it.
---@param session table? The session.
---@return table? pick
function Picks.GetActive(session)
    local picks = session and session.picks
    local pick = picks and picks[#picks]
    if not pick or not session.current or #session.stack < pick.depth then return nil end
    return pick
end

--- Checks whether Select picks a row of a menu: the menu shows inside a pick and
--- the row is one of its own that opens no menu.
---@param menu table The menu on screen.
---@param item table? The row.
---@return boolean
function Picks.IsPickable(menu, item)
    if not item or List.IsCoreRow(item) or type(item.values.opens) == "string" then return false end
    return Nav.GetCurrentKey() == menu.key and Picks.GetActive(Nav.session) ~= nil
end

--- Adds a page's pending pick to the session once its picker shows, and delivers
--- the picks that ended on the way to the page.
---@param session table The session.
---@param pending table The page that shows.
function Picks.OnShown(session, pending)
    if pending.pick and not pending.pick.done then
        pending.pick.depth = #session.stack
        pending.pick.key = pending.key
        session.picks = session.picks or {}
        table.insert(session.picks, pending.pick)
    end

    Picks.Deliver(pending)
end

--- Hands their results to the picks that ended on the way to a page, and ends the
--- pick of a page that will not show, with nothing picked.
---@param pending table The page.
function Picks.Deliver(pending)
    for _, entry in ipairs(pending.picked or {}) do
        Picks.Finish(entry.pick, entry.result)
    end

    pending.picked = nil
    if pending.pick and not pending.pick.depth then
        Picks.Finish(pending.pick, nil)
    end
end

--- Takes the picks whose picker the player goes back past out of the session, and
--- notes them on the page with nothing picked. A pick stays while its picker is
--- still the menu at its depth.
---@param session table The session, with the stack the page goes back to.
---@param pending table The page that shows next.
function Picks.EndLeft(session, pending)
    local picks = session.picks or {}
    while #picks > 0 do
        local pick = picks[#picks]
        local entry = #session.stack == pick.depth and pending or session.stack[pick.depth + 1]
        if entry and entry.key == pick.key then return end

        table.remove(picks)
        pending.picked = pending.picked or {}
        table.insert(pending.picked, { pick = pick })
    end
end

--- Ends every pick of a session that closes, with nothing picked, except the
--- results already on their way.
---@param session table The session.
function Picks.EndAll(session)
    if session.pending then
        Picks.Deliver(session.pending)
    end

    for index = #(session.picks or {}), 1, -1 do
        Picks.Finish(session.picks[index], nil)
    end

    session.picks = nil
end

-- A resource that stops never takes its results
AddEventHandler("onResourceStop", function(name)
    for id, result in pairs(Picks.results) do
        if result.owner == name then
            Picks.results[id] = nil
        end
    end
end)
