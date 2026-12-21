-- Opening and closing the shop, and moving between menus. Navigating makes a
-- pending menu and loads it (its items builder and texture dictionaries) before
-- asking the UI for the scene, so it shows with its textures; render.lua builds
-- the page when the UI posts NEW_PAGE. A current menu with history = false stays
-- off the stack, so Back skips it

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Databinding <const> = NativeLib.Natives.Databinding
local UiApps <const> = NativeLib.Natives.UiApps
local AppLaunchResults <const> = NativeLib.Enums.AppLaunchResults
local State <const> = NativeShop.State
local Config <const> = NativeShop.Config
local ItemDatabase <const> = NativeShop.ItemDatabase
local Scenes <const> = NativeShop.Scenes
local Filter <const> = NativeShop.Filter
local Search <const> = NativeShop.Search
local PlayerSettings <const> = NativeShop.PlayerSettings
local Events <const> = NativeShop.Events
local List <const> = NativeShop.List

---@class NavSession One open shop: the menus behind the current one and the one
--- being gone to.
---@field stack table[] The menus behind the current one, as { key, focus, context
--- }.
---@field current table? The menu on screen: { key, context, history }.
---@field pending table? The menu being gone to, until the UI shows it.
---@field options table The options the shop was opened with.

---@class Nav
---@field session NavSession? The open session.
---@field hidden table? A hidden session, for Nav.Resume.
---@field closing boolean Whether we closed the UI app and it does not read as
--- stopped yet.
---@field closedUnderAt integer? When the session closed while another app held
--- the shop's app, until the game runs it again or stops holding it.
local Nav = {
    session = nil,
    hidden = nil,
    closing = false,
}
NativeShop.Nav = Nav

-- The game's texture dictionaries the shop UI uses, streamed in whenever the shop
-- opens. The stamps are the ones the game's own tiles show, such as "owned"
local GAME_DICTS <const> = {
    generic_textures = true,
    menu_textures = true,
    elements_stamps_text_en = true,
}

-- How long the shop's UI app may take to accept a transition, and then to turn the
-- page, before the player stays on the current menu
local TRANSITION_TIMEOUT_MS <const> = 2000
local PAGE_TIMEOUT_MS <const> = 3000

--- Asks the shop UI app for a transition, such as "next_scene". False is a
--- refusal.
---@param name string The transition's name.
---@return boolean accepted Whether the app accepted it.
function Nav.RequestTransition(name)
    local accepted = UiApps.RequestTransition(Util.APP, name)
    Util.Trace(("Asked the shop's UI for the transition '%s'."):format(name), {
        { "Result", tostring(accepted) },
        { "Transitioning", tostring(UiApps.IsTransitioning(Util.APP)) },
    })
    return accepted
end

--- Checks whether the shop is open: a session, or the UI app running for any other
--- reason.
---@return boolean
function Nav.IsOpen()
    return Nav.session ~= nil or UiApps.IsRunning(Util.APP)
end

-- The UI state machine of the game's catalog book, which native-catalog's book
-- runs too
local CATALOG_MACHINE <const> = 0xF9E9025D

--- Checks whether a catalog book is open, by its UI state machine. The shop never
--- opens over one, unless native-catalog opens it there (a weapon customized at the
--- counter).
---@return boolean
function Nav.IsCatalogOpen()
    return NativeLib.Flow.StateMachineExists(CATALOG_MACHINE)
end

--- Gets the parents of a menu, oldest first, for the default Back path.
---@param menu table The menu.
---@return string[] keys The parents' keys.
local function getParents(menu)
    local parents = {}
    local seen = { [menu.key] = true }
    local parentKey = menu.values.parent and State.GetKey(menu.owner, menu.values.parent)
    while parentKey and not seen[parentKey] and State.GetMenu(parentKey) do
        seen[parentKey] = true
        table.insert(parents, 1, parentKey)
        local parent = State.GetMenu(parentKey)
        parentKey = parent.values.parent and State.GetKey(parent.owner, parent.values.parent)
    end

    return parents
end

--- Streams in the texture dictionaries of a menu's item images and its details,
--- waiting up to a second for them. Only a thread can call it.
---@param menu table The menu.
function Nav.LoadImages(menu)
    local dicts = {}
    for _, item in ipairs(menu.items) do
        Bind.RequestImages(item.values, dicts)
    end

    Bind.RequestImages(menu.values.details, dicts)
    for _, dict in ipairs(Bind.WaitForDicts(dicts, 1000)) do
        Util.Warn(("Texture dictionary '%s' did not load within 1 s. Its images stay blank."):format(dict), Util.GetWhere(menu.key))
    end
end

--- Loads what a menu needs before it shows: runs its items builder unless its kept
--- rows can show again, then streams in its images. A builder that waits gets
--- Config.loadingRowAfterMs before the menu shows with its Loading row.
---@param pending table The session's pending page; marked `built` when the builder
--- ran, and `failed` when it failed.
local function loadMenu(pending)
    local menu = State.GetMenu(pending.key)
    if not menu then return end

    -- A lazy list counts again as it is entered, as its items are built again too
    if menu.lazy and not pending.rebuild then
        menu.lazyCountKey = nil
        menu.lazyWholeKey = nil
    end

    -- Run the items builder, and give one that waits a moment to return
    if menu.builder and not pending.rebuild then
        pending.failed = not NativeShop.Builds.Enter(menu, pending.context)
        pending.built = true
        if menu.loading then
            Util.WaitFor(function()
                return not menu.loading
            end, Config.loadingRowAfterMs)
            pending.failed = menu.buildFailed == true
        end

        if pending.failed then return end
    end

    Nav.LoadImages(menu)
end

