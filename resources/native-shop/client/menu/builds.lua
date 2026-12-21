-- When a menu's items builder runs. cache = ms keeps the built rows that long for
-- re-entries with the same context, search, filter and sort; cache = true keeps
-- them until menu:Refresh(). A row with prefetch = true builds the menu it opens
-- after Config.prefetch.delayMs of focus and keeps the rows
-- Config.prefetch.keepMs. A language or units change drops every menu's kept rows

local Util <const> = NativeLib.Util
local Choices <const> = NativeShop.Choices
local Filter <const> = NativeShop.Filter
local Sort <const> = NativeShop.Sort
local Config <const> = NativeShop.Config
local Nav <const> = NativeShop.Nav
local State <const> = NativeShop.State

---@class Builds
---@field focused table? The focused row's item while it has prefetch, nil
--- otherwise.
---@field focusedAt integer? When it got focus, in game time.
---@field prefetched table? The focused row whose menu was prefetched, so it is
--- done once.
---@field generation integer Goes up when every menu's kept rows are dropped.
local Builds = {
    focused = nil,
    focusedAt = nil,
    prefetched = nil,
    generation = 0,
}
NativeShop.Builds = Builds

--- Gets what a menu's builder is run with, which its kept rows must match to be
--- shown again.
---@param menu table The menu.
---@param context any The context it is gone to with.
---@return table input { context, search, filter, sort, generation }
function Builds.GetInput(menu, context)
    local choice = Filter.GetChoice(menu)
    return {
        context = Util.Copy(context),
        search = menu.searchText,
        filter = choice and Choices.GetId(choice),
        sort = Util.Copy(Sort.GetOrder(menu)),
        generation = Builds.generation,
    }
end

--- Checks whether a menu's last build can be shown again without running its
--- builder: it was kept (cache, or a prefetch) and is still within its time (cache
--- = true has none), for the same input.
---@param menu table The menu.
---@param context any The context it is gone to with.
---@return boolean
function Builds.IsFresh(menu, context)
    if not menu.builder or not menu.builtInput or not menu.builtAt then return false end

    local cache = menu.values.cache
    if cache == true then return Util.IsEqual(menu.builtInput, Builds.GetInput(menu, context)) end

    local keepMs = cache or 0
    if menu.prefetched then
        keepMs = math.max(keepMs, Config.prefetch.keepMs)
    end

    if GetGameTimer() - menu.builtAt > keepMs then return false end
    return Util.IsEqual(menu.builtInput, Builds.GetInput(menu, context))
end

--- Checks whether a menu's builder is running for the same input, as for a prefetch
--- that waits.
---@param menu table The menu.
---@param context any The context it is gone to with.
---@return boolean
local function isBuildingFor(menu, context)
    return menu.building ~= nil and menu.buildInput ~= nil and Util.IsEqual(menu.buildInput, Builds.GetInput(menu, context))
end

--- Runs a menu's items builder as the menu is entered, unless its kept rows can
--- show again or a prefetch for the same input is still running.
---@param menu table The menu.
---@param context any The context it is gone to with.
---@return boolean ok False when the builder failed (see Bridge.Build).
function Builds.Enter(menu, context)
    if Builds.IsFresh(menu, context) then
        menu.prefetched = nil
        Util.Trace(("Showing the kept rows of menu '%s' without running its items builder."):format(menu.key))
        return true
    end

    if isBuildingFor(menu, context) then
        menu.loading = true
        menu.buildPrefetch = nil
        return true
    end

    return NativeShop.Bridge.Build(menu, context)
end

--- Drops a menu's kept rows, so its builder runs the next time it is entered. Its
--- rows stay as they are until then.
---@param menu table The menu.
function Builds.Drop(menu)
    menu.builtInput = nil
    menu.prefetched = nil
end

--- Drops every menu's kept rows, as their texts may change with the language or the
--- units.
function Builds.DropAll()
    Builds.generation = Builds.generation + 1
end

--- Runs the builder of the menu a prefetch row opens, once per focus after
--- Config.prefetch.delayMs, unless that menu is in use, kept or being built.
---@param menu table? The menu on screen.
---@param item table? The focused row's item.
function Builds.RunFrame(menu, item)
    if not menu or not item or item.values.prefetch ~= true or type(item.values.opens) ~= "string" then
        Builds.focused = nil
        Builds.prefetched = nil
        return
    end

    local now = GetGameTimer()
    if Builds.focused ~= item then
        Builds.focused = item
        Builds.focusedAt = now
        Builds.prefetched = nil
    end

    local session = Nav.session
    if Builds.prefetched == item or now - Builds.focusedAt < Config.prefetch.delayMs then return end
    if not session or session.requested then return end

    Builds.prefetched = item
    local target = State.GetMenu(State.GetKey(menu.owner, item.values.opens))
    if not target or not target.builder or Nav.IsUsing(target.key) or State.IsDisabled(menu, item) then
        return
    end

    if Builds.IsFresh(target, nil) or isBuildingFor(target, nil) then return end

    Util.Trace(("Prefetching menu '%s' for the focused row."):format(target.key))
    NativeShop.Bridge.Build(target, nil, true)
end

--- Forgets the focused row, once the shop has closed.
function Builds.OnClosed()
    Builds.focused = nil
    Builds.focusedAt = nil
    Builds.prefetched = nil
end
