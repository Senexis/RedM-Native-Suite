-- Generic mocks of the natives native-lib calls that the mock's own parts
-- don't mock: UI apps by hash, flow blocks and state machines by hash, and the
-- UI event channels of apps other than the shop's. A resource's tests install
-- them after requiring the mock:
--   local Mock = require("mocks")
--   require("mocks.lib").Install(Mock)
-- The shop's own mocks stay as they are: shop_menu keeps its app in
-- Mock.shopApp, and the generic_shop_ui_events channel stays the shop's

local Mocks = {}

--- Gets the unsigned hash of a name or hash.
---@param joaat function The mock's joaat.
---@param value string|integer
---@return integer
local function toHash(joaat, value)
    if type(value) == "string" then
        value = joaat(value)
    end
    return value & 0xFFFFFFFF
end

--- Installs the mocks into the mock's globals. Each mock's state is in Mock.apps,
--- Mock.flows, Mock.machines and Mock.uiChannels, by unsigned hash, so a test can
--- read and set it.
---@param Mock table The mock, from require("mocks").
function Mocks.Install(Mock)
    local globals = Mock.globals
    local joaat = Mock.joaat
    local SHOP_APP <const> = joaat("shop_menu") & 0xFFFFFFFF
    local SHOP_CHANNEL <const> = joaat("generic_shop_ui_events") & 0xFFFFFFFF

    -- UI apps: { running, active, launches, launchResult (1 blocked, 2 failed),
    -- closing (frames left), entry, transitions, takenOver (not running but still
    -- active, as under another app) } by hash
    Mock.apps = {}

    --- Gets an app's state, adding it.
    ---@param app string|integer
    ---@return table
    function Mock.GetApp(app)
        local hash = toHash(joaat, app)
        Mock.apps[hash] = Mock.apps[hash] or {
            running = false,
            active = false,
            launches = 0,
            closing = 0,
            transitions = {},
        }
        return Mock.apps[hash]
    end

    local shopCanLaunch = globals.CanLaunchUiappByHashWithEntry
    local shopRunning = globals.IsUiappRunningByHash
    local shopActive = globals.IsUiappActiveByHash
    local shopClose = globals.CloseUiappByHash
    local shopTransition = globals.RequestUiappTransitionByHash

    --- Checks whether an app can launch: not while it is closing or
    --- Mock.GetApp(app).launchResult is 1 (blocked).
    local function canLaunch(app)
        local state = Mock.GetApp(app)
        return state.closing <= 0 and state.launchResult ~= 1
    end

    --- Launches an app, answering eUiLaunchResult.
    local function launch(app, entry)
        local state = Mock.GetApp(app)
        if state.launchResult then return state.launchResult end
        if state.closing > 0 then return 1 end

        state.launches = state.launches + 1
        state.running = true
        state.active = true
        state.entry = entry and toHash(joaat, entry) or nil
        return 0
    end

    globals.CanLaunchUiappByHash = function(app)
        return canLaunch(app)
    end

    globals.CanLaunchUiappByHashWithEntry = function(app, entry)
        if toHash(joaat, app) == SHOP_APP and shopCanLaunch then
            return shopCanLaunch(app, entry)
        end
        return canLaunch(app)
    end

    globals.LaunchUiappByHash = function(app)
        return launch(app)
    end

    local catalogLaunch = globals.LaunchUiappByHashWithEntry
    globals.LaunchUiappByHashWithEntry = function(app, entry)
        if catalogLaunch and toHash(joaat, app) ~= SHOP_APP and Mock.apps[toHash(joaat, app)] == nil then
            return catalogLaunch(app, entry)
        end
        return launch(app, entry)
    end

    globals.IsUiappRunningByHash = function(app)
        local state = Mock.apps[toHash(joaat, app)]
        if not state and shopRunning then return shopRunning(app) end
        return state ~= nil and state.running
    end

    -- Whether any app runs or is active, which a test can't tell apart from the
    -- game's own apps: it counts the apps this mock tracks
    globals.IsAnyUiappRunning = function()
        for _, state in pairs(Mock.apps) do
            if state.running then return true end
        end

        return false
    end

    globals.IsAnyUiappActive = function()
        for _, state in pairs(Mock.apps) do
            if state.running and state.active then return true end
        end

        return false
    end

    -- The page an app is on, Mock.GetApp(app).activity (a hash, 0 by default)
    globals.GetUiappCurrentActivityByHash = function(app)
        local state = Mock.apps[toHash(joaat, app)]
        return state and state.activity or 0
    end

    globals.IsUiappActiveByHash = function(app)
        local state = Mock.apps[toHash(joaat, app)]
        if not state and shopActive then return shopActive(app) end
        if state ~= nil and state.takenOver then return true end
        return state ~= nil and state.running and state.active
    end

    --- Closes an app; it can't launch again for closeFrames ticks
    --- (Mock.GetApp(app).closeFrames, 0 by default).
    local function close(app)
        local state = Mock.apps[toHash(joaat, app)]
        if not state then
            if shopClose then return shopClose(app) end
            return
        end

        if state.running then
            state.closing = state.closeFrames or 0
        end

        state.running = false
        state.active = false
    end

    globals.CloseUiappByHash = close
    globals.CloseUiappByHashImmediate = function(app)
        local state = Mock.apps[toHash(joaat, app)]
        if state then
            state.running = false
            state.active = false
            return
        end

        close(app)
    end

    globals.RequestUiappTransitionByHash = function(app, transition)
        local state = Mock.apps[toHash(joaat, app)]
        if not state and shopTransition then return shopTransition(app, transition) end
        if not state or not state.running then return false end

        -- Mock.GetApp(app).refuse refuses that many transitions
        if (state.refuse or 0) > 0 then
            state.refuse = state.refuse - 1
            return false
        end

        state.transitions[#state.transitions + 1] = toHash(joaat, transition)
        return true
    end

    -- The by-name twins NativeLib.Natives.UiApps calls for running, closing and
    -- launching at an entry. Each answers as its by-hash native does, read when it
    -- is called, so a mock that replaces the by-hash one still counts; an app this
    -- mock doesn't track goes to the by-name mock installed before it, if any
    local shopRunningByName = globals.IsUiappRunning
    local shopCloseByName = globals.CloseUiapp
    local shopCloseImmediateByName = globals.CloseUiappImmediate
    local shopLaunchByName = globals.LaunchUiappWithEntry

    globals.IsUiappRunning = function(app)
        local hash = toHash(joaat, app)
        if Mock.apps[hash] == nil and shopRunningByName then return shopRunningByName(app) end
        return globals.IsUiappRunningByHash(hash)
    end

    globals.CloseUiapp = function(app)
        if Mock.apps[toHash(joaat, app)] == nil and shopCloseByName then
            return shopCloseByName(app)
        end
        return globals.CloseUiappByHash(joaat(app))
    end

    globals.CloseUiappImmediate = function(app)
        if Mock.apps[toHash(joaat, app)] == nil and shopCloseImmediateByName then
            return shopCloseImmediateByName(app)
        end
        return globals.CloseUiappByHashImmediate(joaat(app))
    end

    globals.LaunchUiappWithEntry = function(app, entry)
        if Mock.apps[toHash(joaat, app)] == nil and shopLaunchByName then
            return shopLaunchByName(app, entry)
        end
        return globals.LaunchUiappByHashWithEntry(joaat(app), joaat(entry))
    end

    -- Flow blocks, by the hash they were requested with: { requested, loaded, entered
    -- (entry hash), released }; Mock.flowLoadFrames ticks until a requested block
    -- loads (0 by default)
    Mock.flows = {}
    Mock.flowLoadFrames = 0
    local blockNames = {}
    local nextBlock = 500

    globals.UiflowblockRequest = function(name)
        local hash = toHash(joaat, name)
        local flow = Mock.flows[hash]
        if not flow then
            nextBlock = nextBlock + 1
            flow = { handle = nextBlock, loadsIn = Mock.flowLoadFrames }
            Mock.flows[hash] = flow
            blockNames[nextBlock] = hash
        end

        flow.requested = true
        flow.released = false
        return flow.handle
    end

    globals.UiflowblockIsLoaded = function(block)
        local flow = Mock.flows[blockNames[block]]
        return flow ~= nil and flow.loadsIn <= 0
    end

    globals.UiflowblockEnter = function(block, entry)
        local flow = Mock.flows[blockNames[block]]
        if not flow or flow.loadsIn > 0 then return false end

        flow.entered = toHash(joaat, entry)
        return true
    end

    -- State machines: { block, transitions, exited, busyFrames, exitFrames } by hash;
    -- a machine refuses transitions while busyFrames > 0 and reads as exiting while
    -- exitFrames > 0
    Mock.machines = {}

    globals.UiStateMachineCreate = function(machine, block)
        local hash = toHash(joaat, machine)
        if Mock.machines[hash] then return false end

        Mock.machines[hash] = { block = block, transitions = {}, busyFrames = 0 }
        return true
    end

    globals.UiStateMachineExists = function(machine)
        return Mock.machines[toHash(joaat, machine)] ~= nil
    end

    globals.UiStateMachineDestroy = function(machine)
        Mock.machines[toHash(joaat, machine)] = nil
    end

    globals.UiStateMachineCanRequestTransition = function(machine)
        local state = Mock.machines[toHash(joaat, machine)]
        return state ~= nil and state.busyFrames <= 0
    end

    globals.UiStateMachineRequestTransition = function(machine, transition)
        local state = Mock.machines[toHash(joaat, machine)]
        if state then
            state.transitions[#state.transitions + 1] = toHash(joaat, transition)
        end
    end

    globals.UiStateMachineRequestExit = function(machine)
        local state = Mock.machines[toHash(joaat, machine)]
        if state then
            state.exited = true
        end
    end

    --- Answers 1 while a machine is still exiting, as the game's scripts take
    --- _UI_STATE_MACHINE_IS_EXITED.
    globals.UiStateMachineIsExited = function(machine)
        local state = Mock.machines[toHash(joaat, machine)]
        return (state and (state.exitFrames or 0) > 0) and 1 or 0
    end

    -- UI event channels other than the shop's: a list of { event, intParam, hash,
    -- datastore } by channel hash; Mock.PostUiEvent adds one
    Mock.uiChannels = {}

    --- Posts a UI event to a channel.
    ---@param channel string|integer
    ---@param event table { event, intParam, hash, datastore }; event and hash may be
    --- names.
    function Mock.PostUiEvent(channel, event)
        local hash = toHash(joaat, channel)
        Mock.uiChannels[hash] = Mock.uiChannels[hash] or {}
        table.insert(Mock.uiChannels[hash], {
            event = toHash(joaat, event.event),
            intParam = event.intParam or 0,
            hash = toHash(joaat, event.hash or 0),
            datastore = event.datastore or 0,
        })
    end

    local shopPending = globals.EventsUiIsPending
    local shopPop = globals.EventsUiPopMessage
    globals.EventsUiIsPending = function(channel)
        local hash = toHash(joaat, channel)
        if hash == SHOP_CHANNEL then return shopPending(channel) end
        return Mock.uiChannels[hash] ~= nil and #Mock.uiChannels[hash] > 0
    end

    globals.EventsUiPopMessage = function(channel)
        local hash = toHash(joaat, channel)
        if hash == SHOP_CHANNEL then return shopPop(channel) end
        if Mock.uiChannels[hash] then
            table.remove(Mock.uiChannels[hash], 1)
        end
    end

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash == 0xF320A77DD5F781DF then -- _UIFLOWBLOCK_RELEASE
            local flow = Mock.flows[blockNames[(...)]]
            if flow then
                flow.released = true
                flow.requested = false
                return
            end
        end

        if nativeHash == 0x90237103F27F7937 then -- EVENTS_UI_PEEK_MESSAGE
            local channel, buffer = ...
            local list = Mock.uiChannels[toHash(joaat, channel)]
            if toHash(joaat, channel) ~= SHOP_CHANNEL then
                local event = list and list[1]
                if not event then return false end

                Mock.fillSlots(buffer, 0, {
                    event.event,
                    event.intParam,
                    event.hash,
                    event.datastore,
                })
                return true
            end
        end

        return invoke(nativeHash, ...)
    end

    -- The client's json, enough for strings, numbers and booleans
    globals.json = globals.json or {
        encode = function(value)
            if type(value) == "string" then return ("%q"):format(value) end
            return tostring(value)
        end,
        decode = function(text)
            if text == "true" or text == "false" then return text == "true" end
            if text:sub(1, 1) == '"' then return (load("return " .. text, "json", "t", {}))() end
            return tonumber(text)
        end,
    }

    -- The peds around the player (ped 1, at the origin facing north), for
    -- example-emotes' Peds: Mock.peds[handle] = { coords = vector3, human, player,
    -- dead }; Mock.lockedOn is the ped the player is locked on to; Mock.lookAts and
    -- Mock.speech record what peds were told to do
    Mock.peds = {}
    Mock.lockedOn = nil
    Mock.lookAts = {}
    Mock.speech = {}
    Mock.turns = {}
    Mock.leaves = {}
    Mock.keepTasks = {}
    Mock.fights = {}
    Mock.weaponsSet = {}
    Mock.weaponsRemoved = {}
    local vector3 = globals.vector3
    local coords = globals.GetEntityCoords

    globals.GetGamePool = function(pool)
        local handles = {}
        if pool == "CPed" then
            handles[1] = 1
            for handle in pairs(Mock.peds) do
                handles[#handles + 1] = handle
            end
        end

        return handles
    end

    globals.GetEntityCoords = function(entity, ...)
        local ped = Mock.peds[entity]
        if ped then return ped.coords end
        if entity == 1 then return vector3(0.0, 0.0, 0.0) end
        return coords(entity, ...)
    end

    globals.GetEntityForwardVector = function()
        return vector3(0.0, 1.0, 0.0)
    end

    globals.IsEntityAPed = function(entity)
        return entity == 1 or Mock.peds[entity] ~= nil
    end

    globals.IsPedHuman = function(ped)
        return ped == 1 or (Mock.peds[ped] ~= nil and Mock.peds[ped].human ~= false)
    end

    globals.IsPedAPlayer = function(ped)
        return ped == 1 or (Mock.peds[ped] ~= nil and Mock.peds[ped].player == true)
    end

    globals.IsPedDeadOrDying = function(ped)
        return Mock.peds[ped] ~= nil and Mock.peds[ped].dead == true
    end

    globals.GetPlayerInteractionTargetEntity = function()
        return Mock.lockedOn ~= nil, Mock.lockedOn or 0
    end

    globals.GetPlayerTargetEntity = function()
        return false, 0
    end

    globals.TaskLookAtEntity = function(ped, target, durationMs)
        Mock.lookAts[#Mock.lookAts + 1] = { ped = ped, target = target, durationMs = durationMs }
    end

    globals.TaskTurnPedToFaceEntity = function(ped, target)
        Mock.turns[#Mock.turns + 1] = { ped = ped, target = target }
    end

    globals.TaskSmartFleePed = function(ped, from, distance, durationMs, _, speed)
        Mock.leaves[#Mock.leaves + 1] = {
            ped = ped,
            from = from,
            distance = distance,
            durationMs = durationMs,
            speed = speed,
        }
    end

    globals.SetPedKeepTask = function(ped, keep)
        Mock.keepTasks[ped] = keep
    end

    -- Mock.peds[handle].mission: a resource's ped, not the world's
    globals.IsEntityAMissionEntity = function(entity)
        return Mock.peds[entity] ~= nil and Mock.peds[entity].mission == true
    end

    local setCurrentPedWeapon = globals.SetCurrentPedWeapon
    globals.SetCurrentPedWeapon = function(ped, weapon, ...)
        Mock.weaponsSet[ped] = weapon
        if setCurrentPedWeapon then return setCurrentPedWeapon(ped, weapon, ...) end
    end

    globals.SetPedCombatAttributes = function() end

    globals.RemoveAllPedWeapons = function(ped)
        Mock.weaponsRemoved[ped] = true
    end

    globals.TaskCombatPed = function(ped, target)
        Mock.fights[#Mock.fights + 1] = { ped = ped, target = target }
    end

    -- Mock.armed: whether the player holds a gun
    globals.IsPedArmed = function(ped)
        return ped == 1 and Mock.armed == true
    end

    -- PLAY_PED_AMBIENT_SPEECH_NATIVE: records { ped, buffer } with the params' blob;
    -- Mock.canSay, when set, says whether the voice has the line (given the speech
    -- record)
    local invokeSpeech = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash == 0x8E04FEDD28D42462 then
            local ped, buffer = ...
            local said = {
                ped = ped,
                buffer = buffer,
            }
            Mock.speech[#Mock.speech + 1] = said
            if Mock.canSay and not Mock.canSay(said) then return 0 end
            return 1
        end

        return invokeSpeech(nativeHash, ...)
    end

    -- The feed's toasts, for NativeLib.Feed: Mock.toasts lists each one posted, { id,
    -- title, text, app, entry, channel, hash, int, iconDict, iconTexture, iconColor }
    -- with names as unsigned hashes; Mock.removedToasts lists the ids taken off the
    -- feed
    Mock.toasts = {}
    Mock.removedToasts = {}

    --- Reads a struct of 8-byte slots as the feed natives get it.
    ---@param buffer table The DataView's blob.
    ---@param count integer The number of slots.
    ---@return integer[] values
    local function readSlots(buffer, count)
        local view = Mock.DataView.Wrap(buffer)
        local values = {}
        for index = 1, count do
            values[index] = view:GetInt64((index - 1) * 8)
        end

        return values
    end

    local invokeFeed = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash == 0x26E87218390E6729 then -- _UI_FEED_POST_SAMPLE_TOAST
            invokeFeed(nativeHash, ...)

            local data, display = ...
            local slots = readSlots(data, 13)
            local shows = readSlots(display, 8)
            local toast = {
                id = #Mock.toasts + 1,
                title = Mock.varText[shows[2]],
                text = Mock.varText[shows[3]],
                app = slots[5] & 0xFFFFFFFF,
                entry = slots[6] & 0xFFFFFFFF,
                interactionText = Mock.varText[slots[7]],
                channel = slots[10] & 0xFFFFFFFF,
                hash = slots[12] & 0xFFFFFFFF,
                int = slots[13],
                iconDict = shows[5] & 0xFFFFFFFF,
                iconTexture = shows[6] & 0xFFFFFFFF,
                iconColor = shows[7] & 0xFFFFFFFF,
            }

            Mock.toasts[toast.id] = toast
            return toast.id
        end

        return invokeFeed(nativeHash, ...)
    end

    globals.UiFeedGetMessageState = function()
        return 0
    end

    globals.UiFeedClearHelpTextFeed = function(id)
        Mock.removedToasts[#Mock.removedToasts + 1] = id
    end

    globals.UiStickyFeedClearMessage = function() end

    -- Each tick counts down the closing apps and loading blocks
    local tick = Mock.tick
    Mock.tick = function(...)
        for _, state in pairs(Mock.apps) do
            if state.closing > 0 then
                state.closing = state.closing - 1
            end
        end

        for _, flow in pairs(Mock.flows) do
            if flow.loadsIn > 0 then
                flow.loadsIn = flow.loadsIn - 1
            end
        end

        for _, machine in pairs(Mock.machines) do
            if machine.busyFrames > 0 then
                machine.busyFrames = machine.busyFrames - 1
            end

            if (machine.exitFrames or 0) > 0 then
                machine.exitFrames = machine.exitFrames - 1
            end
        end

        return tick(...)
    end
end

return Mocks
