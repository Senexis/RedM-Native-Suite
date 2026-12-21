-- A menu of every world state the game's online script sets up: map pieces,
-- interiors, doors, navmeshes, blockers and more, each a row to turn on or off,
-- or a list of options where the game's flags rule each other out. The rows
-- come from shared/world_states.lua, listed by place, kind or script. Map
-- Pieces sets single map pieces, doors and interior sets over the world
-- states. Changes go through the server's callbacks, which save them and send
-- them to every player; changing a row needs the ace permission in config.lua

local Config <const> = ExampleWorldStates.Config
local States <const> = ExampleWorldStates.States
local Places <const> = ExampleWorldStates.Places
local Effects <const> = ExampleWorldStates.Effects
local Teleport <const> = ExampleWorldStates.Teleport
local WorldStates <const> = ExampleWorldStates.WorldStates
local Pieces <const> = ExampleWorldStates.Pieces
local Inspector <const> = ExampleWorldStates.Inspector

-- The events the server sends every player when values change; every menu of
-- this resource builds again on them
local SERVER_EVENTS <const> = {
    ExampleWorldStates.NAME .. ":sync",
    ExampleWorldStates.NAME .. ":changed",
    ExampleWorldStates.NAME .. ":pieceChanged",
}

-- How many conflicting entries the details name before they count the rest
local CONFLICTS_NAMED <const> = 3

-- How many scripts the details name before they count the rest
local SCRIPTS_NAMED <const> = 3

-- The ways the main menu lists the world states, in the order List By goes
-- through them
local LIST_MODES <const> = {
    {
        id = "place",
        label = NativeShop.GetText("main.place.label"),
        description = NativeShop.GetText("main.place.description"),
    },
    {
        id = "type",
        label = NativeShop.GetText("main.type.label"),
        description = NativeShop.GetText("main.type.description"),
    },
    {
        id = "script",
        label = NativeShop.GetText("main.script.label"),
        description = NativeShop.GetText("main.script.description"),
    },
}

-- The client's saved setting for the list mode
local LIST_MODE_KEY <const> = ExampleWorldStates.NAME .. ":listBy"

-- What the scripts lists call each side's scripts
local SCRIPT_SIDES <const> = {
    {
        id = "online",
        label = NativeShop.GetText("main.online.label"),
        description = NativeShop.GetText("main.online.description"),
    },
    {
        id = "story",
        label = NativeShop.GetText("main.story.label"),
        description = NativeShop.GetText("main.story.description"),
    },
}

local EVERY_SECOND_TOOLTIP <const> = NativeShop.GetText("main.everySecond")

-- Changing a world state needs the ace permission; the shop grays out the rows
-- and prompts that change something while the player lacks it
NativeShop.SetPermission("change", {
    ace = Config.permission,
    reason = NativeShop.GetText("main.needsPermission", { permission = Config.permission }),
})

-- What this client shows; the menus that read a key build again when it changes
-- showDetails: whether the rows show their details rather than their summary
-- listMode: how the main menu lists the world states (an id from LIST_MODES)
-- pending, clashes: game calls left and clashes, polled while a menu shows them
local view = NativeShop.CreateStore({
    showDetails = false,
    listMode = GetResourceKvpString(LIST_MODE_KEY) or "place",
})

-- The Filter row of the lists of world states: the changed ones, or the ones on
-- or off
local ENTRY_FILTER <const> = {
    name = NativeShop.GetText("main.entryFilter.name"),
    options = {
        { id = "changed", label = NativeShop.GetText("main.entryFilter.changed") },
        { id = "on", label = NativeShop.GetText("main.on") },
        { id = "off", label = NativeShop.GetText("main.off") },
    },
}

-- What each world mode is called in the descriptions, its list's label and
-- the main menu's subtitle while it is active
local MODE_NAMES <const> = {
    online = {
        list = NativeShop.GetText("main.modes.online.list"),
        subtitle = NativeShop.GetText("main.modes.online.subtitle"),
    },
    story = {
        list = NativeShop.GetText("main.modes.story.list"),
        subtitle = NativeShop.GetText("main.modes.story.subtitle"),
    },
    endless = {
        list = NativeShop.GetText("main.modes.endless.list"),
        subtitle = NativeShop.GetText("main.modes.endless.subtitle"),
    },
}

-- Each category's name and description, by its id in Config.categories
local categories = {}
for _, id in ipairs(Config.categories) do
    categories[id] = {
        id = id,
        label = NativeShop.GetText("categories." .. id .. ".label"),
        description = NativeShop.GetText("categories." .. id .. ".description"),
    }
end

-- ===================================================================
-- Text
-- ===================================================================

--- Gets the text that says an entry is at its default in the world mode.
---@return string text
local function getDefaultText()
    return NativeShop.Translate("main.modes." .. States.mode .. ".asItHasIt")
end

-- The texts without values rows use, made once, as a list builds hundreds of
-- rows at once; the shop reads each in the language at the time it shows
local fixedTexts = {}

--- Gets a text without values, made once.
---@param key string The text's key.
---@return table text
local function getFixedText(key)
    local text = fixedTexts[key]
    if not text then
        text = NativeShop.GetText(key)
        fixedTexts[key] = text
    end

    return text
end