--- Loads what the shop needs before it launches: the swatch textures, text blocks,
--- the game's texture dictionaries, the first menu (see loadMenu) and the item
--- database. Waits up to 3 s for the swatch dictionary.
---@param session table The session, for its first menu.
local function prepareShop(session)
    if not Util.WaitFor(function()
        return CreateSwatchTextureDict(40) == 1
    end, 3000) then
        Util.Warn("The swatch texture dictionary did not load within 3 s. Swatches may be blank.")
    end

    Util.RequestTextBlocks({ "shop", "satch", "ward" })

    for dict in pairs(GAME_DICTS) do
        RequestStreamedTxd(dict, false)
    end

    if session.pending then
        loadMenu(session.pending)
    end

    ItemDatabase.Load()
end

--- Tells the player a menu could not be opened, as its items builder failed: the
--- shop's error sound, and a notice when the shop closes or does not open, as the
--- feed shows none over an open shop.
---@param closing boolean? Whether the shop closes or does not open.
function Nav.ShowFailure(closing)
    Util.PlaySound("NAV_ERROR")
    if closing then
        NativeShop.Toast.Notify(Util.GetText("menus.failed"))
    end
end

--- Goes back from the menu on screen once its items builder failed, as on a
--- refresh, telling the player and marking the row they come back to. On the first
--- menu, closes the shop.
function Nav.LeaveFailed()
    local session = Nav.session
    if not session or session.requested then return end

    Nav.ShowFailure(#session.stack == 0)
    Nav.GoBack("error")
    if session.pending and session.pending.back then
        session.pending.markFailed = true
    end
end

--- Checks whether a menu would show an empty screen: a list scene with no visible
--- rows once built. A search row or a waiting builder's Loading row counts.
---@param key string The menu's key.
---@param context any The context it opens with.
---@return boolean
local function isEmpty(key, context)
    local menu = State.GetMenu(key)
    if not menu or menu.loading or Scenes.Get(menu.values.scene).list == false then return false end
    -- A lazy list counts for the context it opens with; a kept search or filter choice
    -- shows No Results instead
    if menu.lazy then
        return State.GetLazyCount(menu, context) == 0 and menu.searchText == nil and Filter.GetChoice(menu) == nil
    end
    if Search.IsShown(menu) then return false end

    for _, item in ipairs(menu.items) do
        if item.values.visible ~= false then return false end
    end

    return true
end

--- Gives up on the pending page: the player stays on the current menu, with the
--- stack as it was before the page was asked for.
---@param session table The session.
---@param pending table The pending page.
local function cancelPending(session, pending)
    session.stack = pending.restore or session.stack
    session.pending = nil
    session.requested = nil
    session.requestedAt = nil
    NativeShop.Picks.Deliver(pending)
end

--- Asks the UI every frame for a transition to the pending page, then waits for
--- render.lua to build it. On a timeout the player stays; only a thread calls it.
---@param session table The session.
---@param pending table The pending page.
---@param name string The transition, such as "next_scene".
local function transitionTo(session, pending, name)
    --- Checks whether the pending page was built, replaced or dropped, or the session
    --- ended.
    ---@return boolean
    local function isSettled()
        return Nav.session ~= session or session.pending ~= pending
    end

    local accepted = Util.WaitFor(function()
        return isSettled() or Nav.RequestTransition(name)
    end, TRANSITION_TIMEOUT_MS)
    if isSettled() then return end

    session.requestedAt = GetGameTimer()
    local problem = ("did not accept the transition '%s' within %d ms"):format(name, TRANSITION_TIMEOUT_MS)
    if accepted then
        if Util.WaitFor(isSettled, PAGE_TIMEOUT_MS) then return end

        problem = ("accepted the transition '%s' but did not turn the page within %d ms"):format(name, PAGE_TIMEOUT_MS)
    end

    -- Stay on the current menu
    local details = Util.GetWhere(pending.key)
    details[#details + 1] = { "Current Menu", tostring(Nav.GetCurrentKey()) }
    details[#details + 1] = { "Transitioning", tostring(UiApps.IsTransitioning(Util.APP)) }
    Util.Warn(("The shop's UI %s. Staying on the current menu."):format(problem), details)
    cancelPending(session, pending)
end

--- Loads the pending menu in a thread, then asks the UI for a transition to it,
--- unless another page was asked for or the session ended meanwhile. A menu gone to
--- (Nav.GoTo) that has no rows once built does not open: the player stays where
--- they are.
---@param session table The session.
---@param name string The transition, such as "next_scene".
local function loadThenTransition(session, name)
    local pending = session.pending
    session.requested = true
    session.requestedAt = GetGameTimer()
    CreateThread(function()
        local ok, failure = pcall(loadMenu, pending)
        if Nav.session ~= session or session.pending ~= pending then return end

        if not ok then
            Util.Error("Loading a menu failed. Staying on the current menu:", {
                { "Menu", pending.key },
                tostring(failure),
            })
            cancelPending(session, pending)
            return
        end

        -- Stay on the current menu when the new one's builder failed, marking the row
        -- pressed
        if pending.failed then
            Util.Warn(("The items builder of menu '%s' failed. Staying on the current menu."):format(pending.key))
            cancelPending(session, pending)
            Nav.ShowFailure()
            if pending.goTo then
                NativeShop.Render.MarkFailed()
            end

            return
        end

        -- Stay on the current menu when the new one has no rows
        if pending.goTo and isEmpty(pending.key, pending.context) then
            Util.Warn(("Menu '%s' has no rows to show. Not opening it."):format(pending.key))
            cancelPending(session, pending)
            return
        end

        transitionTo(session, pending, name)
    end)
end

--- Releases the texture dictionaries the shop streamed in: the game's, the item
--- database's and those of menu images. The next request streams them in again.
function Nav.ReleaseDicts()
    local dicts = Util.Copy(GAME_DICTS)
    for _, requested in ipairs({ Bind.dicts.requested, ItemDatabase.dicts }) do
        for dict in pairs(requested) do
            dicts[dict] = true
        end
    end

    for dict in pairs(dicts) do
        SetStreamedTxdAsNoLongerNeeded(dict)
    end

    Bind.dicts = { requested = {}, pending = {} }
end

--- Creates a session with no menus yet.
---@param options table? Takes holdToClose, orbitCamera and allowWalking.
---@return table session The new session.
local function createSession(options)
    options = options or {}

    --- Gets an option from the open options, else from the core's config.
    ---@param name string The option's name.
    ---@return boolean enabled Whether the option is on.
    local function getOption(name)
        if options[name] == nil then return Config[name] == true end
        return options[name] == true
    end

    --- Gets an option that is not only on or off, from the open options, else the
    --- core's config.
    ---@param name string The option's name.
    ---@return any value
    local function getValue(name)
        if options[name] == nil then return Config[name] end
        return options[name]
    end

    --- Gets whether holding Back closes the shop: from the open options, else the
    --- player's settings or the core's config.
    ---@return boolean enabled
    local function getHoldToClose()
        if options.holdToClose == nil then return PlayerSettings.GetHoldToClose() end
        return options.holdToClose == true
    end

    local session = {
        stack = {},
        options = {
            holdToClose = getHoldToClose(),
            orbitCamera = getOption("orbitCamera"),
            allowWalking = getOption("allowWalking"),
            closeOnInterrupt = getValue("closeOnInterrupt"),
            interrupts = NativeShop.Interrupts.GetEnabled(options.interrupts),
            idleMs = NativeShop.Interrupts.GetIdleMs(options.interrupts),
        },
        activeAt = GetGameTimer(),
        ownHoldToClose = options.holdToClose ~= nil,
    }

    -- The shop's own walking and interrupts, which the menus' keys go over
    -- (Nav.ApplyMenuOptions)
    session.own = {
        allowWalking = session.options.allowWalking,
        orbitCamera = session.options.orbitCamera,
        closeOnInterrupt = session.options.closeOnInterrupt,
        interrupts = session.options.interrupts,
        idleMs = session.options.idleMs,
    }
    session.watch = NativeShop.Interrupts.Watch(session.options.interrupts)
    return session
end

-- The open options a menu key of the same name goes over, besides interrupts
local MENU_OPTIONS <const> = { "allowWalking", "orbitCamera", "closeOnInterrupt" }

--- Gets the session's open options without what its menus' keys put over them, to
--- open it again with (Nav.Resume).
---@param session table The session.
---@return table options
local function getOwnOptions(session)
    local own = session.own
    local interrupts = Util.Copy(own.interrupts)
    interrupts.idle = own.idleMs or false
    local options = Util.Assign({}, session.options)
    for _, name in ipairs(MENU_OPTIONS) do
        options[name] = own[name]
    end

    options.interrupts = interrupts
    return options
end

--- Puts the allowWalking, orbitCamera, closeOnInterrupt and interrupts keys of the
--- session's menus over the shop's own. The deepest menu that sets a key wins.
---@param session table The session.
---@param key string? The key of the menu about to show, while none is current yet.
function Nav.ApplyMenuOptions(session, key)
    local keys = {}
    for _, entry in ipairs(session.stack) do
        keys[#keys + 1] = entry.key
    end

    local top = key or (session.current and session.current.key)
    if top then
        keys[#keys + 1] = top
    end

    -- Find the deepest menu that sets each key, else keep the shop's own
    local own = session.own
    local options = session.options
    local found = {}
    for index = #keys, 1, -1 do
        local menu = State.GetMenu(keys[index])
        for name, value in pairs(menu and menu.values or {}) do
            if found[name] == nil and (name == "interrupts" or Util.Contains(MENU_OPTIONS, name)) then
                found[name] = value
            end
        end
    end

    for _, name in ipairs(MENU_OPTIONS) do
        local value = found[name]
        if value == nil then
            value = own[name]
        end

        options[name] = value
    end

    local enabled = own.interrupts
    local idleMs = own.idleMs
    if found.interrupts ~= nil then
        enabled = NativeShop.Interrupts.GetEnabled(found.interrupts, own.interrupts)
        idleMs = NativeShop.Interrupts.GetIdleMs(found.interrupts, own.idleMs or false)
    end

    options.idleMs = idleMs
    if not Util.IsEqual(enabled, options.interrupts) then
        options.interrupts = enabled
        session.watch = NativeShop.Interrupts.Watch(enabled)
    end
end

--- Gets the history option of a menu gone to. A picker always stays in the way
--- back, so the menus gone to from it know their pick (picks.lua).
---@param options table The navigation options.
---@param pick table? The pick the menu is gone to for.
---@return boolean? history
local function getHistory(options, pick)
    if pick then return nil end
    return options.history
end

--- Checks whether a session closes when an interrupt starts, by its
--- closeOnInterrupt option.
---@param session table The session.
---@return boolean
local function closesOnInterrupt(session)
    local value = session.options.closeOnInterrupt
    if value == "walking" then return session.options.allowWalking == true end
    return value == true
end

--- Gets why a session cannot open now: a shop that closes on interrupts does not
--- open while one of them holds, and the player is told why.
---@param session table The new session.
---@return string? reason A reason from Interrupts.GetReason; nil when it can open.
local function getBlockedReason(session)
    if not closesOnInterrupt(session) then return nil end

    local reason = NativeShop.Interrupts.GetReason(PlayerPedId(), session.options.interrupts, true)
    if reason then
        Util.Trace(("The player can't open the shop (%s)."):format(reason))
        NativeShop.Interrupts.ShowReason(reason)
    end

    return reason
end

--- Puts a path's menus on the session's stack, oldest first, leaving out those
--- that don't exist.
---@param session table The session.
---@param path string[] The menus' full keys.
local function stackPath(session, path)
    for _, pathKey in ipairs(path) do
        if State.GetMenu(pathKey) then
            table.insert(session.stack, { key = pathKey })
        end
    end
end

--- Starts a session on a menu key. The menu's canEnter runs before the shop
--- launches.
---@param key string The menu's key.
---@param options table? Session options, plus path (keys to put behind the menu,
--- oldest first; the menu's parents by default), focus, context, history (false:
--- Back skips the menu once the player moves on from it), onClose (a core function
--- called with the close reason, and whether Back was held, once the session has
--- ended) and overBook (the open catalog book of native-catalog stays: a weapon
--- customized at the counter, or the menu a catalog item opens).
---@param pick table? The pick (picks.lua) the menu opens for, as its picker.
---@return boolean ok Whether the shop opens.
---@return string? reason "disabled", "busy", "no such menu", "canceled" or the
--- interrupt that keeps the shop from opening (a reason from Interrupts.GetReason).
function Nav.Open(key, options, pick)
    options = options or {}
    if NativeShop.Interrupts.IsDisabled() then return false, "disabled" end
    if Nav.IsOpen() or (Nav.IsCatalogOpen() and not options.overBook) then return false, "busy" end

    local menu = State.GetMenu(key)
    if not menu then return false, "no such menu" end

    -- Put the path's menus behind the new one, oldest first, and their keys over the
    -- options
    local session = createSession(options)
    session.onClose = options.onClose
    stackPath(session, options.path or getParents(menu))

    Nav.ApplyMenuOptions(session, key)
    local blocked = getBlockedReason(session)
    if blocked then return false, blocked end

    -- Let the "before" handlers cancel the open
    if not NativeShop.Bridge.Check(menu.owner, "open", {
        menu = key,
        context = options.context,
    }) then
        return false, "canceled"
    end

    -- Ask the server about ace permissions again, as they may have changed since
    NativeShop.Permissions.Check()

    session.pending = {
        key = key,
        focus = options.focus,
        context = options.context,
        history = getHistory(options, pick),
        pick = pick,
    }
    session.checkEnter = true
    Nav.session = session
    Nav.hidden = nil
    Nav.Launch(session)
    return true
end

--- Checks whether the core has anything to do each frame: a session, or a toast
--- that can start the shop.
---@return boolean
function Nav.IsActive()
    return Nav.session ~= nil or NativeShop.Toast.IsPending() or Nav.closedUnderAt ~= nil
end

--- Starts the per-frame loop. It stops by itself once Nav.IsActive() is false.
function Nav.Wake()
    Util.KeepConvars(false)
    NativeShop.Render.Start()
end

--- Asks the canEnter of a new session's first menu and waits for its answer. A
--- refusal closes the session ("canceled"); only a thread can call it.
---@param session table The session.
---@return boolean allowed Whether the shop goes on to launch.
local function checkFirstMenu(session)
    local pending = session.pending
    local menu = pending and State.GetMenu(pending.key)
    if not NativeShop.Guards.Has(menu, "canEnter") then return true end

    local outcome, reason
    NativeShop.Guards.Run(session, {
        { menu = menu, name = "canEnter", event = { menu = menu.key, context = pending.context } },
    }, function(result, refusal)
        outcome = result
        reason = refusal
    end)
    while not outcome and Nav.session == session do
        Wait(0)
    end

    if Nav.session ~= session then return false end
    if outcome == "allowed" then return true end

    Nav.Close("canceled")
    if reason ~= nil then
        NativeShop.Toast.Notify(reason)
    end

    return false
end

--- Launches the shop's UI app for a session, waiting while an app that is still
--- closing blocks the launch. Only a thread can call it.
---@param session table The session.
---@return integer? result The eUiLaunchResult; nil when the session ended while
--- waiting.
local function launchApp(session)
    local _, result = NativeLib.App.Launch(Util.APP, Util.ENTRY, function()
        return Nav.session == session
    end)

    return result
end

--- Launches the shop UI for a session once prepareShop() is done, unless the
--- session has ended by then. A session that Nav.Open started asks its first menu's
--- canEnter first.
---@param session table The session.
function Nav.Launch(session)
    session.launching = true
    Events.Discard()
    Nav.Wake()
    CreateThread(function()
        if session.checkEnter and not checkFirstMenu(session) then return end

        prepareShop(session)
        if Nav.session ~= session then return end

        -- Close the session when the first menu's builder failed, as there is nothing to
        -- show
        if session.pending and session.pending.failed then
            Nav.ShowFailure(true)
            Nav.Close("error")
            return
        end

        -- Close the session when the app does not launch, or it would wait for the app
        -- forever
        local result = launchApp(session)
        if Nav.session ~= session then return end

        session.launching = false
        Util.Trace(("Launched the shop's UI app (%s)."):format(AppLaunchResults:ToString(result or 0)))
        if result ~= nil and result ~= AppLaunchResults.APP_LAUNCH_SUCCESS then
            local details = Util.GetWhere(session.pending and session.pending.key)
            details[#details + 1] = { "Result", AppLaunchResults:ToString(result) }
            Util.Warn("The shop's UI app did not launch. Closing the shop.", details)
            Nav.Close("error")
        end
    end)
end

--- Takes over a shop that something else started (a toast's prompt), on a menu.
---@param key string The menu's key.
---@param focus any? The item to focus.
---@return boolean ok False when there is no such menu, its items builder failed,
--- shops are turned off, or a "before" handler canceled the open.
function Nav.Adopt(key, focus)
    local menu = State.GetMenu(key)
    if not menu or NativeShop.Interrupts.IsDisabled() then return false end
    if not NativeShop.Bridge.Check(menu.owner, "open", { menu = key }) then return false end

    local session = createSession()
    for _, parentKey in ipairs(getParents(menu)) do
        table.insert(session.stack, { key = parentKey })
    end

    session.pending = { key = key, focus = focus }
    session.seenRunning = true
    Nav.session = session
    Nav.hidden = nil
    prepareShop(session)
    if session.pending.failed then
        Nav.ShowFailure(true)
        return false
    end

    return true
end

--- Asks a menu's canEnter before going to it, and goes on once it allows it. A
--- refusal shows its reason, and a pick on the way ends either way.
---@param session table The session.
---@param menu table The menu gone to.
---@param options table The options of Nav.GoTo.
---@param pick table? The pick the move is part of.
local function askCanEnter(session, menu, options, pick)
    local event = { menu = menu.key, context = options.context, from = session.current.key }
    NativeShop.Guards.Run(session, {
        { menu = menu, name = "canEnter", event = event },
    }, function(outcome, reason)
        if outcome == "allowed" then
            Nav.GoTo(menu.key, options, { checked = true, pick = pick })
            return
        end

        if outcome == "refused" then
            NativeShop.Guards.ShowRefusal(reason)
        end

        if pick then
            NativeShop.Picks.Finish(pick, nil)
        end
    end)
end

--- Puts the current menu on the stack so Back returns to it, unless Back skips it,
--- then the path's menus, oldest first, between it and the menu gone to.
---@param session table The session.
---@param path string[]? The full keys of the menus Back passes on the way.
local function stackCurrent(session, path)
    if session.current and not session.requested and session.current.history ~= false then
        table.insert(session.stack, {
            key = session.current.key,
            focus = NativeShop.Render.GetFocusRef(),
            context = session.current.context,
        })
    end

    if path then
        stackPath(session, path)
    end
end

--- Moves to a menu, putting the current one behind it, unless the current one was
--- gone to with history = false. The menu's canEnter runs first; when it refuses,
--- the player stays and the focused row shows its reason.
---@param key string The key of the menu to move to.
---@param options table? Takes path (keys to put between, oldest first), focus,
--- context and history (false: Back skips the new menu once the player moves on
--- from it).
---@param internal table? { checked, pick }: checked once canEnter allowed it; pick
--- is the pick (picks.lua) the menu is gone to for, as its picker.
function Nav.GoTo(key, options, internal)
    options = options or {}
    internal = internal or {}
    local pick = internal.pick

    -- Stay where we are when the shop is not open or the menu doesn't exist
    local session = Nav.session
    local menu = State.GetMenu(key)
    if not session or not menu then
        if not session then
            Util.Warn("Cannot go to a menu while the shop is not open. Ignoring it.", {
                { "Menu", tostring(key) },
            })
        else
            Util.Warn(("Menu '%s' does not exist. Not going to it."):format(tostring(key)))
        end

        if pick then
            NativeShop.Picks.Finish(pick, nil)
        end

        return
    end

    -- Ask the menu's canEnter, and go on once it allows it
    if not internal.checked and session.current and NativeShop.Guards.Has(menu, "canEnter") then
        askCanEnter(session, menu, options, pick)
        return
    end

    -- A page asked for and not shown yet is replaced: its pick ends, and the results
    -- of the picks that ended on the way to it move to the new page
    local replaced = session.requested and session.pending or nil
    if replaced and replaced.pick then
        NativeShop.Picks.Finish(replaced.pick, nil)
    end

    -- Put the current menu and the path on the stack. A page asked for and not shown
    -- yet keeps the stack it would go back to
    local restore = replaced and replaced.restore or { table.unpack(session.stack) }
    stackCurrent(session, options.path)

    -- Load the new menu, then move to it with the next scene transition
    session.pending = {
        key = key,
        focus = options.focus,
        context = options.context,
        history = getHistory(options, pick),
        goTo = true,
        restore = restore,
        pick = pick,
        picked = replaced and replaced.picked or nil,
    }

    if session.current then
        loadThenTransition(session, "next_scene")
    end
end

--- Gets the menu Back goes to from the menu on screen instead of the previous one:
--- its back key, when that names another menu that exists.
---@param session table The session.
---@return string? key Nil when Back goes to the previous menu.
local function getBackTarget(session)
    local menu = session.current and State.GetMenu(session.current.key)
    if not menu or type(menu.values.back) ~= "string" then return nil end

    local key = State.GetKey(menu.owner, menu.values.back)
    if key == menu.key or not State.GetMenu(key) then return nil end
    return key
end

--- Takes the stack entry Back goes to for a back target: the newest entry of that
--- menu, with the entries above it dropped. When the target is not on the stack,
--- the stack becomes its parents.
---@param session table The session.
---@param key string The back target's key.
---@return table entry The entry to go back to.
local function takeBackTarget(session, key)
    for index = #session.stack, 1, -1 do
        local entry = session.stack[index]
        if entry.key == key then
            for above = #session.stack, index + 1, -1 do
                Search.Forget(session.stack[above].key)
                session.stack[above] = nil
            end

            session.stack[index] = nil
            return entry
        end
    end

    for _, entry in ipairs(session.stack) do
        Search.Forget(entry.key)
    end

    session.stack = {}
    for _, parentKey in ipairs(getParents(State.GetMenu(key))) do
        table.insert(session.stack, { key = parentKey })
    end

    return { key = key }
end

--- Gets the canLeave guards of the menus the player leaves for good, newest first.
---@param entries table[] The menus' stack entries ({ key, context }), newest
--- first.
---@param to string? The key of the menu the player goes to; nil when the shop
--- closes.
---@return table[] checks The guards, for Guards.Run.
local function getLeaveChecks(entries, to)
    local checks = {}
    for _, entry in ipairs(entries) do
        local menu = State.GetMenu(entry.key)
        if NativeShop.Guards.Has(menu, "canLeave") then
            checks[#checks + 1] = {
                menu = menu,
                name = "canLeave",
                event = { menu = menu.key, context = entry.context, to = to, closing = to == nil },
            }
        end
    end

    return checks
end

--- Runs canLeave guards, then goes ahead when they all allow it. When one refuses,
--- the player stays and the focused row shows its reason.
---@param session table The session.
---@param checks table[] The guards (getLeaveChecks).
---@param proceed fun() Goes ahead.
local function runLeaveGuards(session, checks, proceed)
    NativeShop.Guards.Run(session, checks, function(outcome, reason)
        if outcome == "allowed" then
            proceed()
        elseif outcome == "refused" then
            NativeShop.Guards.ShowRefusal(reason)
        end
    end)
end

--- Gets the menus Back leaves for good, newest first, and where it goes: the menu
--- on screen, and with a back target the menus between it and the target.
---@param session table The session.
---@return table[] entries The menus' stack entries.
---@return string? to The key of the menu Back goes to; nil when it closes the
--- shop.
local function getBackLeaving(session)
    local entries = { session.current }
    local target = getBackTarget(session)
    if not target then
        local previous = session.stack[#session.stack]
        return entries, previous and previous.key
    end

    -- Leave the menus above the target's newest entry, or all of them when it has none
    local from = 1
    for index = #session.stack, 1, -1 do
        if session.stack[index].key == target then
            from = index + 1
            break
        end
    end

    for index = #session.stack, from, -1 do
        entries[#entries + 1] = session.stack[index]
    end

    return entries, target
end

--- Goes back one menu or to the back target, closing the shop on the first menu.
--- The canLeave of the menus left for good runs first.
---@param reason string? The close reason when it closes; "player" by default. With
--- "error" (the menu on screen failed), the back target and canLeave are ignored.
---@param checked boolean? Whether canLeave already allowed it.
function Nav.GoBack(reason, checked)
    local session = Nav.session
    if not session then return end
    if session.requested then return end

    -- Ask the canLeave of the menus the player leaves, and go on once they allow it
    if not checked and reason ~= "error" and session.current then
        local checks = getLeaveChecks(getBackLeaving(session))
        if #checks > 0 then
            runLeaveGuards(session, checks, function()
                Nav.GoBack(reason, true)
            end)
            return
        end
    end

    local restore = { table.unpack(session.stack) }
    local target = reason ~= "error" and getBackTarget(session)
    local previous = target and takeBackTarget(session, target) or table.remove(session.stack)
    if not previous then
        Nav.Close(reason or "player")
        return
    end

    -- Forget the search of the menu the player goes back past
    if session.current then
        Search.Forget(session.current.key)
    end

    session.pending = {
        key = previous.key,
        focus = previous.focus,
        context = previous.context,
        back = true,
        restore = restore,
    }
    NativeShop.Picks.EndLeft(session, session.pending)
    loadThenTransition(session, "prev_scene")
end

--- Goes back to the first menu of the stack. The canLeave of the menus left for
--- good runs first.
---@param checked boolean? Whether canLeave already allowed it.
function Nav.GoHome(checked)
    local session = Nav.session
    if not session or #session.stack == 0 or session.requested then return end

    -- Ask the canLeave of the menus the player leaves, and go on once they allow it
    if not checked and session.current then
        local entries = { session.current }
        for index = #session.stack, 2, -1 do
            entries[#entries + 1] = session.stack[index]
        end

        local checks = getLeaveChecks(entries, session.stack[1].key)
        if #checks > 0 then
            runLeaveGuards(session, checks, function()
                Nav.GoHome(true)
            end)
            return
        end
    end

    local first = session.stack[1]
    local restore = session.stack
    session.stack = {}

    -- Forget the searches of the menus the player goes back past
    for index = 2, #restore do
        Search.Forget(restore[index].key)
    end

    if session.current then
        Search.Forget(session.current.key)
    end

    session.pending = {
        key = first.key,
        focus = first.focus,
        context = first.context,
        back = true,
        restore = restore,
    }
    NativeShop.Picks.EndLeft(session, session.pending)
    loadThenTransition(session, "prev_scene")
end

--- Closes the shop as the player holds Back, once every menu's canLeave allows it.
--- A hold that starts while a guard waits closes at once, so no guard traps them.
---@param held boolean? The player held Back to close the whole shop.
---@param heldSince integer? The game time the hold started.
---@return boolean asked Whether the shop stays open for now: guards were asked, or
--- one waits.
function Nav.RequestClose(held, heldSince)
    local session = Nav.session
    if not session then return false end

    local waitingSince = NativeShop.Guards.GetWaitingSince()
    if waitingSince then
        if (heldSince or 0) <= waitingSince then return true end

        Nav.Close("player", held)
        return false
    end

    local entries = { session.current }
    for index = #session.stack, 1, -1 do
        entries[#entries + 1] = session.stack[index]
    end

    local checks = session.current and getLeaveChecks(entries) or {}
    if #checks == 0 then
        Nav.Close("player", held)
        return false
    end

    runLeaveGuards(session, checks, function()
        Nav.Close("player", held)
    end)
    return true
end

--- Ends the pick the menu on screen belongs to and returns to the menu before the
--- picker. When the pick opened the shop, or nothing is before it, the shop closes.
---@param pick table The pick (Picks.GetActive).
---@param result table { menu, item, index }.
function Nav.FinishPick(pick, result)
    local session = Nav.session
    if not session or session.requested then return end

    table.remove(session.picks)
    if pick.opensShop or pick.depth == 0 then
        NativeShop.Picks.Finish(pick, result)
        Nav.Close("picked")
        return
    end

    -- Cut the stack back to the menu before the picker, forgetting the searches on the
    -- way
    local restore = { table.unpack(session.stack) }
    local entry = session.stack[pick.depth]
    for index = #session.stack, pick.depth, -1 do
        if index > pick.depth then
            Search.Forget(session.stack[index].key)
        end

        session.stack[index] = nil
    end

    Search.Forget(session.current.key)
    session.pending = {
        key = entry.key,
        focus = entry.focus,
        context = entry.context,
        back = true,
        restore = restore,
        picked = { { pick = pick, result = result } },
    }
    loadThenTransition(session, "prev_scene")
end

--- Builds the current menu again (scene change, script tab switch, UI file texts).
---@param runBuilder boolean? Runs the menu's items builder again too, as after a
--- language change.
---@return boolean started False while another page is on its way, or no menu
--- shows.
function Nav.Rebuild(runBuilder)
    local session = Nav.session
    if not session or not session.current or session.requested then return false end

    session.pending = {
        key = session.current.key,
        focus = NativeShop.Render.GetFocusRef(),
        context = session.current.context,
        history = session.current.history,
        rebuild = not runBuilder,
    }
    local pending = session.pending
    session.requested = true
    session.requestedAt = GetGameTimer()
    CreateThread(function()
        transitionTo(session, pending, "next_scene")
    end)

    return true
end

--- Closes the UI app, at once when the core is stopping, as no frame will follow.
---@param reason string? The close reason.
local function closeApp(reason)
    if reason == "stop" then
        UiApps.CloseImmediate(Util.APP)
    else
        UiApps.Close(Util.APP)
    end
end

--- Ends the session. Without one, closes the UI app if it is running.
---@param reason string? "player", "script", "hide", "error", "stop" (the core is
--- stopping), "fade" (the screen went black), "disabled" (shops were turned off),
--- "picked" (a pick that opened the shop ended), "canceled" (canEnter refused the
--- first menu), "damage" or a reason from Interrupts.GetReason; "script" by
--- default.
---@param held boolean? The player held Back to close the whole shop.
function Nav.Close(reason, held)
    local session = Nav.session
    if not session then
        if UiApps.IsRunning(Util.APP) then
            closeApp(reason)
        end

        return
    end

    -- Leave the menu on screen
    session.closing = true
    Nav.closing = true
    local menu = session.current and State.GetMenu(session.current.key)
    if menu then
        NativeShop.Render.Leave(menu, nil)
    end

    -- Forget the searches of every menu in the session, unless it is only hidden
    if reason ~= "hide" then
        for _, entry in ipairs(session.stack) do
            Search.Forget(entry.key)
        end

        if session.current then
            Search.Forget(session.current.key)
        end
    end

    -- End the session and its picks, and close the UI app. One that another app
    -- holds runs again once that app closes, so it is followed until then
    if not UiApps.IsRunning(Util.APP) and UiApps.IsActive(Util.APP) then
        Nav.closedUnderAt = GetGameTimer()
    end

    Nav.session = nil
    NativeShop.Input.Stop(session)
    closeApp(reason)
    DestroySwatchTextureDict()
    NativeShop.Render.OnClosed()
    NativeShop.Picks.EndAll(session)
    NativeShop.Toast.ShowHeld()

    -- Tell the menu's owner and the session's opener
    if menu then
        NativeShop.Bridge.Emit(menu.owner, "close", {
            menu = menu.key,
            reason = reason or "script",
        })
    end

    if session.onClose then
        session.onClose(reason or "script", held == true)
    end
end

--- Closes the shop but keeps the stack and focus for Nav.Resume. Picks end with
--- nothing picked, so the shop resumes on the menu before the first picker.
function Nav.Hide()
    local session = Nav.session
    if not session or not session.current then return end

    local stack = session.stack
    local current = {
        key = session.current.key,
        focus = NativeShop.Render.GetFocusRef(),
        context = session.current.context,
        history = session.current.history,
    }
    local firstPick = session.picks and session.picks[1]
    if firstPick then
        current = stack[firstPick.depth]
        stack = { table.unpack(stack, 1, math.max(firstPick.depth - 1, 0)) }
    end

    Nav.hidden = current and {
        stack = stack,
        current = current,
        options = getOwnOptions(session),
    } or nil
    local hidden = Nav.hidden
    Nav.Close("hide")
    Nav.hidden = hidden
end

--- Opens a hidden session again where it was.
---@return boolean ok Whether the shop opens.
---@return string? reason "nothing hidden", "disabled", "busy", "the menu is gone"
--- or the interrupt that keeps the shop from opening.
function Nav.Resume()
    local hidden = Nav.hidden
    if not hidden then return false, "nothing hidden" end
    if NativeShop.Interrupts.IsDisabled() then return false, "disabled" end
    if Nav.IsOpen() or Nav.IsCatalogOpen() then return false, "busy" end

    if not State.GetMenu(hidden.current.key) then
        Nav.hidden = nil
        return false, "the menu is gone"
    end

    -- Rebuild the stack from the menus that still exist, then launch the shop
    local session = createSession(hidden.options)
    for _, entry in ipairs(hidden.stack) do
        if State.GetMenu(entry.key) then
            table.insert(session.stack, entry)
        end
    end

    Nav.ApplyMenuOptions(session, hidden.current.key)
    local blocked = getBlockedReason(session)
    if blocked then return false, blocked end

    session.pending = {
        key = hidden.current.key,
        focus = hidden.current.focus,
        context = hidden.current.context,
        history = hidden.current.history,
    }
    Nav.session = session
    Nav.hidden = nil
    Nav.Launch(session)
    return true
end

-- How often the close conditions (closeWhen) of the session's menus are checked
local CLOSE_CHECK_INTERVAL_MS <const> = 250

--- Notes that the player counts as active now, for the idle interrupt, where the
--- game's input timer can't tell: a busy menu and the game's keyboard.
function Nav.MarkActive()
    local session = Nav.session
    if session then
        session.activeAt = GetGameTimer()
    end
end

--- Checks the close conditions (closeWhen) of every menu in the session, on screen
--- or behind it, every CLOSE_CHECK_INTERVAL_MS.
---@param session table The session.
---@return any reason The reason a condition gave, nil when none did.
---@return any text What the player is told, nil for nothing.
local function checkCloseConditions(session)
    local now = GetGameTimer()
    if now - (session.closeCheckAt or 0) < CLOSE_CHECK_INTERVAL_MS then return nil end

    session.closeCheckAt = now
    local stack = session.stack
    local checked = nil
    for index = 1, #stack + 1 do
        local entry = stack[index] or session.current
        local menu = entry and State.GetMenu(entry.key)
        if menu and not (checked and checked[menu.key]) and type(menu.values.closeWhen) == "string" then
            checked = checked or {}
            checked[menu.key] = true
            local reason, text = NativeShop.Bridge.CheckCloseCondition(menu, entry.context)
            if Nav.session ~= session then return nil end
            if reason then return reason, text end
        end
    end

    return nil
end

--- Gets how long the player has gone without input, by the game's input timer,
--- which counts disabled controls too. It counts from when the shop opened or was
--- last busy at most.
---@param session table The session.
---@return integer idleMs
local function getIdleTime(session)
    return math.min(GetDisabledControlHowLongAgo(0), GetGameTimer() - session.activeAt)
end

--- Closes the shop when an interrupt starts and its closeOnInterrupt option is on,
--- the player has been idle too long, or a menu's close condition says so, and
--- tells the player why, except on a black screen. Called every frame by
--- render.lua.
---@param session table The session.
function Nav.CheckInterrupts(session)
    local reason, text
    local idleMs = session.options.idleMs
    if idleMs and getIdleTime(session) >= idleMs then
        reason = "idle"
    end

    if not reason and session.current and not session.requested then
        reason, text = checkCloseConditions(session)
        if Nav.session ~= session then return end
    end

    if not reason and closesOnInterrupt(session) then
        reason = NativeShop.Interrupts.Check(session.watch)
    end

    if not reason then return end

    Util.Trace(("The player was interrupted (%s). Closing the shop."):format(reason))
    Nav.Close(reason)
    if text ~= nil then
        NativeShop.Toast.Notify(text)
    elseif reason ~= "fade" then
        NativeShop.Interrupts.ShowReason(reason)
    end
end

--- Gets the key of the menu on screen.
---@return string? key Nil when no menu shows.
function Nav.GetCurrentKey()
    local session = Nav.session
    return session and session.current and session.current.key
end

--- Checks whether the menu on screen is the first one, so Back closes the shop (it
--- reads "Exit" there): nothing on the stack and no back target.
---@return boolean
function Nav.IsFirst()
    local session = Nav.session
    return not session or (#session.stack == 0 and getBackTarget(session) == nil)
end

--- Checks whether a menu is anywhere in the session (on screen, behind it, or about
--- to show).
---@param key string The menu's key.
---@return boolean
function Nav.IsUsing(key)
    local session = Nav.session
    if not session then return false end
    if session.current and session.current.key == key then return true end
    if session.pending and session.pending.key == key then return true end

    for _, entry in ipairs(session.stack) do
        if entry.key == key then return true end
    end

    return false
end

--- Prints what the shop is doing, to see why a menu stopped responding. The
--- /native_shop state command calls it.
function Nav.PrintState()
    local session = Nav.session
    local now = GetGameTimer()

    --- Formats how long ago a game time was.
    ---@param time integer? A game time.
    ---@return string
    local function since(time)
        return time and ("%d ms ago"):format(now - time) or "never"
    end

    local details = {
        { "App Running", tostring(UiApps.IsRunning(Util.APP)) },
        { "App Transitioning", tostring(UiApps.IsTransitioning(Util.APP)) },
        { "Session", session and "open" or "none" },
    }
    if session then
        local stack = {}
        for _, entry in ipairs(session.stack) do
            stack[#stack + 1] = entry.key
        end

        details[#details + 1] = { "Current Menu", tostring(Nav.GetCurrentKey()) }
        details[#details + 1] = {
            "Pending Menu",
            session.pending and session.pending.key or "none",
        }
        details[#details + 1] = {
            "Page Asked For",
            session.requested and since(session.requestedAt) or "no",
        }
        details[#details + 1] = { "Stack", #stack > 0 and table.concat(stack, " > ") or "empty" }
        details[#details + 1] = { "Launching", tostring(session.launching == true) }
    end

    local menus = 0
    local rows = 0
    for _, entry in pairs(NativeShop.Busy.list) do
        if entry.scope == "item" then
            rows = rows + 1
        else
            menus = menus + 1
        end
    end

    details[#details + 1] = { "Busy", ("%d menus, %d rows"):format(menus, rows) }
    details[#details + 1] = { "Keyboard", NativeShop.Keyboard.current and "up" or "none" }
    details[#details + 1] = { "List Menu", List.menu and List.menu.key or "none" }
    details[#details + 1] = { "List Rows", List.count }
    details[#details + 1] = {
        "Collection",
        ("%s (exists: %s)"):format(Util.ToHex(List.collection), tostring(Databinding.HasVirtualCollection(List.collection))),
    }
    details[#details + 1] = {
        "Row Window",
        List.window and ("start %d, range %d"):format(List.window.start, List.window.range) or "none",
    }
    details[#details + 1] = {
        "Row Requests",
        ("%d (last %s)"):format(List.requests, since(List.requestedAt)),
    }
    details[#details + 1] = { "Waiting For Rows", List.awaiting and since(List.awaiting) or "no" }
    details[#details + 1] = {
        "Focus",
        ("%d (%s)"):format(NativeShop.Render.focus or -1, tostring(List.GetFocusRef(NativeShop.Render.focus))),
    }
    details[#details + 1] = {
        "Loop",
        NativeShop.Render.IsRunning() and "running" or "stopped",
    }
    details[#details + 1] = {
        "Events Read",
        ("%d (last %s)"):format(Events.count, since(Events.readAt)),
    }
    Util.Log("The shop's state:", details)
end

-- The core's one command, /native_shop, with its subcommands and what each does
local SUBCOMMANDS <const> = {
    { name = "state", help = "Prints what the shop is doing right now", run = Nav.PrintState },
}

--- Prints every subcommand of /native_shop.
local function printCommands()
    local lines = {}
    for _, subcommand in ipairs(SUBCOMMANDS) do
        lines[#lines + 1] = ("/native_shop %s: %s"):format(subcommand.name, subcommand.help)
    end

    lines[#lines + 1] = "/native_shop help: Lists these commands"
    print(table.concat(lines, "\n"))
end

RegisterCommand("native_shop", function(_, words)
    for _, subcommand in ipairs(SUBCOMMANDS) do
        if words[1] == subcommand.name then
            subcommand.run()
            return
        end
    end

    printCommands()
end, false)

TriggerEvent("chat:addSuggestion", "/native_shop", "Native Suite's commands; help lists them")
for _, subcommand in ipairs(SUBCOMMANDS) do
    TriggerEvent("chat:addSuggestion", "/native_shop " .. subcommand.name, subcommand.help)
end
