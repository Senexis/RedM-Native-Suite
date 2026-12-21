-- The game's natives the resources call: Citizen.InvokeNative with mocks by
-- hash, the item database, the player's ped, controls and prompts, sounds,
-- streamed textures, render targets, clocks and vectors

local Hashes = require("mocks.hashes")

local Natives = {}

--- Installs the natives into the mock's globals.
---@param Mock table The mock, from require("mocks").
---@param context table The state the mock's parts share.
function Natives.Install(Mock, context)
    local joaat = Hashes.Joaat
    local u32 = Hashes.U32
    local globals = context.globals

    -- Texture dictionaries the shop asked for, those that never load, and those that
    -- do not exist
    Mock.requestedDicts = {}
    Mock.missingDicts = {}
    Mock.unknownDicts = {}

    -- The game's units settings the format natives read: true is metric, or the
    -- 24-hour clock
    Mock.metric = {}

    -- When the player last gave input, for the game's input timer
    Mock.inputAt = 0

    -- The HUD contexts enabled, by unsigned hash
    Mock.hudContexts = {}

    --- Records a HUD context as enabled in Mock.hudContexts.
    globals.EnableHudContext = function(hudContext)
        Mock.hudContexts[u32(hudContext)] = true
    end

    --- Records a HUD context as disabled in Mock.hudContexts.
    globals.DisableHudContext = function(hudContext)
        Mock.hudContexts[u32(hudContext)] = nil
    end

    -- The player's item interaction: what started it (unsigned item and state
    -- hashes), whether it runs (a test sets it) and how it was cleared
    Mock.itemInteraction = { running = false, started = nil, cleared = nil }

    --- Records the interaction started in Mock.itemInteraction.
    globals.StartTaskItemInteraction = function(_, item, state)
        Mock.itemInteraction.started = { item = u32(item), state = u32(state) }
    end

    globals.IsPedRunningTaskItemInteraction = function()
        return Mock.itemInteraction.running
    end

    -- The natives that clear the player's tasks, and how each is recorded
    for name, how in pairs({
        ClearPedTasks = "tasks",
        ClearPedSecondaryTask = "secondary",
        ClearPedTasksImmediately = "immediately",
    }) do
        globals[name] = function()
            Mock.itemInteraction.cleared = how
            Mock.itemInteraction.running = false
        end
    end

    --- Stands in for natives whose result the core does not use.
    ---@return integer
    local function noop()
        return 0
    end

    -- The game's item catalogue: Mock.catalogue[name] = { label, description, dict,
    -- texture, kind, effects = { { type = "EFFECT_HEALTH", value = 3, duration = 2 }
    -- }, weapon = { [type hash] = value }, tags = { tag hash }, listTags = { tag hash
    -- }, costs = { COST_SHOP_DEFAULT = { { "CURRENCY_CASH", 125 } } }, textures = { {
    -- texture, dict, kind } } (after the one of dict/texture/kind), labels = { { text,
    -- "LABEL_TYPE_BRAND" } }, localisations = { LABEL_TYPE_CATALOGUEDESC = { text } },
    -- category = "CI_CATEGORY_..." }. Strings the catalogue points to live in
    -- Mock.stringPointers[pointer]
    Mock.catalogue = {}
    Mock.stringPointers = {}
    Mock.launchString = nil
    Mock.effectInfos = {}

    --- Gets the catalogue entry whose name has this hash.
    ---@param hash integer
    ---@return table?
    local function catalogueEntry(hash)
        for name, item in pairs(Mock.catalogue) do
            if u32(joaat(name)) == u32(hash) then return item end
        end
    end

    local nextString = 1000

    --- Stores a string in Mock.stringPointers under a new fake pointer.
    ---@param text string
    ---@return integer pointer
    local function cstring(text)
        nextString = nextString + 8
        local pointer = nextString
        Mock.stringPointers[pointer] = text
        return pointer
    end

    -- Natives the core calls through Citizen.InvokeNative, by hash. Buffers are blobs
    -- laid out as the game's structs, in 8-byte slots with the value in the low 4
    -- bytes
    local NATIVE = {
        --- A text entry filled with a number; the game's CASH_STRING shows cents as
        --- "$1.25", or "25¢" below a dollar.
        [0xFA925AC00EB830B9] = function(flags, key, number) -- MISC::VAR_STRING
            if flags ~= 2 or key ~= "CASH_STRING" then return 0 end
            if number < 100 then return ("%d¢"):format(number) end
            return ("$%d.%02d"):format(number // 100, number % 100)
        end,
        --- The game's units settings, from Mock.metric (all imperial and the 12-hour clock
        --- until a test sets them).
        [0x4FB556ACEFA93098] = function() -- SHOULD_USE_METRIC_MEASUREMENTS
            return Mock.metric.measurements and 1 or 0
        end,
        [0xFF4AAF3275BAAB4F] = function() -- _SHOULD_USE_METRIC_TEMPERATURE
            return Mock.metric.temperature and 1 or 0
        end,
        [0x8F24157FEDB85EA2] = function() -- _SHOULD_USE_METRIC_WEIGHT
            return Mock.metric.weight and 1 or 0
        end,
        [0x0177CF20345F44DD] = function() -- _SHOULD_USE_24_HOUR_CLOCK
            return Mock.metric.clock and 1 or 0
        end,

        --- Fills the label, description and texture of a catalogue item.
        [0xB86F7CC2DC67AC60] = function(itemHash, buffer) -- _ITEMDATABASE_FILLOUT_UI_DATA
            local item = catalogueEntry(itemHash)
            if not item then return false end

            --- Adds text as the text CAT_<text>.
            ---@param text string?
            ---@return integer hash The text's hash, or 0 when there is no text.
            local function catalogueText(text)
                if not text then return 0 end

                globals.AddTextEntry("CAT_" .. text, text)
                return joaat("CAT_" .. text)
            end

            local textures = {}
            if item.texture then
                textures[1] = { item.texture, item.dict, item.kind or "INVENTORY" }
            end

            for _, texture in ipairs(item.textures or {}) do
                textures[#textures + 1] = texture
            end

            -- The label and description, then 24-byte texture entries from offset 24 and
            -- 16-byte label entries from offset 152
            local view = Mock.DataView.Wrap(buffer)
            Mock.fillSlots(buffer, 0, {
                catalogueText(item.label),
                catalogueText(item.description),
            })
            for textureIndex = 1, math.min(#textures, 5) do
                local texture = textures[textureIndex]
                local position = 24 + (textureIndex - 1) * 24
                view:SetInt64(position, cstring(texture[1]))
                view:SetInt64(position + 8, texture[2] and cstring(texture[2]) or 0)
                Mock.fillSlots(buffer, position + 16, { joaat(texture[3]) })
            end

            for labelIndex = 1, math.min(#(item.labels or {}), 8) do
                local label = item.labels[labelIndex]
                Mock.fillSlots(buffer, 152 + (labelIndex - 1) * 16, {
                    catalogueText(label[1]),
                    joaat(label[2]),
                })
            end

            return true
        end,
        --- Fills the item info of a catalogue item: its category at offset 8.
        [0xFE90ABBCBFDC13B2] = function(itemHash, buffer) -- ITEMDATABASE_FILLOUT_ITEM_INFO
            local item = catalogueEntry(itemHash)
            if not item then return false end

            Mock.fillSlots(buffer, 0, { itemHash, item.category and joaat(item.category) or 0 })
            return true
        end,
        --- Fills the effect ids of a catalogue item: its effects, then its weapon stats.
        [0x9379BE60DC55BBE6] = function(itemHash, buffer) -- _ITEMDATABASE_FILLOUT_ITEM_EFFECT_IDS
            local item = catalogueEntry(itemHash)
            if not item then return false end

            local effects = {}
            for _, effect in ipairs(item.effects or {}) do
                effects[#effects + 1] = {
                    type = joaat(effect.type),
                    value = effect.value,
                    duration = effect.duration and joaat("EFFECT_DURATION_CATEGORY_" .. effect.duration) or 0,
                }
            end

            for statType, value in pairs(item.weapon or {}) do
                effects[#effects + 1] = { type = statType, value = value, duration = 0 }
            end

            local slots = { #effects, 20 }
            for _, effect in ipairs(effects) do
                Mock.effectInfos[#Mock.effectInfos + 1] = effect
                slots[#slots + 1] = #Mock.effectInfos
            end

            Mock.fillSlots(buffer, 0, slots)
            return true
        end,
        --- Fills the type, value and duration of an effect id.
        [0xCF2D360D27FD1ABF] = function(effectId, buffer) -- ITEMDATABASE_FILLOUT_ITEM_EFFECT_ID_INFO
            local effect = Mock.effectInfos[effectId]
            if not effect then return false end

            -- The id, type and value, three empty slots, then the duration
            Mock.fillSlots(buffer, 0, {
                effectId,
                effect.type,
                effect.value,
                0,
                0,
                0,
                effect.duration,
            })
            return true
        end,
        --- Fills the list tags of a catalogue item and returns their count.
        [0x5A11D6EEA17165B0] = function(itemHash, buffer) -- _ITEMDATABASE_FILLOUT_TAG_DATA
            local item = catalogueEntry(itemHash)
            local tags = item and item.listTags or {}
            -- The capacity, then a 16-byte entry a tag
            Mock.fillSlots(buffer, 0, { 20 })
            for index, tag in ipairs(tags) do
                Mock.fillSlots(buffer, 8 + (index - 1) * 16, { tag, 0 })
            end

            return true, #tags
        end,
        --- How many entries one of a catalogue item's acquire costs has.
        [0xDEE7B3C76ED664BE] = function(itemHash, cost) -- _ITEMDATABASE_GET_ACQUIRE_COSTS_COUNT_FROM_COST_TYPE
            for costName, entries in pairs((catalogueEntry(itemHash) or {}).costs or {}) do
                if u32(joaat(costName)) == u32(cost) then return #entries end
            end

            return 0
        end,
        --- Fills one entry of a catalogue item's acquire cost: its currency and amount.
        [0xAD73B614DF26CF8A] = function(itemHash, cost, costIndex, buffer) -- _ITEMDATABASE_FILLOUT_ITEM
            local item = catalogueEntry(itemHash)
            for costName, entries in pairs(item and item.costs or {}) do
                local costEntry = u32(joaat(costName)) == u32(cost) and entries[costIndex + 1]
                if costEntry then
                    Mock.fillSlots(buffer, 0, { joaat(costEntry[1]), costEntry[2] })
                    return true
                end
            end

            return false
        end,
        --- Stores the string behind a pointer as the launch string.
        [0xDFFC15AA63D04AAB] = function(stringPointer)
            Mock.launchString = Mock.stringPointers[stringPointer]
        end,
        --- Returns the launch string.
        [0xC59AB6A04333C502] = function()
            return Mock.launchString
        end,
        --- Copies a game event's fields from Mock.gameEvents into the buffer, in 8-byte
        --- slots.
        [0x57EC5FA4D4D6AFCA] = function(group, index, buffer, size) -- GET_EVENT_DATA
            local event = group == 0 and Mock.gameEvents[index + 1]
            if not event or size ~= #event.data then return false end

            Mock.fillSlots(buffer, 0, event.data)
            return true
        end,
    }

    local nativeMocks = context.nativeMocks
    for hash, mock in pairs(NATIVE) do
        nativeMocks[hash] = mock
    end

    --- Runs the mock for the hash from context.nativeMocks; any other call is
    --- recorded in Mock.natives and returns 0.
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local mock = nativeMocks[nativeHash]
        if mock then return mock(...) end

        Mock.natives = Mock.natives or {}
        Mock.natives[#Mock.natives + 1] = { hash = nativeHash, args = { ... } }
        return 0
    end

    globals.Citizen.PointerValueIntInitialized = function(value)
        return value
    end

    globals.Citizen.ResultAsInteger = function()
        return nil
    end

    globals.Citizen.ReturnResultAnyway = function()
        return nil
    end

    globals.Citizen.ResultAsLong = function()
        return 0
    end

    globals.Citizen.ResultAsFloat = function()
        return 0.0
    end

    for _, nativeName in ipairs({
        "TextBlockRequest",
        "TextBlockDelete",
        "DestroySwatchTextureDict",
        "DisableControlAction",
        "SetControlContext",
        "UiPromptEnablePromptTypeThisFrame",
        "LoadCameraDataDict",
        "UnloadCameraDataDict",
        "ChangePedStamina",
        "EnableAttributeCoreOverpower",
        "EnableAttributeOverpower",
        "EquipMetaPedOutfitPreset",
        "IsAttributeCoreOverpowered",
        "IsThisModelAHorse",
        "SetAttributeCoreValue",
        "SetGuarmaWorldhorizonActive",
        "SetMinimapZone",
        "SetPedCanBeIncapacitated",
        "SetPedCanBeLassoed",
        "SetPedDrunkness",
        "SetPedOntoMount",
        "SetRandomOutfitVariation",
        "SetWeaponDamage",
        "SetWeaponDirt",
        "SetWeaponSoot",
        "SetWorldWaterType",
    }) do
        globals[nativeName] = noop
    end

    -- The player is never using an item (the catalog book's own test mocks it)
    globals.IsPedRunningInspectionTask = function()
        return false
    end

    globals.GetItemInteractionState = function()
        return 0
    end

    globals.CreateSwatchTextureDict = function()
        return 1
    end

    globals.TextBlockIsLoaded = function()
        return 1
    end

    globals.UiflowblockRequest = function()
        return 7
    end

    globals.UiflowblockIsLoaded = function()
        return 1
    end

    --- Records the entry in Mock.cardEntry.
    globals.UiflowblockEnter = function(_, entryName)
        Mock.cardEntry = entryName
        return true
    end

    -- State machines that exist, by unsigned hash
    Mock.stateMachines = {}

    --- Creates a state machine; false when it already exists.
    globals.UiStateMachineCreate = function(machine)
        local hash = u32(type(machine) == "string" and joaat(machine) or machine)
        if Mock.stateMachines[hash] then return false end

        Mock.stateMachines[hash] = true
        return true
    end

    globals.UiStateMachineDestroy = function(machine)
        Mock.stateMachines[u32(type(machine) == "string" and joaat(machine) or machine)] = nil
    end

    globals.UiStateMachineExists = function(machine)
        return Mock.stateMachines[u32(type(machine) == "string" and joaat(machine) or machine)] == true
    end

    globals.PlayerPedId = function()
        return 1
    end

    globals.PlayerId = function()
        return 0
    end

    globals.GetPlayerName = function()
        return "Sim Player"
    end

    -- The player's state: Mock.ped holds the flags the checks read (dead, combat,
    -- mounted, swimming, falling, ragdoll, scenario, horse, spectating), the
    -- scenario's type (scenarioType) and the ransack point in use (looting), and
    -- Mock.faded a black screen
    Mock.ped = {}
    Mock.faded = false

    for nativeName, flag in pairs({
        IsEntityDead = "dead",
        IsPedOnMount = "mounted",
        IsPedInAnyVehicle = "vehicle",
        IsPedSwimming = "swimming",
        IsPedFalling = "falling",
        IsPedRagdoll = "ragdoll",
        IsPedUsingAnyScenario = "scenario",
        IsPedInCombat = "combat",
        IsAnimalInteractionRunning = "horse",
        NetworkIsInSpectatorMode = "spectating",
    }) do
        globals[nativeName] = function()
            return Mock.ped[flag] == true
        end
    end

    -- The game's AI event queue (group 0) this frame, as { hash, data } with data the
    -- event's fields. Mock.RaiseGameEvent adds one, and each tick ends by emptying it,
    -- as an event only lasts a frame
    Mock.gameEvents = {}

    --- Raises a game event for the next tick.
    ---@param name string The event's name, such as "EVENT_ENTITY_DAMAGED".
    ---@param data integer[] The event's fields.
    function Mock.RaiseGameEvent(name, data)
        Mock.gameEvents[#Mock.gameEvents + 1] = { hash = joaat(name), data = data }
    end

    globals.GetNumberOfEvents = function(group)
        return group == 0 and #Mock.gameEvents or 0
    end

    globals.GetEventAtIndex = function(group, index)
        local event = group == 0 and Mock.gameEvents[index + 1]
        return event and event.hash or 0
    end

    globals.CountPedsInCombatWithTargetWithinRadius = function()
        return Mock.ped.combat and 1 or 0
    end

    globals.GetRansackScenarioPointPedIsUsing = function()
        return Mock.ped.looting and 1 or 0
    end

    globals.GetScenarioPointTypePedIsUsing = function()
        return Mock.ped.scenarioType or 0
    end

    globals.GetEntityCoords = function()
        return { x = 0.0, y = 0.0, z = 0.0 }
    end

    -- How fast the player moves, in m/s (Mock.ped.speed)
    globals.GetEntitySpeed = function()
        return Mock.ped.speed or 0.0
    end

    globals.IsScreenFadedOut = function()
        return Mock.faded
    end

    globals.IsScreenFadingOut = function()
        return false
    end

    globals.GetEntityHealth = function()
        return 200
    end

    globals.ItemdatabaseIsKeyValid = function(itemHash)
        return catalogueEntry(itemHash) and 1 or 0
    end

    globals.ItemdatabaseDoesItemHaveTag = function(itemHash, tag)
        for _, itemTag in ipairs((catalogueEntry(itemHash) or {}).tags or {}) do
            if u32(itemTag) == u32(tag) then return true end
        end

        return false
    end

    -- The frontend sounds played, as "name@soundset"
    Mock.sounds = {}
    local nextSoundId = 0
    globals.GetSoundId = function()
        nextSoundId = nextSoundId + 1
        return nextSoundId
    end

    globals.PlaySoundFrontendWithSoundId = function(_, name, soundset)
        Mock.sounds[#Mock.sounds + 1] = name .. "@" .. soundset
    end

    globals.StopSoundWithId = noop
    globals.ReleaseSoundId = noop

    globals.RequestStreamedTxd = function(dict)
        Mock.requestedDicts[dict] = true
    end

    globals.DoesStreamedTxdExist = function(dict)
        return not Mock.unknownDicts[dict]
    end

    globals.HasStreamedTxdLoaded = function(dict)
        return not Mock.missingDicts[dict]
    end

    globals.InventoryGetInventoryItemDescriptionHash = function()
        return 0
    end

    --- Gets the values of one of a catalogue item's localisations.
    ---@param itemHash integer
    ---@param kind integer
    ---@return string[]
    local function localisationValues(itemHash, kind)
        for name, values in pairs((catalogueEntry(itemHash) or {}).localisations or {}) do
            if u32(joaat(name)) == u32(kind) then return values end
        end

        return {}
    end

    globals.ItemdatabaseLocalizationGetNumValues = function(itemHash, kind)
        return #localisationValues(itemHash, kind)
    end

    globals.ItemdatabaseLocalizationGetValue = function(itemHash, kind, index)
        local value = localisationValues(itemHash, kind)[index + 1]
        if not value then return 0 end

        globals.AddTextEntry("LOC_" .. value, value)
        return joaat("LOC_" .. value)
    end

    globals.Citizen.ResultAsString = globals.Citizen.ResultAsString or function()
        return 0
    end

    globals.IsPedMale = function()
        return true
    end

    globals.UnlockIsUnlocked = function()
        return false
    end

    Mock.swatches = {}

    --- Records the request in Mock.swatches[slot].
    globals.GenerateSwatchTexture = function(slot, hash, ped)
        Mock.swatches[slot] = { hash = hash, ped = ped }
    end

    -- The orbit camera: true from CamCreate until CamDestroy
    Mock.camera = false

    --- Records the camera as created.
    globals.CamCreate = function()
        Mock.camera = true
    end

    --- Records the camera as destroyed.
    globals.CamDestroy = function()
        Mock.camera = false
    end

    globals.IsCameraAvailable = function()
        return Mock.camera and 1 or 0
    end

    -- Texture dictionaries released with SetStreamedTxdAsNoLongerNeeded
    Mock.releasedDicts = {}

    --- Records the dictionary in Mock.releasedDicts.
    globals.SetStreamedTxdAsNoLongerNeeded = function(dict)
        Mock.releasedDicts[dict] = true
    end

    globals.IsCamDataDictLoaded = function()
        return 0
    end

    -- The text of each fake var string pointer
    Mock.varText = {}

    --- Returns a new fake string pointer on every call; Mock.varStrings counts the
    --- calls and Mock.varText keeps each one's text.
    globals.VarString = function(flags, key, text)
        if flags == 2 then
            text = key
        end
        Mock.varStrings = (Mock.varStrings or 0) + 1
        local pointer = 1000 + Mock.varStrings
        Mock.varText[pointer] = text
        return pointer
    end

    -- The busyspinner's text while it shows (nil while it is off), and the frame the
    -- controls were last all turned off, as for a busy menu
    Mock.spinner = nil
    Mock.spinnerShows = 0
    Mock.allControlsOffAt = nil

    globals.BusyspinnerSetText = function(pointer)
        Mock.spinner = Mock.varText[pointer] or pointer
        Mock.spinnerShows = Mock.spinnerShows + 1
    end

    globals.BusyspinnerOff = function()
        Mock.spinner = nil
    end

    globals.BusyspinnerIsOn = function()
        return Mock.spinner ~= nil
    end

    globals.DisableAllControlActions = function()
        Mock.allControlsOffAt = Mock.frame
    end

    globals.UiPromptDisablePromptsThisFrame = noop

    -- Held and just-pressed controls, by unsigned hash. Mock.tick clears justPressed.
    -- A held control reads as held in every control group, unless Mock.pressedGroups
    -- gives its one group (the shop's menu controls are read only in the frontend
    -- group, 2). Mock.held holds a key down like a typing key repeating: it reads
    -- pressed for one frame when pressed, again after about half a second, then for
    -- one frame every ~150 ms. It maps the unsigned hash to the game time the key
    -- went down
    Mock.pressed = {}
    Mock.pressedGroups = {}
    Mock.justPressed = {}
    Mock.held = {}

    local HELD_FIRST_GAP <const> = 496
    local HELD_GAP <const> = 144

    --- Checks whether a key held with Mock.held reads pressed this frame.
    ---@param since integer? The game time the key went down.
    ---@return boolean
    local function isHeldPulse(since)
        if not since then return false end

        -- The first frame after the key goes down reads it pressed
        local elapsed = Mock.time - since - 16
        if elapsed <= 0 then return true end
        return elapsed >= HELD_FIRST_GAP and (elapsed - HELD_FIRST_GAP) % HELD_GAP < 16
    end

    globals.IsControlPressed = function(group, control)
        local hash = u32(control)
        if Mock.pressedGroups[hash] and Mock.pressedGroups[hash] ~= group then return false end
        return Mock.pressed[hash] == true or isHeldPulse(Mock.held[hash])
    end

    --- The time since the player's last input, from Mock.inputAt, which the player
    --- helpers set.
    globals.GetDisabledControlHowLongAgo = function()
        return Mock.time - Mock.inputAt
    end

    -- Controls the shop turned off read as never held
    globals.IsDisabledControlPressed = function()
        return false
    end

    globals.IsControlJustPressed = function(_, control)
        return Mock.justPressed[u32(control)] == true
    end

    -- A turned-off control's press reads as one from Mock.justPressed too
    globals.IsDisabledControlJustPressed = function(_, control)
        return Mock.justPressed[u32(control)] == true
    end

    -- Axis values by unsigned hash, -1.0 to 1.0; tests set them
    Mock.controlNormals = {}

    globals.GetDisabledControlNormal = function(_, control)
        return Mock.controlNormals[u32(control)] or 0.0
    end

    globals.GetControlNormal = function(_, control)
        return Mock.controlNormals[u32(control)] or 0.0
    end

    -- Controls other scripts disabled, by unsigned hash
    Mock.disabled = {}

    globals.IsControlEnabled = function(_, control)
        return Mock.disabled[u32(control)] ~= true
    end

    -- Prompts by id: { control, text, hold, group, priority, transportMode,
    -- attributes, progress, deleted }. Tests set progress to 0..1
    Mock.prompts = {}
    Mock.lastPrompt = nil

    --- Starts a new prompt and records it as Mock.lastPrompt.
    globals.UiPromptRegisterBegin = function()
        local id = #Mock.prompts + 1
        Mock.prompts[id] = { progress = 0.0 }
        Mock.lastPrompt = Mock.prompts[id]
        return id
    end

    globals.UiPromptSetControlAction = function(id, control)
        local prompt = Mock.prompts[id]
        prompt.control = prompt.control or u32(control)
        prompt.controls = prompt.controls or {}
        prompt.controls[u32(control)] = true
    end

    globals.UiPromptSetText = function(id, text)
        Mock.prompts[id].text = text
    end

    globals.UiPromptSetHoldMode = function(id, hold)
        Mock.prompts[id].hold = hold
    end

    globals.UiPromptSetAttribute = function(id, attribute, on)
        local prompt = Mock.prompts[id]
        prompt.attributes = prompt.attributes or {}
        prompt.attributes[attribute] = on
    end

    globals.UiPromptSetPriority = function(id, priority)
        Mock.prompts[id].priority = priority
    end

    globals.UiPromptSetTransportMode = function(id, mode)
        Mock.prompts[id].transportMode = mode
    end

    -- Render targets and 2D drawing, for the book's stamps. Mock.sprites keeps the
    -- sprites drawn since the test last cleared it: { dict, texture, x, y, target }
    -- Mock.renderId is the render id set this frame (the screen's is 0), nil once a
    -- frame starts: the game resets it every frame and shows a 2D draw only after
    -- SetTextRenderId in the same frame, so a draw with none set is an error
    Mock.sprites = {}
    Mock.renderTargets = {}
    Mock.renderId = nil

    --- Fails a 2D draw made with no render id set this frame, as the game draws it
    --- nowhere.
    ---@param what string The draw native's name.
    function Mock.CheckRenderId(what)
        if Mock.renderId == nil then
            error(what .. " with no SetTextRenderId this frame draws nothing; set the screen's (0) first", 2)
        end
    end
    globals.GetCurrentLanguage = function()
        return 0
    end
    globals.IsNamedRendertargetRegistered = function(name)
        return Mock.renderTargets[name] == true
    end
    globals.RegisterNamedRendertarget = function(name)
        Mock.renderTargets[name] = true
    end
    globals.ReleaseNamedRendertarget = function(name)
        Mock.renderTargets[name] = nil
    end
    globals.LinkNamedRendertarget = noop
    globals.IsNamedRendertargetLinked = function()
        return true
    end
    globals.GetNamedRendertargetRenderId = function(name)
        return name
    end
    globals.SetTextRenderId = function(id)
        Mock.renderId = id
    end
    globals.DrawRect = function()
        Mock.CheckRenderId("DrawRect")
    end
    globals.DrawSprite = function(dict, texture, x, y)
        Mock.CheckRenderId("DrawSprite")
        Mock.sprites[#Mock.sprites + 1] = {
            dict = dict,
            texture = texture,
            x = x,
            y = y,
            target = Mock.renderId,
        }
    end
    globals.UiPromptSetType = noop
    globals.UiPromptRegisterEnd = noop

    globals.UiPromptSetStandardMode = function(id)
        Mock.prompts[id].mode = "press"
    end

    globals.UiPromptSetStandardizedHoldMode = function(id)
        Mock.prompts[id].mode = "hold"
    end

    globals.UiPromptSetEnabled = function(id, enabled)
        Mock.prompts[id].enabled = enabled
    end

    globals.UiPromptSetVisible = function(id, visible)
        Mock.prompts[id].visible = visible
    end

    -- Tests set completed = true for a press or a completed hold
    globals.UiPromptHasStandardModeCompleted = function(id)
        return Mock.prompts[id].mode == "press" and Mock.prompts[id].completed == true
    end

    globals.UiPromptHasHoldModeCompleted = function(id)
        return Mock.prompts[id].mode == "hold" and Mock.prompts[id].completed == true
    end

    -- A prompt is drawn while it is visible, unless a test sets undrawn
    globals.UiPromptIsActive = function(id)
        local prompt = Mock.prompts[id]
        return prompt.visible == true and not prompt.deleted and not prompt.undrawn
    end

    globals.UiPromptGetProgress = function(id)
        return Mock.prompts[id].progress
    end

    globals.UiPromptDelete = function(id)
        Mock.prompts[id].deleted = true
    end

    globals.UiPromptIsValid = function(id)
        local prompt = Mock.prompts[id]
        return prompt ~= nil and not prompt.deleted
    end

    -- A prompt's group, unsigned, as its group field
    globals.UiPromptSetGroup = function(id, group)
        Mock.prompts[id].group = u32(group)
    end

    --- Collects printed lines in Mock.log, and also writes them out with --verbose.
    globals.print = function(...)
        local parts = {}
        for index = 1, select("#", ...) do
            parts[index] = tostring((select(index, ...)))
        end

        local line = table.concat(parts, " ")
        Mock.log[#Mock.log + 1] = line
        if Mock.verbose then
            io.write("    | ", line, "\n")
        end
    end

    -- A vector3 as CfxLua has it: x, y and z, with subtraction, addition and # for its
    -- length
    local Vector3 = {}
    Vector3.__index = Vector3

    --- Makes a vector.
    ---@param x number
    ---@param y number
    ---@param z number
    ---@return table
    globals.vector3 = function(x, y, z)
        return setmetatable({ x = x, y = y, z = z }, Vector3)
    end

    Vector3.__sub = function(left, right)
        return globals.vector3(left.x - right.x, left.y - right.y, left.z - right.z)
    end

    Vector3.__add = function(left, right)
        return globals.vector3(left.x + right.x, left.y + right.y, left.z + right.z)
    end

    Vector3.__len = function(vector)
        return math.sqrt(vector.x * vector.x + vector.y * vector.y + vector.z * vector.z)
    end

    --- Makes a vector with two values, such as an ellipse's radii.
    ---@param x number
    ---@param y number
    ---@return table
    globals.vector2 = function(x, y)
        return { x = x, y = y }
    end

    --- Makes a vector with a fourth value, such as a heading.
    ---@param x number
    ---@param y number
    ---@param z number
    ---@param w number
    ---@return table
    globals.vector4 = function(x, y, z, w)
        return { x = x, y = y, z = z, w = w }
    end

    -- The game's system clock, standing still unless a test moves it. The client has
    -- no os library
    Mock.clockMs = 0
    globals.GetSystemTime = function()
        return Mock.clockMs
    end

    -- The accurate network time, the one clock that keeps counting within a frame in
    -- the game (GetSystemTime stands still until the next frame): the system clock
    -- plus the time a test spends within a frame, so the debug warnings about slow
    -- builders and handlers only fire when a test means them to
    Mock.frameWorkMs = 0
    globals.GetNetworkTimeAccurate = function()
        return Mock.clockMs + Mock.frameWorkMs
    end

    -- Natives the code calls by name that the mocks answer by hash: each forwards
    -- to Citizen.InvokeNative, so the hash mocks (and the tests that wrap
    -- InvokeNative) answer it
    local BY_HASH <const> = {
        AddAmbientAvoidanceRestriction = 0xB56D41A694E42E86,
        AddAmbientSpawnRestriction = 0x18262CAFEBB5FBE1,
        AddAmmoToPed = 0xB190BCA3F4042F95,
        AddAmmoToPedByType = 0x106A811C6D3035F3,
        AddBoxVolumeToVolumeAggregate = 0x39816F6F94F385AD,
        AddCylinderVolumeToVolumeAggregate = 0xBCE668AAF83608BE,
        AddDoorToSystemNew = 0xD99229FE93B46286,
        AddNavmeshBlockingVolume = 0x19C7567D2F2287D6,
        AddPropToMinimap = 0x1392105DA88BBFFB,
        AddSphereVolumeToVolumeAggregate = 0x5B7D7BF36D2DE18B,
        ClearArea = 0x3B882A96EA77D5B1,
        ClearPedTargetActionDisableFlag = 0xBBF6D1D07C02D00A,
        CreateGuardZone = 0x8F9DE75680275C9F,
        CreateModelHide = 0x069848B3FB3C4426,
        CreateWeaponObject = 0x9888652B8BA77F73,
        DatabindingInsertUiItemToListFromPathStringAlias = 0x5740774F608E4FC8,
        DisableStaticVegModifier = 0xDD0BC0EDCB2162F6,
        DoesCurrentLanguageSupportCondensedStyle = 0x45D50415E4D885FF,
        DoorSystemForceShut = 0x276AAF0F1C7F2494,
        EnableStaticVegModifier = 0xDFEA23EC90113657,
        GetScenarioPointPedIsUsing = 0xDF7993356F52359A,
        GetSystemTime = 0xBE7F225417E35A7C,
        GetWeaponScale = 0x22084CA699219624,
        GiveWeaponComponentToEntity = 0x74C9090FDD1BB48E,
        HasWeaponAssetLoaded = 0xFF07CF465F48B830,
        HolsterPedWeapons = 0x94A3C1B804D291EC,
        IsAnimScenePlaybackListPhaseActive = 0x1F0E401031E20146,
        IsAnimScenePlaybackListPhaseLoaded = 0x23E33CB9F4A3F547,
        IsWeaponAGun = 0x705BE297EEBDB95D,
        IsWeaponBow = 0xC4DEC3CA8C365A5D,
        IsWeaponOneHanded = 0xD955FEE4B87AFA07,
        IsWeaponPistol = 0xDDC64F5E31EEDAB6,
        IsWeaponRepeater = 0xDDB2578E95EF7138,
        IsWeaponRevolver = 0xC212F1D05A8232BB,
        IsWeaponRifle = 0x0A82317B7EBFC420,
        IsWeaponShotgun = 0xC75386174ECE95D5,
        IsWeaponTwoHanded = 0x0556E9D2ECF39D01,
        IsWeaponValid = 0x937C71165CF334B3,
        MapDiscoverRegion = 0xD8C7162AB2E2AF45,
        MapDiscoverySetEnabled = 0xDA98246C7A3C2189,
        ModifyInfiniteTrailVision = 0x28A13BF6B05C3D83,
        NavmeshActivateSwap = 0x7C334FF4D9215912,
        NavmeshDeactivateSwap = 0x527B97C203BB8606,
        NetworkClearClockTimeOverride = 0xD972DF67326F966E,
        NetworkClockTimeOverride = 0x669E223E64B1903C,
        NetworkSpawnConfigAddExclusionVolume = 0xEEB7818B1D307212,
        NetworkSpawnConfigRemoveExclusionVolume = 0xA35E7BF20FA269E0,
        PrepareSoundset = 0xD9130842D7226045,
        ReleaseAnimScenePlayList = 0xAE6ADA8FE7E84ACC,
        RemoveAmbientAvoidanceRestriction = 0x74C2B3DC0B294102,
        RemoveAmbientSpawnRestriction = 0xA1CFB35069D23C23,
        RemoveGuardZone = 0x67EBDD958835956C,
        RemoveModelHide = 0x3F38A98576F6213A,
        RemoveNavmeshBlockingVolume = 0x2C87C3E1C7B96EE2,
        RemovePropFromMinimap = 0xE057FEA9A22EB3EE,
        RemoveRoadNodeSpeedZone = 0xFE9AB3354ACE6C9C,
        RemoveWeaponComponentFromWeaponObject = 0xF7D82B0D66777611,
        RequestWeaponAsset = 0x72D4CB5DB927009C,
        SecondarySpecialAbilitySetActive = 0x1710BC33CFB83634,
        SecondarySpecialAbilitySetDisabled = 0x64FF4BF9AF59E139,
        SetActiveGunSpinningEquipKitEmoteTwirl = 0xCBCFFF805F1B4596,
        SetActiveGunSpinningKitEmoteTwirl = 0x01F661BB9C71B465,
        SetAntiGriefVolumeBlocksHorse = 0xBE551C2CC421185D,
        SetAntiGriefVolumeBlocksPlayer = 0x5B23DFF8E0948BB2,
        SetBlipName = 0x9CB1A1623062F402,
        SetCamParams = 0xA47BBFFFB83D4D0A,
        SetDraftVehicleAnimalsCanDetach = 0x6090A031C69F384E,
        SetEntityCarryingFlag = 0x18FF3110CF47115D,
        SetGameplayCamRelativeHeading = 0x5D1EB123EAC5D071,
        SetGameplayCamRelativePitch = 0xFB760AF4F537B8BF,
        SetGuardZonePosition = 0x7E7BF59F89FC6C6D,
        SetGuardZoneVolumeRegistrationEnd = 0xA8A74AA79FB67159,
        SetGuardZoneVolumeRegistrationStart = 0x8C598A930F471938,
        SetGuardZoneVolumeRestricted = 0x35815F372D43E1E5,
        SetGuardZoneVolumeThreat = 0xA1B0E6301E2E02A6,
        SetGuardZoneVolumeWarning = 0xAD3E07C37A7C1ADC,
        SetMouseCursorStyle = 0x7F5858AAB5A58CCE,
        SetMpGamerTagVisibility = 0x93171DDDAB274EB8,
        SetPausemapCoordsWithRadius = 0xE0884C184728C75B,
        SetPedDamageCleanliness = 0x7528720101A807A5,
        SetPedInfiniteAmmoClip = 0xFBAA1E06B6BCA741,
        SetPedMotivation = 0x06D26A96CA1BCA75,
        SetPedTargetActionDisableFlag = 0xC163DAC52AC975D3,
        SetProxyInteriorIndexArtificialLightsState = 0xBFCB17895BB99E4E,
        SetScenarioGroupEnabledHash = 0x9925EDDB6EAB88CD,
        SetSnowCoverageType = 0xF02A9C330BBFC5C7,
        SetVolumeRelationship = 0xFD010A2154B40676,
        SetWeaponDegradation = 0xA7A57E89E965D839,
        SetWeaponDirt = 0x812CE61DEBCAB948,
        SetWeaponScale = 0xC3544AD0522E69B4,
        SetWeaponSoot = 0xA9EF4AD10BDDDB57,
        SetWeatherType = 0x59174F1AFE095B5A,
        SpecialAbilityRestoreByAmount = 0x51345AE20F22C261,
        StartAudioSceneset = 0x6339C1EA3979B5F7,
        StopAudioSceneset = 0x9428447DED71FC7E,
        UiflowblockEnter = 0x3B7519720C9DCB45,
        UiflowblockIsLoaded = 0x10A93C057B6BD944,
        UiflowblockRequest = 0xC0081B34E395CE48,
        UiPromptSetHoldIndefinitelyMode = 0xEA5CCF4EEB2F82D1,
        UiStateMachineCanRequestTransition = 0xF7C180F57F85D0B8,
        UiStateMachineCreate = 0x4C6F2C4B7A03A266,
        UiStateMachineDestroy = 0x4EB122210A90E2D8,
        UiStateMachineExists = 0x5D15569C0FEBF757,
        UiStateMachineRequestExit = 0x6B9FE4F0BA521A19,
        UiStateMachineRequestTransition = 0x7EA9C3547E80350E,
    }

    for name, hash in pairs(BY_HASH) do
        if globals[name] == nil then
            globals[name] = function(...)
                return globals.Citizen.InvokeNative(hash, ...)
            end
        end
    end

    -- A render id lasts a frame, and so do presses and game events
    context.frameStart[#context.frameStart + 1] = function()
        Mock.renderId = nil
    end

    context.frameEnd[#context.frameEnd + 1] = function()
        Mock.justPressed = {}
        Mock.gameEvents = {}
    end

    -- Controls released this frame, by unsigned hash; the frame's end clears them
    Mock.justReleased = {}
    context.frameEnd[#context.frameEnd + 1] = function()
        Mock.justReleased = {}
    end

    globals.IsControlJustReleased = function(_, control)
        return Mock.justReleased[u32(control)] == true
    end

    -- A turned-off control's release reads as one from Mock.justReleased too
    globals.IsDisabledControlJustReleased = function(_, control)
        return Mock.justReleased[u32(control)] == true
    end
end

return Natives