--- Joins words as a list: "a", "a and b" or "a, b and c".
---@param words string[] The words, strings or texts.
---@return string text
local function joinList(words)
    local strings = {}
    for index, word in ipairs(words) do
        strings[index] = NativeShop.ToString(word)
    end

    if #strings < 2 then return strings[1] or "" end

    local separator = NativeShop.Translate("main.list.separator")
    return NativeShop.Translate("main.list.last", {
        first = table.concat(strings, separator, 1, #strings - 1),
        last = strings[#strings],
    })
end

--- Counts things of a kind, such as "5 map pieces".
---@param kind string The kind: an effect kind, or "natives" for script calls.
---@param count integer How many.
---@return string text
local function countKind(kind, count)
    return NativeShop.Translate("main.kinds." .. kind, { count = count })
end

--- Describes what a set of effects changes, such as "5 map pieces and 1 door".
---@param effects table The effects, by kind.
---@return string? text Nil when they change nothing.
local function describeEffects(effects)
    local parts = {}
    for _, kind in ipairs(States.targetKinds) do
        local count = 0
        for _ in pairs(effects[kind] or {}) do
            count = count + 1
        end

        if count > 0 then
            parts[#parts + 1] = countKind(kind, count)
        end
    end

    local calls = #(effects.natives or {})
    if calls > 0 then
        parts[#parts + 1] = countKind("natives", calls)
    end

    if #parts == 0 then return nil end

    return joinList(parts)
end

--- Gets the game's flags behind an entry.
---@param entry table The entry.
---@return string[] flags Empty for the online or story world's own pieces.
local function getFlags(entry)
    if entry.flag then return { entry.flag } end

    local flags = {}
    local seen = {}
    for _, option in ipairs(entry.options or {}) do
        for _, flag in ipairs(option.flags or {}) do
            if not seen[flag] then
                seen[flag] = true
                flags[#flags + 1] = flag
            end
        end
    end

    return flags
end

--- Gets the summary of an entry's row at a value: what it changes there.
---@param entry table The entry.
---@param value boolean|integer The value the row shows.
---@return string description
local function buildSummary(entry, value)
    if entry.options then
        local label = entry.options[value].label
        local changes = describeEffects(States.GetEffects(entry, value))
        if not changes then
            return NativeShop.Translate("main.summary.optionNothing", { option = label })
        end

        return NativeShop.Translate("main.summary.option", { option = label, changes = changes })
    end

    local on = describeEffects(entry.on or {})
    local off = describeEffects(entry.off or {})
    if on and off then
        return NativeShop.Translate("main.summary.toggleBoth", { on = on, off = off })
    end
    if on then return NativeShop.Translate("main.summary.toggle", { on = on }) end
    if off then return NativeShop.Translate("main.summary.toggleOff", { off = off }) end

    return NativeShop.Translate("main.summary.toggleNothing")
end

-- The summaries already written, by entry and value, as a list rebuilds hundreds
-- of rows at once. They change only with the language
local summaries = {}

NativeShop.AddEventHandler("language", function()
    summaries = {}
end)

--- Gets the summary of an entry's row at a value, written once per language.
---@param entry table The entry.
---@param value boolean|integer The value the row shows.
---@return string description
local function describeSummary(entry, value)
    local byValue = summaries[entry]
    if not byValue then
        byValue = {}
        summaries[entry] = byValue
    end

    local summary = byValue[value]
    if not summary then
        summary = buildSummary(entry, value)
        byValue[value] = summary
    end

    return summary
end

--- Gets the details of an entry's row: its kind, the game's flags behind it,
--- whether it is changed, and which entries it can clash with.
---@param entry table The entry.
---@return string description
local function describeDetails(entry)
    local category = categories[entry.category]
    local parts = {
        NativeShop.Translate("main.details.kindIn", {
            kind = category and category.label or NativeShop.GetText("main.details.worldState"),
            place = Places.GetLabel(Places.GetPlace(entry)),
        }),
    }

    local flags = getFlags(entry)
    if entry.options then
        parts[#parts + 1] = NativeShop.Translate("main.details.options", {
            options = #entry.options,
            flags = #flags,
        })
    elseif #flags > 0 then
        parts[#parts + 1] = NativeShop.Translate("main.details.flags", { flags = joinList(flags) })
    elseif entry.story then
        parts[#parts + 1] = NativeShop.Translate("main.details.partOfStory")
    else
        parts[#parts + 1] = NativeShop.Translate("main.details.partOfOnline")
    end

    local scripts = entry.scripts or {}
    if #scripts > 0 then
        local names = {}
        for index = 1, math.min(#scripts, SCRIPTS_NAMED) do
            names[index] = scripts[index]
        end

        if #scripts > SCRIPTS_NAMED then
            names[#names + 1] = NativeShop.Translate("main.details.more", {
                count = #scripts - SCRIPTS_NAMED,
            })
        end

        parts[#parts + 1] = NativeShop.Translate("main.details.changedBy", {
            scripts = joinList(names),
        })
    end

    local changed = States.IsChanged(Effects.GetOverrides(), entry)
    parts[#parts + 1] = changed and NativeShop.Translate("main.changed") or getDefaultText()

    local conflicts = States.GetConflicts(entry)
    if #conflicts > 0 then
        local names = {}
        for index = 1, math.min(#conflicts, CONFLICTS_NAMED) do
            names[index] = conflicts[index].label
        end

        if #conflicts > CONFLICTS_NAMED then
            names[#names + 1] = NativeShop.Translate("main.details.more", {
                count = #conflicts - CONFLICTS_NAMED,
            })
        end

        parts[#parts + 1] = NativeShop.Translate("main.details.canClashWith", {
            entries = joinList(names),
        })
    end

    return table.concat(parts, NativeShop.Translate("main.details.separator"))
end

--- Gets the description an entry's row shows: its summary or its details.
---@param entry table The entry.
---@param value boolean|integer The value the row shows.
---@return string description
local function describeEntry(entry, value)
    if view.showDetails then return describeDetails(entry) end

    return describeSummary(entry, value)
end

-- The clashes getOverriddenBy last indexed, and their winners by loser
local overriddenFor = nil
local overriddenBy = {}

--- Gets the entry that overrides an entry at the current values, if any.
---@param entry table The entry.
---@return table? winner The later entry that wins.
local function getOverriddenBy(entry)
    -- Index the clashes by loser once each time they change, as every row asks
    local clashes = Effects.GetClashes()
    if clashes ~= overriddenFor then
        overriddenFor = clashes
        overriddenBy = {}
        for _, clash in ipairs(clashes) do
            overriddenBy[clash.loser] = overriddenBy[clash.loser] or clash.winner
        end
    end

    return overriddenBy[entry]
end

--- Gets the tooltip of an entry's row, one short line: what overrides it, or
--- whether it is changed.
---@param entry table The entry.
---@return string tooltip
local function getEntryTooltip(entry)
    if entry.hidden then return getFixedText("main.hidden") end

    local winner = getOverriddenBy(entry)
    if winner then return NativeShop.GetText("main.overriddenBy", { entry = winner.label }) end

    if States.IsChanged(Effects.GetOverrides(), entry) then return getFixedText("main.changed") end

    return getDefaultText()
end

-- ===================================================================
-- Rows
-- ===================================================================

--- Gets the prompts of an entry's row: Select changes it (it needs the
--- permission), Option teleports and Info switches the description.
---@param entry table The entry.
---@param select string The Select prompt's label.
---@return table prompts
local function getEntryPrompts(entry, select)
    return {
        select = { label = select, permission = "change" },
        option = entry.location and getFixedText("main.teleport") or false,
        info = view.showDetails and getFixedText("main.prompts.summary") or getFixedText("main.prompts.details"),
    }
end

--- Creates the row of an entry: a toggle, or a row that opens its options.
---@param entry table The entry.
---@return table row
local function createEntryRow(entry)
    local value = States.GetValue(Effects.GetOverrides(), entry)
    local row = {
        id = entry.id,
        label = entry.label,
        tooltip = getEntryTooltip(entry),
        onOption = function()
            Teleport.ToEntry(entry)
        end,
        onInfo = function(event)
            view.showDetails = not view.showDetails
            -- A lazy list's rows have no handle and don't watch the store, so the
            -- ones on screen build again
            if not event.item then
                event.menu:Refresh()
            end
        end,
    }

    -- Show it under the lists' Filter row choices it fits: Changed, and On or Off
    row.filter = {}
    if States.IsChanged(Effects.GetOverrides(), entry) then
        row.filter[1] = "changed"
    end

    if not entry.options then
        row.filter[#row.filter + 1] = value and "on" or "off"
        row.rightText = value and getFixedText("main.on") or getFixedText("main.off")
        row.description = describeEntry(entry, value)
        row.prompts = getEntryPrompts(entry, value and getFixedText("main.disable") or getFixedText("main.enable"))
        row.serverAction = "set"
        row.serverArgs = function()
            return { entry.id, not States.GetValue(Effects.GetOverrides(), entry) }
        end

        return row
    end

    -- An options row shows the option it is on and opens the list of them
    row.rightText = entry.options[value].label
    row.description = describeEntry(entry, value)
    -- Anyone can look at the options; applying one needs the permission
    row.prompts = getEntryPrompts(entry, getFixedText("main.open"))
    row.prompts.select = getFixedText("main.open")
    row.onSelect = function()
        NativeShop.GoTo("worldstates_options", { context = { id = entry.id } })
    end

    return row
end

--- Gets the tooltip of an option's row, one short line: what overrides it, or
--- whether it is the one applied.
---@param entry table The entry.
---@param applied boolean Whether the entry is on this option.
---@return string tooltip
local function getOptionTooltip(entry, applied)
    if not applied then return NativeShop.GetText("main.selectToApplyIt") end

    local winner = getOverriddenBy(entry)
    if winner then return NativeShop.GetText("main.overriddenBy", { entry = winner.label }) end

    return States.GetDefault(entry) == States.GetValue(Effects.GetOverrides(), entry) and getDefaultText() or NativeShop.GetText("main.applied")
end

--- Counts the changed entries of a list, for the number badge of the row that
--- opens it.
---@param entries table[] The entries.
---@return integer count
local function countChanged(entries)
    local count = 0
    for _, entry in ipairs(entries) do
        if States.IsChanged(Effects.GetOverrides(), entry) then
            count = count + 1
        end
    end

    return count
end

--- Gets the entries of a place in one group, in order.
---@param place string The place's label.
---@param group string The group's name.
---@return table[] entries
local function getGroupEntries(place, group)
    local entries = {}
    for _, entry in ipairs(Places.GetEntries(place)) do
        if entry.group == group then
            entries[#entries + 1] = entry
        end
    end

    return entries
end

-- Each script's entries in table order, by its name such as
-- "online:long_update", and each side's script names, sorted; nil until the
-- scripts lists first need them
local scriptEntries = nil
local scriptNames = nil

--- Adds an entry to the list of a script, which a side's names list on the first.
---@param script string The script's name, such as "online:long_update".
---@param entry table The entry that the script changes.
local function addScriptEntry(script, entry)
    local entries = scriptEntries[script]
    if not entries then
        entries = {}
        scriptEntries[script] = entries

        local names = scriptNames[script:match("^(%a+):")]
        if names then
            names[#names + 1] = script
        end
    end

    entries[#entries + 1] = entry
end

--- Sorts the entries by the scripts that change them, the first time.
local function sortScripts()
    if scriptEntries then return end

    scriptEntries = {}
    scriptNames = { online = {}, story = {} }
    for _, entry in ipairs(WorldStates) do
        for _, script in ipairs(not entry.hidden and entry.scripts or {}) do
            addScriptEntry(script, entry)
        end
    end

    for _, names in pairs(scriptNames) do
        table.sort(names)
    end
end

--- Gets the entries a list shows: those of one kind or of one script, in
--- table order.
---@param by string "type" or "script".
---@param key string The kind's id in Config.categories, or the script's name.
---@return table[] entries
local function getListEntries(by, key)
    if by == "script" then
        sortScripts()
        return scriptEntries[key] or {}
    end

    local entries = {}
    for _, entry in ipairs(States.byCategory[key] or {}) do
        if not entry.hidden then
            entries[#entries + 1] = entry
        end
    end

    return entries
end

--- Gets the title of a list: its kind's label, or its script's name.
---@param by string "type" or "script".
---@param key string The kind's id in Config.categories, or the script's name.
---@return string title
local function getListTitle(by, key)
    if by == "script" then return (key:gsub("^%a+:", "")) end

    local category = categories[key]
    return category and category.label or key
end

--- Splits entries by the place they are in, in the main menu's order.
---@param entries table[] The entries.
---@return table[] places { label, entries } each, for the places that have any.
local function splitByPlace(entries)
    local byPlace = {}
    for _, entry in ipairs(entries) do
        local label = Places.GetPlace(entry)
        local list = byPlace[label] or {}
        list[#list + 1] = entry
        byPlace[label] = list
    end

    local places = {}
    for _, place in ipairs(Places.GetAll()) do
        if byPlace[place.label] then
            places[#places + 1] = { label = place.label, entries = byPlace[place.label] }
        end
    end

    return places
end

--- Gets the entries a group menu shows: a place's group, or the entries of a
--- list in one place.
---@param context table { place, group } or { by, key, place }.
---@return table[] entries
local function getContextEntries(context)
    if not context.by then return getGroupEntries(context.place, context.group) end

    local entries = {}
    for _, entry in ipairs(getListEntries(context.by, context.key)) do
        if Places.GetPlace(entry) == context.place then
            entries[#entries + 1] = entry
        end
    end

    return entries
end

--- Gets the entries on by default in the online world, in table order.
---@return table[] entries
local function getDefaultEntries()
    local entries = {}
    for _, entry in ipairs(WorldStates) do
        if entry.default and not entry.hidden then
            entries[#entries + 1] = entry
        end
    end

    return entries
end

--- Gets story mode's entries in table order: its own world, its toggles and
--- what its start or Endless Summer turns on, not its other scripts' changes.
---@return table[] entries
local function getStoryEntries()
    local entries = {}
    for _, entry in ipairs(WorldStates) do
        local storyEntry = entry.story or entry.storyDefault ~= nil or entry.endlessDefault ~= nil
        if storyEntry and entry.category ~= "scripts" and not entry.hidden then
            entries[#entries + 1] = entry
        end
    end

    return entries
end

--- Asks to switch the world to a mode, then asks the server to.
---@param mode string The world mode.
---@return boolean? ok False with a reason when the server refuses.
---@return any reason
local function switchMode(mode)
    local confirmed = NativeShop.Confirm(
        NativeShop.GetText("main.switch.confirm", {
            mode = MODE_NAMES[mode].list,
        }),
        {
            tooltip = NativeShop.GetText("main.switch.confirmTooltip"),
            focus = "cancel",
        }
    )
    if not confirmed then return end

    local ok, reason = NativeShop.Request("mode", mode)
    if not ok then return false, reason end
end

--- Creates the main menu row of a world mode's list: Select opens it, and
--- Option switches the world to the mode, for everyone.
---@param mode string The world mode.
---@param entries table[] The entries the list shows.
---@param description string The row's description.
---@return table row
local function createModeRow(mode, entries, description)
    local active = States.mode == mode
    local tooltip = NativeShop.GetText("main.worldStates", { count = #entries })
    if not active then
        tooltip = NativeShop.GetText("main.tooltip")
    end

    return {
        id = mode,
        label = MODE_NAMES[mode].list,
        description = description,
        rightText = active and NativeShop.GetText("main.active") or nil,
        number = not active and countChanged(entries) or nil,
        tooltip = tooltip,
        prompts = {
            select = NativeShop.GetText("main.open"),
            option = {
                label = NativeShop.GetText("main.switch.label"),
                enabled = not active,
                permission = "change",
            },
        },
        onSelect = function()
            if mode == "online" then
                NativeShop.GoTo("worldstates_defaults")
            else
                NativeShop.GoTo("worldstates_story", { context = { mode = mode } })
            end
        end,
        -- Switching puts every world state back to the mode's defaults, for
        -- everyone, so it asks first
        onOption = function()
            return switchMode(mode)
        end,
    }
end

--- Gets the texts an entry is found by: its label, place, kind, flags and scripts.
---@param entry table The entry.
---@return string[] texts
local function getSearchTexts(entry)
    local category = categories[entry.category]
    local texts = {
        entry.label,
        Places.GetPlace(entry),
        category and category.label or "",
        entry.group or "",
    }
    for _, flag in ipairs(getFlags(entry)) do
        texts[#texts + 1] = flag
    end

    for _, script in ipairs(entry.scripts or {}) do
        texts[#texts + 1] = script
    end

    return texts
end

--- Checks whether an entry matches a search: each of its words is in the entry's
--- label, place, kind, flags or scripts.
---@param entry table The entry.
---@param words string[] The search's words, lowercase.
---@return boolean
local function isMatch(entry, words)
    local haystack = getSearchTexts(entry)
    for index, value in ipairs(haystack) do
        haystack[index] = NativeShop.ToString(value):lower()
    end

    return Pieces.HasWords(words, haystack)
end

--- Checks whether an entry shows under a choice of the lists' Filter row: changed,
--- on or off.
---@param entry table The entry.
---@param choice string? The choice, nil for every entry.
---@return boolean
local function isFiltered(entry, choice)
    if not choice then return true end
    if choice == "changed" then return States.IsChanged(Effects.GetOverrides(), entry) end
    if entry.options then return false end

    return (States.GetValue(Effects.GetOverrides(), entry) and "on" or "off") == choice
end

--- Creates the count and item functions of a lazy list of entries. Count keeps
--- the entries the search and Filter row leave; item builds one's row.
---@param getEntries fun(event: table): table[] Gets the list's entries.
---@return function count
---@return function item
local function createLazyEntries(getEntries)
    local shown = {}
    --- Counts the entries the search and Filter row leave, and keeps them.
    ---@param event table The list's event.
    ---@return integer count
    local function count(event)
        local entries = {}
        for _, entry in ipairs(getEntries(event)) do
            if isFiltered(entry, event.filter) then
                entries[#entries + 1] = entry
            end
        end

        shown = NativeShop.SearchList(entries, event.search, getSearchTexts)
        return #shown
    end

    --- Builds the row of a kept entry.
    ---@param index integer The entry's index.
    ---@return table? row
    local function item(index)
        local entry = shown[index]
        return entry and createEntryRow(entry)
    end

    return count, item
end

--- Counts the Inspector's layers that show, counting the element states as one,
--- for its row's number badge.
---@return integer count
local function countInspectorLayers()
    local shown = Inspector.settings.elementMode ~= "none" and 1 or 0
    for _, layer in ipairs(Inspector.LAYERS) do
        if Inspector.settings.layers[layer.id] then
            shown = shown + 1
        end
    end

    return shown
end

--- Gets the text of the Status row: whether the world matches the values.
---@return table patch { rightText, description }
local function getStatusState()
    local pending = view.pending
    if pending == nil then
        return {
            rightText = NativeShop.GetText("main.rightText"),
            description = NativeShop.GetText("main.description"),
        }
    end

    if pending > 0 then
        return {
            rightText = NativeShop.GetText("main.rightText2"),
            description = NativeShop.GetText("main.gameCallsLeft", { count = pending }),
        }
    end

    return {
        rightText = NativeShop.GetText("main.applied"),
        description = NativeShop.GetText("main.description2"),
    }
end

--- Gets the text of the Clashes row.
---@return table patch { rightText }
local function getClashesState()
    local count = view.clashes or 0
    return {
        rightText = count > 0 and NativeShop.FormatNumber(count) or NativeShop.GetText("main.noneCount"),
    }
end

-- Keep the Status and Clashes rows up while the main menu shows them
view:Poll("pending", Effects.GetPending, 1000)
view:Poll("clashes", function()
    return #Effects.GetClashes()
end, 1000)

--- Gets the index of the list mode in LIST_MODES.
---@return integer index
local function getListModeIndex()
    for index, mode in ipairs(LIST_MODES) do
        if mode.id == view.listMode then return index end
    end

    return 1
end

--- Creates the List By row of the main menu: left and right pick how the world
--- states are listed, which this client remembers.
---@return table row
local function createListModeRow()
    local options = {}
    for index, mode in ipairs(LIST_MODES) do
        options[index] = { label = mode.label, description = mode.description }
    end

    return {
        id = "list_by",
        label = NativeShop.GetText("main.listBy.label"),
        tooltip = NativeShop.GetText("main.listBy.tooltip"),
        options = options,
        value = getListModeIndex(),
        onChange = function(event)
            view.listMode = LIST_MODES[event.value].id
            SetResourceKvp(LIST_MODE_KEY, view.listMode)
        end,
    }
end

--- Creates a row that opens a list of world states.
---@param id string The row's id.
---@param label string The row's label.
---@param description string The row's description.
---@param entries table[] The entries the list shows.
---@param menu string The menu it opens.
---@param context table The menu's context.
---@return table row
local function createListRow(id, label, description, entries, menu, context)
    return {
        id = id,
        label = label,
        description = description,
        filter = false,
        number = countChanged(entries),
        tooltip = NativeShop.GetText("main.worldStates", { count = #entries }),
        prompts = { select = NativeShop.GetText("main.open") },
        onSelect = function()
            NativeShop.GoTo(menu, { context = context })
        end,
    }
end

--- Gets the list rows of the kinds of world states, one per kind that has some.
---@return table[] rows
local function getTypeRows()
    local rows = {}
    for _, id in ipairs(Config.categories) do
        local category = categories[id]
        local entries = getListEntries("type", id)
        if #entries > 0 then
            rows[#rows + 1] = createListRow("type_" .. category.id, category.label, category.description, entries, "worldstates_list", {
                by = "type",
                key = category.id,
            })
        end
    end

    return rows
end

--- Gets the entries a side's scripts change, each once, in the order of the
--- scripts' names.
---@param side string The side's id in SCRIPT_SIDES.
---@return table[] entries
local function getSideEntries(side)
    local entries = {}
    local seen = {}
    for _, script in ipairs(scriptNames[side]) do
        for _, entry in ipairs(scriptEntries[script]) do
            if not seen[entry] then
                seen[entry] = true
                entries[#entries + 1] = entry
            end
        end
    end

    return entries
end

--- Gets the list rows of the scripts, one per side.
---@return table[] rows
local function getScriptRows()
    sortScripts()
    local rows = {}
    for _, side in ipairs(SCRIPT_SIDES) do
        local entries = getSideEntries(side.id)
        local row = createListRow("scripts_" .. side.id, side.label, side.description, entries, "worldstates_scripts", { side = side.id })
        row.tooltip = NativeShop.GetText("main.scripts", { count = #scriptNames[side.id] })
        rows[#rows + 1] = row
    end

    return rows
end

--- Gets the list rows of the places, one per place.
---@return table[] rows
local function getPlaceRows()
    local rows = {}
    for index, place in ipairs(Places.GetAll()) do
        rows[#rows + 1] = createListRow("place_" .. index, Places.GetLabel(place.label), NativeShop.GetText("main.theWorldStatesIn", { place = Places.GetLabel(place.label) }), place.entries, "worldstates_place", {
            place = place.label,
        })
    end

    return rows
end

--- Gets the main menu's rows of world states: one per place, per kind, or
--- per side's scripts, as List By says.
---@return table[] rows
local function getListRows()
    if view.listMode == "type" then return getTypeRows() end
    if view.listMode == "script" then return getScriptRows() end

    return getPlaceRows()
end

--- Gets the value Select sets on a piece: the one after its current value, or the
--- first after Left Alone, and Left Alone (nil) after the last.
---@param piece table The piece, see Pieces.
---@return any value
local function getNextPieceValue(piece)
    local values = Pieces.GetValues(piece)
    local current = Effects.GetPiece(piece.kind, piece.key)
    local nextValue = values[1]
    for index, candidate in ipairs(values) do
        if candidate == current then
            nextValue = values[index + 1]
        end
    end

    return nextValue
end

--- Creates the row of a piece: Select goes through Left Alone and its two
--- values, and Option teleports to it.
---@param piece table The piece, see Pieces.
---@return table row
local function createPieceRow(piece)
    local value = Effects.GetPiece(piece.kind, piece.key)
    local state = Pieces.GetStateLabel(piece)
    local rightText = state or NativeShop.GetText("main.leftAlone")
    if value ~= nil then
        rightText = Pieces.GetValueLabel(piece, value)
    end

    return {
        id = States.GetPieceId(piece.kind, piece.key),
        label = Pieces.GetLabel(piece),
        description = Pieces.Describe(piece),
        rightText = rightText,
        tooltip = value ~= nil and NativeShop.GetText("main.setHereOverThe") or NativeShop.GetText("main.leftToTheWorld"),
        prompts = {
            select = { label = NativeShop.GetText("main.listBy.select"), permission = "change" },
            option = piece.coords and NativeShop.GetText("main.teleport") or false,
        },
        -- Select steps through Left Alone, then each value in turn
        serverAction = "piece",
        serverArgs = function()
            return { piece.kind, piece.key, getNextPieceValue(piece) }
        end,
        onOption = function()
            Teleport.To(piece.coords)
        end,
    }
end

--- Counts how many of some pieces are set here, as a row's right text.
---@param pieces table[]
---@return string text
local function getPiecesText(pieces)
    local set = 0
    for _, piece in ipairs(pieces) do
        if Effects.GetPiece(piece.kind, piece.key) ~= nil then
            set = set + 1
        end
    end

    return set > 0 and NativeShop.GetText("main.set", { set = set }) or ""
end

-- ===================================================================
-- Menus
-- ===================================================================

--- Creates the row that opens the search.
---@return table row
local function createSearchRow()
    return {
        id = "search",
        label = NativeShop.GetText("main.search.label"),
        description = NativeShop.GetText("main.search.description"),
        tooltip = NativeShop.GetText("main.search.tooltip"),
        prompts = { select = NativeShop.GetText("main.open") },
        onSelect = function()
            NativeShop.GoTo("worldstates_search")
        end,
    }
end

--- Creates the row that opens the list of every piece.
---@return table row
local function createPiecesRow()
    local piecesSet = Effects.CountPieces()
    return {
        id = "pieces",
        label = NativeShop.GetText("main.pieces.label"),
        description = NativeShop.GetText("main.pieces.description"),
        rightText = piecesSet > 0 and NativeShop.GetText("main.set", { set = piecesSet }) or "",
        tooltip = NativeShop.GetText("main.pieces.tooltip"),
        prompts = { select = NativeShop.GetText("main.open") },
        onSelect = function()
            NativeShop.GoTo("worldstates_pieces")
        end,
    }
end

--- Creates the row that opens the clashes between world states.
---@return table row
local function createClashesRow()
    return {
        id = "clashes",
        label = NativeShop.GetText("main.clashes.label"),
        description = NativeShop.GetText("main.clashes.description"),
        -- Bound to the polled count, so the builder doesn't run again for it
        rightText = function()
            return getClashesState().rightText
        end,
        tooltip = NativeShop.GetText("main.clashes.tooltip"),
        prompts = { select = NativeShop.GetText("main.open") },
        onSelect = function()
            NativeShop.GoTo("worldstates_clashes")
        end,
    }
end

--- Creates the row that opens the inspector.
---@return table row
local function createInspectorRow()
    return {
        id = "inspector",
        label = NativeShop.GetText("main.inspector.label"),
        description = NativeShop.GetText("main.inspector.description"),
        number = countInspectorLayers,
        tooltip = NativeShop.GetText("main.listBy.tooltip"),
        prompts = { select = NativeShop.GetText("main.open") },
        onSelect = function()
            NativeShop.GoTo("worldstates_inspector")
        end,
    }
end

--- Creates the Unlock Buildings row, which opens what the world mode keeps closed.
---@return table row
local function createUnlockRow()
    local closed = 0
    for _ in pairs(States.GetUnlockChanges(Effects.GetOverrides())) do
        closed = closed + 1
    end

    return {
        id = "unlock",
        label = NativeShop.GetText("main.unlock.label"),
        description = NativeShop.GetText("main.unlock.description"),
        rightText = closed == 0 and NativeShop.GetText("main.unlock.allOpen") or NativeShop.GetText("main.closed", { closed = closed }),
        enabled = closed > 0,
        permission = "change",
        tooltip = NativeShop.GetText("main.unlock.tooltip"),
        prompts = { select = NativeShop.GetText("main.unlock.select") },
        serverAction = "unlock",
    }
end

--- Puts back every world state for everyone, after asking.
---@return boolean? ok False with a reason when the server refuses.
---@return any reason
local function resetWorld()
    local confirmed = NativeShop.Confirm(NativeShop.GetText("main.reset.confirm"), {
        tooltip = NativeShop.GetText("main.reset.confirmTooltip"),
        focus = "cancel",
    })
    if not confirmed then return end

    local ok, reason = NativeShop.Request("reset")
    if not ok then return false, reason end
end

--- Creates the Reset row, which puts every world state back to the mode's defaults.
---@return table row
local function createResetRow()
    return {
        id = "reset",
        label = NativeShop.GetText("main.reset.label"),
        description = NativeShop.GetText("main.modes." .. States.mode .. ".reset"),
        permission = "change",
        tooltip = NativeShop.GetText("main.reset.tooltip"),
        prompts = { select = NativeShop.GetText("main.reset.reset.label") },
        onSelect = resetWorld,
    }
end

--- Creates the Status row, which shows how far the client is.
---@return table row
local function createStatusRow()
    return {
        id = "status",
        label = NativeShop.GetText("main.status.label"),
        description = function()
            return getStatusState().description
        end,
        rightText = function()
            return getStatusState().rightText
        end,
        tooltip = EVERY_SECOND_TOOLTIP,
    }
end

--- Gets the rows of the main menu: the search, the lists of world states, then
--- every piece, the clashes, the inspector, the reset and the status.
---@return table[] rows
local function getMainRows()
    local rows = { createSearchRow(), createListModeRow() }

    -- The world modes' lists, whose entries also show under their places;
    -- switching the mode puts every entry back to its defaults
    local storyEntries = getStoryEntries()
    rows[#rows + 1] = createModeRow("online", getDefaultEntries(), NativeShop.GetText("main.worldstates.everyWorldStateThe"))
    rows[#rows + 1] = createModeRow("story", storyEntries, NativeShop.GetText("main.worldstates.storyModeSWorld"))
    rows[#rows + 1] = createModeRow("endless", storyEntries, NativeShop.GetText("main.worldstates.storyModeSWorld2"))

    -- The world states, listed as List By says
    for _, row in ipairs(getListRows()) do
        rows[#rows + 1] = row
    end

    -- Then every piece one at a time, the clashes, the reset and how far
    -- the client is
    rows[#rows + 1] = createPiecesRow()
    rows[#rows + 1] = createClashesRow()
    rows[#rows + 1] = createInspectorRow()
    rows[#rows + 1] = createUnlockRow()
    rows[#rows + 1] = createResetRow()
    rows[#rows + 1] = createStatusRow()
    return rows
end

NativeShop.CreateMenu({
    id = "worldstates",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstates.title"),
    subtitle = NativeShop.GetText("main.worldstates.subtitle"),
    scene = "description_no_price",
    -- Teleport's fade and landing don't close the menu, also when it opens from
    -- another menu
    interrupts = { fade = false, moving = false },
    onEnter = function(event)
        event.menu:SetSubtitle(MODE_NAMES[States.mode].subtitle)
    end,
    items = getMainRows,
})

-- The rows the place list counted last, which its item function builds
local placeRows = {}

--- Counts the rows of a place's list: each entry that is in no group, and each
--- group once. The rows are kept for the item function.
---@param place string The place's label.
---@return integer count
local function countPlaceRows(place)
    placeRows = {}
    local groups = {}
    for _, entry in ipairs(Places.GetEntries(place)) do
        if not entry.group then
            placeRows[#placeRows + 1] = { entry = entry }
        elseif not groups[entry.group] then
            groups[entry.group] = true
            placeRows[#placeRows + 1] = { place = place, group = entry.group }
        end
    end

    return #placeRows
end

--- Creates the row of a group of a place, which opens the group's entries.
---@param place string The place's label.
---@param group string The group's name.
---@return table row
local function createGroupRow(place, group)
    local entries = getGroupEntries(place, group)
    local labels = {}
    for index, member in ipairs(entries) do
        labels[index] = member.label
    end

    return {
        id = "group_" .. group,
        label = group,
        description = joinList(labels),
        number = countChanged(entries),
        tooltip = NativeShop.GetText("main.worldStates", { count = #entries }),
        prompts = { select = NativeShop.GetText("main.open") },
        onSelect = function()
            NativeShop.GoTo("worldstates_group", {
                context = { place = place, group = group },
            })
        end,
    }
end

NativeShop.CreateMenu({
    id = "worldstates_place",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstates.title"),
    scene = "description_no_price",
    parent = "worldstates",
    -- A place can have hundreds of rows, so a lazy list builds only the ones on
    -- screen. Each is an entry, or a group shown as one row
    count = function(event)
        return countPlaceRows((event.context or {}).place)
    end,
    item = function(index)
        local row = placeRows[index]
        if not row then return nil end
        if row.entry then return createEntryRow(row.entry) end

        return createGroupRow(row.place, row.group)
    end,
    onEnter = function(event)
        local place = (event.context or {}).place
        if not place then return end

        event.menu:SetTitle(NativeShop.ToString(Places.GetLabel(place)):upper())
        event.menu:SetSubtitle(NativeShop.GetText("main.worldStates2", {
            count = #Places.GetEntries(place),
        }))
    end,
})

local countGroup, getGroupRow = createLazyEntries(function(event)
    return getContextEntries(event.context or {})
end)
NativeShop.CreateMenu({
    id = "worldstates_group",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstates.title"),
    scene = "description_no_price",
    parent = "worldstates_place",
    search = "auto",
    filter = ENTRY_FILTER,
    count = countGroup,
    item = getGroupRow,
    onEnter = function(event)
        local context = event.context or {}
        if context.by then
            event.menu:SetTitle(NativeShop.ToString(getListTitle(context.by, context.key)):upper())
            event.menu:SetSubtitle(context.place)
            return
        end

        event.menu:SetTitle(context.place and NativeShop.ToString(Places.GetLabel(context.place)):upper() or NativeShop.GetText("main.worldstates.title"))
        event.menu:SetSubtitle(context.group or NativeShop.GetText("main.worldstatesGroup.group"))
    end,
})

NativeShop.CreateMenu({
    id = "worldstates_list",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstates.title"),
    scene = "description_no_price",
    parent = "worldstates",
    search = "auto",
    filter = ENTRY_FILTER,
    items = function(event)
        local context = event.context or {}
        local entries = getListEntries(context.by, context.key)
        local rows = {}
        if #entries <= Config.listSplitAt then
            for _, entry in ipairs(entries) do
                rows[#rows + 1] = createEntryRow(entry)
            end

            return rows
        end

        -- A long list opens by place
        for index, place in ipairs(splitByPlace(entries)) do
            rows[#rows + 1] = createListRow("place_" .. index, Places.GetLabel(place.label), NativeShop.GetText("main.theOnesIn", { place = Places.GetLabel(place.label) }), place.entries, "worldstates_group", {
                by = context.by,
                key = context.key,
                place = place.label,
            })
        end

        return rows
    end,
    onEnter = function(event)
        local context = event.context or {}
        if not context.by then return end

        event.menu:SetTitle(NativeShop.ToString(getListTitle(context.by, context.key)):upper())
        event.menu:SetSubtitle(NativeShop.GetText("main.worldStates2", {
            count = #getListEntries(context.by, context.key),
        }))
    end,
})

NativeShop.CreateMenu({
    id = "worldstates_scripts",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstatesScripts.title"),
    scene = "description_no_price",
    parent = "worldstates",
    -- The rows open lists rather than being world states, so there is no Filter
    search = "auto",
    items = function(event)
        sortScripts()
        local rows = {}
        for index, script in ipairs(scriptNames[(event.context or {}).side] or {}) do
            local name = getListTitle("script", script)
            rows[#rows + 1] = createListRow("script_" .. index, name, NativeShop.GetText("main.theWorldStatesChanges", { name = name }), scriptEntries[script], "worldstates_list", {
                by = "script",
                key = script,
            })
        end

        return rows
    end,
    onEnter = function(event)
        sortScripts()
        local side = (event.context or {}).side
        for _, entry in ipairs(SCRIPT_SIDES) do
            if entry.id == side then
                event.menu:SetTitle(NativeShop.ToString(entry.label):upper())
                event.menu:SetSubtitle(NativeShop.GetText("main.scripts2", {
                    count = #scriptNames[side],
                }))
            end
        end
    end,
})

NativeShop.CreateMenu({
    id = "worldstates_search",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstatesSearch.title"),
    subtitle = NativeShop.GetText("main.worldstatesSearch.subtitle"),
    scene = "description_no_price",
    parent = "worldstates",
    search = {
        name = NativeShop.GetText("main.worldstatesSearch.name"),
        filter = false,
        keyboard = {
            title = NativeShop.GetText("main.search.searchWorldStates.title"),
            description = NativeShop.GetText("main.search.searchWorldStates.description"),
        },
    },
    items = function(event)
        if not event.search then return {} end

        -- The matching world states first, then pieces in the space left
        local words = {}
        for word in event.search:lower():gmatch("%S+") do
            words[#words + 1] = word
        end

        local rows = {}
        local found = 0
        for _, entry in ipairs(WorldStates) do
            if isMatch(entry, words) then
                found = found + 1
                if found <= Config.searchMaxResults then
                    rows[#rows + 1] = createEntryRow(entry)
                end
            end
        end

        local pieceResults, piecesFound = Pieces.Find(words, math.max(Config.searchMaxResults - #rows, 0))
        for _, piece in ipairs(pieceResults) do
            rows[#rows + 1] = createPieceRow(piece)
        end

        -- Say how many more there are than the list shows
        found = found + piecesFound
        if found > Config.searchMaxResults then
            rows[#rows + 1] = {
                id = "more_results",
                label = NativeShop.GetText("main.more", {
                    count = found - Config.searchMaxResults,
                }),
                search = false,
                description = NativeShop.GetText("main.onlyTheFirstMatches", {
                    count = Config.searchMaxResults,
                }),
                tooltip = NativeShop.GetText("main.moreResults.tooltip"),
            }
        end

        return rows
    end,
})

local countDefaults, getDefaultRow = createLazyEntries(getDefaultEntries)
NativeShop.CreateMenu({
    id = "worldstates_defaults",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstates.title"),
    subtitle = NativeShop.GetText("main.worldstatesDefaults.subtitle"),
    scene = "description_no_price",
    parent = "worldstates",
    search = "auto",
    filter = ENTRY_FILTER,
    -- Hundreds of rows: a lazy list builds only the ones on screen
    count = countDefaults,
    item = getDefaultRow,
})

local countStory, getStoryRow = createLazyEntries(getStoryEntries)
NativeShop.CreateMenu({
    id = "worldstates_story",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstates.title"),
    subtitle = NativeShop.GetText("main.worldstatesStory.subtitle"),
    scene = "description_no_price",
    parent = "worldstates",
    search = "auto",
    filter = ENTRY_FILTER,
    count = countStory,
    item = getStoryRow,
    onEnter = function(event)
        local names = MODE_NAMES[(event.context or {}).mode]
        if names then
            event.menu:SetSubtitle(names.list)
        end
    end,
})

NativeShop.CreateMenu({
    id = "worldstates_options",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstates.title"),
    scene = "description_no_price",
    parent = "worldstates",
    items = function(event)
        local entry = States.byId[(event.context or {}).id]
        if not entry then return {} end

        -- One row per option, with a tick on the one applied
        local value = States.GetValue(Effects.GetOverrides(), entry)
        local rows = {}
        for index, option in ipairs(entry.options) do
            local applied = index == value
            local prompts = getEntryPrompts(entry, NativeShop.GetText("main.worldstatesOptions.apply"))
            prompts.select.enabled = not applied
            rows[#rows + 1] = {
                id = "option_" .. index,
                label = option.label,
                description = describeEntry(entry, index),
                equipped = applied,
                tooltip = getOptionTooltip(entry, applied),
                prompts = prompts,
                serverAction = "set",
                serverArgs = { entry.id, index },
                onOption = function()
                    Teleport.ToEntry(entry)
                end,
                onInfo = function()
                    view.showDetails = not view.showDetails
                end,
            }
        end

        return rows
    end,
    onEnter = function(event)
        local entry = States.byId[(event.context or {}).id]
        if not entry then return end

        event.menu:SetTitle(NativeShop.ToString(Places.GetLabel(Places.GetPlace(entry))):upper())
        event.menu:SetSubtitle(entry.label)
    end,
})

NativeShop.CreateMenu({
    id = "worldstates_clashes",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstatesClashes.title"),
    subtitle = NativeShop.GetText("main.worldstatesClashes.subtitle"),
    scene = "description_no_price",
    parent = "worldstates",
    items = function()
        local rows = {}
        for index, clash in ipairs(Effects.GetClashes()) do
            -- Resets the changed one of the two, the later one when both are
            local overrides = Effects.GetOverrides()
            local reset = States.IsChanged(overrides, clash.winner) and clash.winner or clash.loser
            rows[#rows + 1] = {
                id = "clash_" .. index,
                label = clash.winner.label,
                rightText = NativeShop.FormatNumber(clash.count),
                description = NativeShop.GetText("main.clashDescription", {
                    count = clash.count,
                    loser = clash.loser.label,
                    reset = reset.label,
                }),
                permission = "change",
                tooltip = NativeShop.GetText("main.overrides", { entry = clash.loser.label }),
                prompts = { select = NativeShop.GetText("main.reset.reset.label") },
                serverAction = "set",
                serverArgs = { reset.id, States.GetDefault(reset) },
            }
        end

        if #rows == 0 then
            rows[1] = {
                id = "none",
                label = NativeShop.GetText("main.none.label"),
                description = NativeShop.GetText("main.none.description"),
                tooltip = NativeShop.GetText("main.none.tooltip"),
            }
        end

        return rows
    end,
})

NativeShop.CreateMenu({
    id = "worldstates_inspector",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstatesInspector.title"),
    subtitle = NativeShop.GetText("main.worldstatesInspector.subtitle"),
    scene = "description_no_price",
    parent = "worldstates",
    -- The rows bind to the inspector's settings, so they update without the
    -- menu building again
    store = Inspector.settings,
    items = function()
        local within = NativeShop.GetText("main.withinMOfYou", {
            distance = NativeShop.FormatDistance(Config.inspectorDistance),
        })
        local rows = {
            {
                id = "all_layers",
                label = NativeShop.GetText("main.allLayers.label"),
                description = NativeShop.GetText("main.allLayers.description"),
                tooltip = within,
                toggle = true,
                value = Inspector.AreAllShown,
                onChange = function(event)
                    Inspector.SetAll(event.value)
                end,
            },
        }

        for _, layer in ipairs(Inspector.LAYERS) do
            rows[#rows + 1] = {
                id = "layer_" .. layer.id,
                label = layer.label,
                description = layer.description,
                tooltip = within,
                toggle = true,
                bind = "layers." .. layer.id,
            }
        end

        local modes = {}
        for index, mode in ipairs(Inspector.ELEMENT_MODES) do
            modes[index] = { label = mode.label, description = mode.description }
        end

        rows[#rows + 1] = {
            id = "element_states",
            label = NativeShop.GetText("main.elementStates.label"),
            tooltip = NativeShop.GetText("main.elementStates.tooltip"),
            options = modes,
            value = Inspector.GetElementModeIndex,
            onChange = function(event)
                Inspector.settings.elementMode = Inspector.ELEMENT_MODES[event.value].id
            end,
        }

        return rows
    end,
})

NativeShop.CreateMenu({
    id = "worldstates_pieces",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstatesPieces.title"),
    subtitle = NativeShop.GetText("main.worldstatesPieces.subtitle"),
    scene = "description_no_price",
    parent = "worldstates",
    items = function()
        local rows = {
            {
                id = "nearby",
                label = NativeShop.GetText("main.nearby.label"),
                description = NativeShop.GetText("main.everyPieceWithinM", {
                    distance = NativeShop.FormatDistance(Config.inspectorDistance),
                }),
                tooltip = NativeShop.GetText("main.theNearest", { count = Config.piecesNearby }),
                prompts = { select = NativeShop.GetText("main.open") },
                onSelect = function()
                    NativeShop.GoTo("worldstates_piece_list", { context = { nearby = true } })
                end,
            },
        }

        for _, kind in ipairs(Pieces.KINDS) do
            local pieces = Pieces.GetAll(kind.id)
            if #pieces > 0 then
                rows[#rows + 1] = {
                    id = "kind_" .. kind.id,
                    label = kind.label,
                    description = kind.description,
                    rightText = getPiecesText(pieces),
                    tooltip = NativeShop.GetText("main.piecesCount", { count = #pieces }),
                    prompts = { select = NativeShop.GetText("main.open") },
                    onSelect = function()
                        NativeShop.GoTo("worldstates_piece_places", {
                            context = { kind = kind.id },
                        })
                    end,
                }
            end
        end

        return rows
    end,
})

NativeShop.CreateMenu({
    id = "worldstates_piece_places",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstatesPieces.title"),
    scene = "description_no_price",
    parent = "worldstates_pieces",
    items = function(event)
        local id = (event.context or {}).kind
        local rows = {}
        for index, place in ipairs(id and Pieces.GetPlaces(id) or {}) do
            rows[#rows + 1] = {
                id = "place_" .. index,
                label = place.label,
                description = NativeShop.GetText("main.theOnesIn", {
                    place = Places.GetLabel(place.label),
                }),
                rightText = getPiecesText(place.items),
                tooltip = NativeShop.GetText("main.piecesCount", { count = #place.items }),
                prompts = { select = NativeShop.GetText("main.open") },
                onSelect = function()
                    NativeShop.GoTo("worldstates_piece_list", {
                        context = { kind = id, place = place.label },
                    })
                end,
            }
        end

        return rows
    end,
    onEnter = function(event)
        local kind = Pieces.GetKind((event.context or {}).kind or "")
        if not kind then return end

        event.menu:SetTitle(NativeShop.ToString(kind.label):upper())
        event.menu:SetSubtitle(NativeShop.GetText("main.pieces2", {
            count = #Pieces.GetAll(kind.id),
        }))
    end,
})

NativeShop.CreateMenu({
    id = "worldstates_piece_list",
    refreshOn = SERVER_EVENTS,
    title = NativeShop.GetText("main.worldstatesPieces.title"),
    scene = "description_no_price",
    parent = "worldstates_pieces",
    items = function(event)
        local context = event.context or {}
        local pieces
        if context.nearby then
            pieces = Pieces.GetNearby(GetEntityCoords(PlayerPedId()), Config.piecesNearby)
        else
            pieces = Pieces.GetInPlace(context.kind or "", context.place or "")
        end

        -- A long list opens by page first
        local perPage = Config.piecesPerPage
        local rows = {}
        if #pieces > perPage and not context.page then
            for page = 1, math.ceil(#pieces / perPage) do
                local first = (page - 1) * perPage + 1
                local last = math.min(page * perPage, #pieces)
                local items = table.move(pieces, first, last, 1, {})
                rows[#rows + 1] = {
                    id = "page_" .. page,
                    label = NativeShop.GetText("main.range", {
                        first = Pieces.GetLabel(pieces[first]),
                        last = Pieces.GetLabel(pieces[last]),
                    }),
                    description = NativeShop.GetText("main.piecesToOf", {
                        first = first,
                        last = last,
                        count = #pieces,
                    }),
                    rightText = getPiecesText(items),
                    tooltip = NativeShop.GetText("main.piecesCount", { count = #items }),
                    prompts = { select = NativeShop.GetText("main.open") },
                    onSelect = function()
                        NativeShop.GoTo("worldstates_piece_list", {
                            context = { kind = context.kind, place = context.place, page = page },
                        })
                    end,
                }
            end

            return rows
        end

        local first = context.page and (context.page - 1) * perPage + 1 or 1
        for index = first, math.min(first + perPage - 1, #pieces) do
            rows[#rows + 1] = createPieceRow(pieces[index])
        end

        if #rows == 0 then
            rows[1] = {
                id = "none",
                label = NativeShop.GetText("main.noneCount"),
                description = NativeShop.GetText("main.none.description2"),
                tooltip = NativeShop.GetText("main.none.tooltip2"),
            }
        end

        return rows
    end,
    onEnter = function(event)
        local context = event.context or {}
        if context.nearby then
            event.menu:SetTitle("NEARBY")
            event.menu:SetSubtitle(NativeShop.GetText("main.withinM", {
                distance = NativeShop.FormatDistance(Config.inspectorDistance),
            }))
            return
        end

        local kind = Pieces.GetKind(context.kind or "")
        if not kind then return end

        event.menu:SetTitle(NativeShop.ToString(kind.label):upper())
        event.menu:SetSubtitle(context.page and NativeShop.GetText("main.page", { place = Places.GetLabel(context.place), page = context.page }) or Places.GetLabel(context.place))
    end,
})

-- ===================================================================
-- Server
-- ===================================================================

--- Takes in every value the server has: the world mode, the overrides and the
--- pieces.
---@param values table<string, any> The overrides, by entry id.
---@param mode string The world mode.
---@param pieces table<string, any> The pieces' values, by piece id.
local function applySync(values, mode, pieces)
    -- The mode picks the defaults, so it changes before the values apply
    if States.MODES[mode] then
        States.mode = mode
    end

    Effects.SetOverrides(values)
    Effects.SetPieces(pieces)

    local menu = NativeShop.GetCurrent()
    if menu and menu.id == "worldstates" then
        menu:SetSubtitle(MODE_NAMES[States.mode].subtitle)
    end
end

-- The server sends these to every player after a change; the menus refresh on
-- them by themselves (see SERVER_EVENTS)
RegisterNetEvent(ExampleWorldStates.NAME .. ":sync", applySync)

RegisterNetEvent(ExampleWorldStates.NAME .. ":pieceChanged", function(kind, key, value)
    Effects.SetPiece(kind, key, value)
end)

RegisterNetEvent(ExampleWorldStates.NAME .. ":changed", function(id, value)
    Effects.SetOverride(id, value)
end)

-- Ask the server for the values once, as the client starts
CreateThread(function()
    local ok, values, mode, pieces = NativeShop.Request("sync")
    if not ok then
        print(("[ExampleWorldStates] Warning: The server did not send the world states (%s). Showing the defaults."):format(NativeShop.ToString(values)))
        return
    end

    applySync(values, mode, pieces)
end)

NativeShop.RegisterCommand(Config.command, {
    help = "Opens the world states menu",
    run = function()
        NativeShop.Open("worldstates", {
            allowWalking = true,
            orbitCamera = true,
            interrupts = { fade = false, moving = "open" },
        })
    end,
})
