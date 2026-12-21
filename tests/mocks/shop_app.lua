-- The shop_menu UI app native-shop runs in: launch and close, scene
-- transitions, its paged item collection and its UI event channel

local Hashes = require("mocks.hashes")

local ShopApp = {}

--- Installs the shop app's natives into the mock and shares context.post.
---@param Mock table The mock, from require("mocks").
---@param context table The state the mock's parts share.
function ShopApp.Install(Mock, context)
    local joaat = Hashes.Joaat
    local globals = context.globals
    local shopApp = {
        running = false,
        scene = nil,
        collection = nil,
        nextCollection = 7000,
        size = 0,
        interest = 0,
        queue = {},
        rows = {},
        focus = 0,
        transitions = {},
        launches = 0,
    }
    Mock.shopApp = shopApp

    --- Queues a UI event on the shop's channel.
    ---@param delay integer? Frames until it is due; 1 when nil.
    ---@param eventType integer The event type.
    ---@param intValue integer? The event's int value.
    ---@param hashValue integer? The event's hash value.
    ---@param datastore integer? The event's datastore value.
    local function post(delay, eventType, intValue, hashValue, datastore)
        table.insert(shopApp.queue, {
            due = Mock.frame + (delay or 1),
            event = eventType,
            intParam = intValue or 0,
            hash = hashValue or 0,
            datastore = datastore or 0,
        })
    end

    Mock.post = post

    --- Gets the signed hash of a name.
    ---@param name string
    ---@return integer
    local function hashOf(name)
        return joaat(name)
    end

    -- Scenes without an item list, which get no collection
    local NO_LIST = { CLOTHING_STAT_INFO_BOX = true, HORSE_STAT_INFO_BOX = true }

    --- Checks whether the app is still closing: Mock.shopApp.closeMs sets how long it
    --- takes after a close (none by default), like the game's close animation.
    ---@return boolean
    local function isClosing()
        return shopApp.closedAt ~= nil and Mock.time < shopApp.closedAt + (shopApp.closeMs or 0)
    end

    --- The app can't launch while it is still closing, nor while
    --- Mock.shopApp.launchResult is 1.
    globals.CanLaunchUiappByHashWithEntry = function()
        return not isClosing() and shopApp.launchResult ~= 1
    end

    --- The app starts running on the next tick; Mock.shopApp.launches counts the
    --- launches. Answers eUiLaunchResult: Mock.shopApp.launchResult when set (1
    --- blocked, 2 failed), which does not launch, and 1 while the app is still closing.
    globals.LaunchUiappWithEntry = function()
        if shopApp.launchResult then return shopApp.launchResult end
        if isClosing() then return 1 end

        shopApp.launches = shopApp.launches + 1
        shopApp.launching = Mock.frame + 1
        return 0
    end

    -- The shop's app launched by hash, as NativeLib.App.Launch does
    local SHOP_APP_HASH <const> = joaat("shop_menu") & 0xFFFFFFFF
    globals.LaunchUiappByHashWithEntry = function(app)
        if (app & 0xFFFFFFFF) == SHOP_APP_HASH then return globals.LaunchUiappWithEntry() end
        return 0
    end

    globals.IsUiappRunning = function()
        return shopApp.running and 1 or 0
    end

    --- Active while it runs, and while Mock.shopApp.takenOver holds it under another
    --- app.
    globals.IsUiappActiveByHash = function(app)
        if (app & 0xFFFFFFFF) ~= SHOP_APP_HASH then return false end
        return shopApp.running or shopApp.takenOver == true
    end

    globals.IsUiappTransitioningByHash = function()
        return 0
    end

    --- Closing the app drops its pending events.
    globals.CloseUiapp = function()
        if shopApp.running then
            shopApp.closedAt = Mock.time
        end

        shopApp.running = false
        shopApp.scene = nil
        shopApp.collection = nil
        shopApp.queue = {}
    end

    globals.CloseUiappImmediate = globals.CloseUiapp

    --- next_scene and prev_scene answer with the matching page event; any other name
    --- opens that scene, which announces a new collection unless the scene has no list.
    --- Mock.shopApp.refuse refuses that many transitions, and Mock.shopApp.dropPages
    --- accepts page turns without turning.
    -- The shop's code hands the transition over as a hash, so the names it hashed
    -- last are kept to turn a hash back into the name the tests expect
    local hashedNames = {}
    local hashName = globals.joaat
    globals.joaat = function(text)
        local hash = hashName(text)
        if type(text) == "string" then
            hashedNames[hash & 0xFFFFFFFF] = text
        end
        return hash
    end

    globals.RequestUiappTransitionByHash = function(_, name)
        if type(name) == "number" then
            name = hashedNames[name & 0xFFFFFFFF] or name
        end
        if (shopApp.refuse or 0) > 0 then
            shopApp.refuse = shopApp.refuse - 1
            return false
        end

        table.insert(shopApp.transitions, name)
        if shopApp.dropPages and (name == "next_scene" or name == "prev_scene") then return true end

        if name == "next_scene" then
            post(1, 0x8445624D, 0, 0x43699251)
        elseif name == "prev_scene" then
            post(1, 0x8445624D, 0, 0x89F1B2AC)
        else
            shopApp.scene = name
            shopApp.collection = nil
            shopApp.size = 0
            shopApp.rows = {}

            if not NO_LIST[name] then
                shopApp.nextCollection = shopApp.nextCollection + 1
                post(1, 0xF8D8E7EA, 0, shopApp.nextCollection)
                shopApp.pendingCollection = shopApp.nextCollection
            end
        end

        return true
    end

    --- Both the live collection and one announced but not yet sized exist.
    globals.VirtualCollectionExists = function(collectionId)
        return collectionId ~= nil and (collectionId == shopApp.collection or collectionId == shopApp.pendingCollection)
    end

    --- Sizing a collection makes it the live one.
    globals.VirtualCollectionSetSize = function(collectionId, size)
        shopApp.collection = collectionId
        shopApp.size = size
    end

    globals.VirtualCollectionSetInterestIndex = function(_, interestIndex)
        shopApp.interest = interestIndex

        -- The UI asks for a window around the interest, then focuses it, unless
        -- Mock.shopApp.mute has it ask for nothing
        if shopApp.size > 0 and not shopApp.mute then
            post(1, 0x15F05555, interestIndex - 4, 11)
            shopApp.focus = interestIndex
            post(2, hashOf("ITEM_FOCUSED"), interestIndex, 0)
        end
    end

    --- Clears the rows and answers with a reset event; Mock.resets counts the resets.
    globals.VirtualCollectionReset = function(collectionId)
        Mock.resets = (Mock.resets or 0) + 1
        shopApp.rows = {}
        post(1, 0xF9307213, 0, collectionId)
    end

    --- Raises an error when the collection is not the live one.
    globals.VirtualCollectionItemAdd = function(collectionId, rowIndex, templateHash, entryId)
        if collectionId ~= shopApp.collection then
            error("item add to the wrong collection")
        end

        shopApp.rows[rowIndex] = { hash = templateHash, entry = entryId }
    end

    local CHANNEL = joaat("generic_shop_ui_events")

    --- Gets the first queued UI event that is due.
    ---@return integer? index
    ---@return table? event
    local function due()
        for index, event in ipairs(shopApp.queue) do
            if event.due <= Mock.frame then return index, event end
        end
    end

    --- Only the shop's event channel has events.
    globals.EventsUiIsPending = function(channel)
        if channel ~= CHANNEL then return false end
        return due() ~= nil
    end

    globals.EventsUiPopMessage = function()
        local index = due()
        if index then
            table.remove(shopApp.queue, index)
        end
    end

    --- Copies the first due UI event into the buffer.
    context.nativeMocks[0x90237103F27F7937] = function(_, buffer) -- EVENTS_UI_PEEK_MESSAGE
        local _, event = due()
        if not event then return false end

        Mock.fillSlots(buffer, 0, { event.event, event.intParam, event.hash, event.datastore })
        return true
    end

    --- Finishes a pending launch: the app runs and opens its first page.
    context.frameStart[#context.frameStart + 1] = function()
        if shopApp.launching and Mock.frame >= shopApp.launching then
            shopApp.launching = nil
            shopApp.running = true
            post(1, 0x8445624D, 0, 0x43699251)
        end
    end

    context.post = post
end

return ShopApp
