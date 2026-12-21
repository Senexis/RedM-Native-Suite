-- The one HUD on screen: who showed it, its layout and its parts. Definitions
-- and updates are checked and merged here; render.lua turns the parts into
-- fields and screen.lua puts the layout on screen

local Util <const> = NativeLib.Util
local Keys <const> = NativeLib.Keys
local HudEntries <const> = NativeHud.HudEntries

---@class State
---@field current table? The HUD on screen: { id, owner, entry, parts }.
---@field serial integer The last HUD id handed out.
local State = {
    current = nil,
    serial = 0,
}
NativeHud.State = State

-- The keys each part takes, and what kind of value each is
local METER_KEYS <const> = {
    value = "number",
    color = "color",
    thirds = "boolean",
    dimmed = "boolean",
    icon = "image",
    iconColor = "color",
    iconDimmed = "boolean",
    iconBackground = "boolean",
    alternateIcon = "image",
    alternateIconColor = "color",
    overlay = "overlay",
    overlayColor = "color",
    text = "text",
    blink = "boolean",
    pulse = "boolean",
}

-- The keys only meters have; an avatar is a meter's icon without the ring
local RING_KEYS <const> = { value = true, color = true, thirds = true, dimmed = true, pulse = true }

local SCORE_KEYS <const> = { value = "score", color = "color", textColor = "color" }

local TUG_KEYS <const> = { value = "number", color = "color" }

-- A corner line: the small label and the big value beside it
local CORNER_KEYS <const> = { label = "text", value = "text" }

-- How many lines the top right corner has (helperTextfields.rawLabel0-1 and
-- rawValue0-1)
local CORNER_LINES <const> = 2

-- The countdown splash and the HUD's countdown circle: the text in the circle
local CIRCLE_KEYS <const> = { text = "text" }

-- A transition screen: which one shows, and every field the transition screens
-- read (each screen shows some of them)
local TRANSITION_KEYS <const> = {
    screen = "screen",
    visible = "boolean",
    gamerTag = "text",
    gamerTagColor = "color",
    teamName = "text",
    teamNameColor = "color",
    mvpTitle = "text",
    info = "lines",
    keyPlayers = "keyPlayers",
    largeHeader = "text",
    subHeader = "text",
    body = "text",
    completionTitle = "text",
    completionSubtitle = "text",
    modeDescription = "text",
    modeIcon = "string",
    modeBackground = "image",
    countdown = "text",
}

-- The screens a transition shows: the links of the transitions flow, match
-- completion, which the flow shows from another entry point, and the lobby
-- transitions flow's four screens
local TRANSITION_SCREENS <const> = {
    playerIntro = true,
    teamIntro = true,
    playerOutro = true,
    winner = true,
    mvp = true,
    loading = true,
    matchCompletion = true,
    gameMode = true,
    ready = true,
    countdown = true,
    lobbyCompletion = true,
}

-- How many info lines and key players the transition screens have (info0-3,
-- nameKeyPlayer0-3)
local TRANSITION_LINES <const> = 4

-- A key player on the winner screen: the name, its color and the line under it
local KEY_PLAYER_KEYS <const> = { name = "text", color = "color", style = "text" }

-- The corona's title card: the mode's name and the line under it
local CORONA_KEYS <const> = { gameMode = "text", playerCount = "text" }

-- The capitale counter: the text beside the game's capitale icon
local CAPITALE_KEYS <const> = { text = "text" }

local TIMER_KEYS <const> = {
    text = "text",
    countdownMs = "number",
    endsAt = "number",
    countUp = "boolean",
    startsAt = "number",
    clock = "clock",
    decimals = "number",
    lowBelowMs = "number",
    low = "boolean",
    paused = "boolean",
}

-- The parts a definition or update can name, besides layout
local PART_KEYS <const> = {
    timer = true,
    message = true,
    scores = true,
    tug = true,
    meters = true,
    avatars = true,
    wrongWay = true,
    corner = true,
    circle = true,
    splash = true,
    transition = true,
    corona = true,
    capitale = true,
}

-- The parts every HUD can show, with a layout or without one
local ALWAYS_PARTS <const> = {
    corner = true,
    circle = true,
    splash = true,
    transition = true,
    corona = true,
    capitale = true,
}

-- The kinds of value only HUD parts take, besides NativeLib.Keys' own (number,
-- boolean, image)
local KINDS <const> = {
    color = function(value)
        return type(value) == "string" or type(value) == "number"
    end,
    overlay = function(value)
        return value == true or Keys.IsKind("image", value)
    end,
    text = function(value)
        return type(value) == "string" or type(value) == "number" or (type(value) == "table" and type(value.gameText) == "string")
    end,
    score = function(value)
        return type(value) == "string" or type(value) == "number"
    end,
    clock = function(value)
        return value == "game" or value == "network"
    end,
    screen = function(value)
        return TRANSITION_SCREENS[value] == true
    end,
}

--- Checks whether a value is a list of at most a count of entries of a kind.
---@param value any The value.
---@param check fun(entry: any): boolean Checks one entry.
---@return boolean
local function isListOf(value, check)
    if type(value) ~= "table" then return false end

    for index, entry in pairs(value) do
        if math.type(index) ~= "integer" or index < 1 or index > TRANSITION_LINES then
            return false
        end
        if entry ~= false and not check(entry) then return false end
    end

    return true
end

KINDS.lines = function(value)
    return isListOf(value, KINDS.text)
end

KINDS.keyPlayers = function(value)
    return isListOf(value, function(entry)
        if type(entry) ~= "table" then return false end

        for key, field in pairs(entry) do
            local kind = KEY_PLAYER_KEYS[key]
            if not kind or not KINDS[kind](field) then return false end
        end

        return true
    end)
end

--- Drops a part's unknown keys and keys of the wrong kind, with a warning.
---@param owner string The resource that gave the part.
---@param part string The part's name, for the warning.
---@param value table The part's values.
---@param keys table<string, string> The keys it takes and their kinds.
---@return table value The part without the keys it doesn't take.
local function checkKeys(owner, part, value, keys)
    return Keys.Check(value, keys, {
        owner = owner,
        what = "A HUD part",
        details = { { "Part", part } },
        kinds = KINDS,
        copy = false,
    })
end

--- Merges a patch into a table: false clears a key, anything else replaces it.
---@param target table The table to change.
---@param patch table The keys to change.
---@return table target
function State.Merge(target, patch)
    for key, value in pairs(patch) do
        if value == false then
            target[key] = nil
        else
            target[key] = value
        end
    end

    return target
end

--- Turns a list of { index, value } entries into index -> value. api.lua sends
--- meters and avatars so, since sparse lists don't cross resources.
---@param entries table { index, value } entries, or index -> value.
---@return table<integer, table|false> byIndex
local function fromEntries(entries)
    local byIndex = {}
    for key, entry in pairs(entries) do
        if type(entry) == "table" and entry.index ~= nil then
            byIndex[tonumber(entry.index)] = entry.value
        else
            byIndex[tonumber(key)] = entry
        end
    end

    return byIndex
end

--- Gets the name of a HUD's layout for messages.
---@param entry integer? The layout's entry point, or nil for a HUD without one.
---@return string name
function State.GetLayoutName(entry)
    if not entry then return "none" end
    return HudEntries:GetLayout(entry)
end

--- Gets a layout's game entry point from its API name.
---@param layout any The layout's name.
---@return integer? entry The entry point's hash, or nil for an unknown layout.
function State.GetEntry(layout)
    if type(layout) ~= "string" then return nil end
    return HudEntries:GetValueFromLayout(layout)
end

--- Gets the parts a layout shows.
---@param entry integer? The layout's entry point, or nil for a HUD without one.
---@return table parts Part flags, with meters and avatars as counts.
function State.GetLayoutParts(entry)
    if not entry then return {} end
    return HudEntries:GetParts(entry) or {}
end

--- Merges one side of the scores or the tug bar.
---@param owner string The resource that gave it.
---@param part string "scores" or "tug".
---@param target table The part's sides.
---@param patch table|false The sides to change; false clears both.
---@return table? target The part, or nil when it has no side left.
local function mergeSides(owner, part, target, patch)
    if patch == false then return nil end

    local keys = part == "scores" and SCORE_KEYS or TUG_KEYS
    for _, side in ipairs({ "left", "right" }) do
        local value = patch[side]
        if value == false then
            target[side] = nil
        elseif type(value) == "table" then
            target[side] = State.Merge(target[side] or {}, checkKeys(owner, part .. "." .. side, value, keys))
        end
    end

    for key in pairs(patch) do
        if key ~= "left" and key ~= "right" then
            Util.DebugWarn(owner, "A HUD part only takes left and right, so a key is left out:", {
                { "Part", part },
                { "Key", key },
            })
        end
    end

    if not target.left and not target.right then return nil end
    return target
end

-- The keys an avatar takes: a meter's, without the ring
local AVATAR_KEYS <const> = {}
for key, kind in pairs(METER_KEYS) do
    if not RING_KEYS[key] then
        AVATAR_KEYS[key] = kind
    end
end

--- Merges meters, avatars or corner lines by index.
---@param owner string The resource that gave them.
---@param part string "meters", "avatars" or "corner".
---@param target table<integer, table> The part's entries.
---@param patch table|false The entries to change; false clears all.
---@param count integer How many the HUD shows.
---@param keys table<string, string> The keys each entry takes and their kinds.
---@return table target
local function mergeIndexed(owner, part, target, patch, count, keys)
    if patch == false then return {} end

    for index, value in pairs(fromEntries(patch)) do
        if math.type(index) ~= "integer" or index < 1 or index > count then
            Util.DebugWarn(owner, "A HUD part has no such index, so it is left out:", {
                { "Part", part },
                { "Index", index },
                { "Part has", count },
            })
        elseif value == false then
            target[index] = nil
        elseif type(value) == "table" then
            target[index] = State.Merge(target[index] or {}, checkKeys(owner, part, value, keys))
        end
    end

    return target
end

--- Wraps a text into a part's table: a string, a number or a text table is the
--- part's text.
---@param value any The part's value.
---@return any value The { text = value } table for a text, else the value.
local function wrapText(value)
    if type(value) == "string" or type(value) == "number" or (type(value) == "table" and value.gameText) then
        return { text = value }
    end

    return value
end

--- Checks the countdown circle or splash: a table with its text, or the text.
---@param owner string The resource that gave it.
---@param part string "circle" or "splash".
---@param value any The part's value; false (or anything else) clears it.
---@return table? part The part, or nil to clear it.
local function checkCircle(owner, part, value)
    value = wrapText(value)
    if type(value) ~= "table" then return nil end

    return checkKeys(owner, part, value, CIRCLE_KEYS)
end

--- Checks whether a part's value is a part that shows nothing: false or an empty
--- table.
---@param value any The part's value.
---@return boolean
local function isEmptyPart(value)
    return value == false or (type(value) == "table" and next(value) == nil)
end

--- Warns about the patch's keys a HUD doesn't take, and the parts its layout
--- doesn't show.
---@param hud table The HUD: { owner, entry, parts }.
---@param patch table The parts to change.
local function warnPatch(hud, patch)
    local owner = hud.owner
    local layoutParts = State.GetLayoutParts(hud.entry)

    for key, value in pairs(patch) do
        if not PART_KEYS[key] then
            if key ~= "layout" then
                Util.DebugWarn(owner, "A HUD has a key it doesn't take, so it is left out:", {
                    { "Key", key },
                })
            end
        elseif not isEmptyPart(value) and not ALWAYS_PARTS[key] and not layoutParts[key] and not (key == "message" and layoutParts.timer) then
            Util.DebugWarn(owner, "The HUD's layout has no such part, so it doesn't show:", {
                { "Layout", State.GetLayoutName(hud.entry) },
                { "Part", key },
            })
        end
    end
end

--- Merges the timer part: a table starts the timer, anything else clears it.
---@param owner string The resource that gave it.
---@param parts table The HUD's parts.
---@param value any The part's value.
local function mergeTimer(owner, parts, value)
    if type(value) ~= "table" then
        parts.timer = nil
        return
    end

    parts.timer = NativeHud.Timer.Start(checkKeys(owner, "timer", value, TIMER_KEYS))
end

--- Merges the message part: a table, a string or a text table sets it, anything
--- else clears it.
---@param owner string The resource that gave it.
---@param parts table The HUD's parts.
---@param value any The part's value.
local function mergeMessage(owner, parts, value)
    if type(value) == "string" or (type(value) == "table" and value.gameText) then
        value = { text = value }
    end

    if type(value) ~= "table" then
        parts.message = nil
        return
    end

    parts.message = checkKeys(owner, "message", value, { text = "text", low = "boolean" })
end

--- Merges the transition part: a table merges in, anything else clears it.
---@param owner string The resource that gave it.
---@param parts table The HUD's parts.
---@param value any The part's value.
local function mergeTransition(owner, parts, value)
    if type(value) ~= "table" then
        parts.transition = nil
        return
    end

    local checked = checkKeys(owner, "transition", value, TRANSITION_KEYS)
    parts.transition = State.Merge(parts.transition or {}, checked)

    -- False clears a key, except visible, which false sets
    if checked.visible == false then
        parts.transition.visible = false
    end
end

--- Merges the corona part: a table merges in, anything else clears it.
---@param owner string The resource that gave it.
---@param parts table The HUD's parts.
---@param value any The part's value.
local function mergeCorona(owner, parts, value)
    if type(value) ~= "table" then
        parts.corona = nil
        return
    end

    parts.corona = State.Merge(parts.corona or {}, checkKeys(owner, "corona", value, CORONA_KEYS))
end

--- Merges the capitale part: a table or a text merges in, anything else clears it.
---@param owner string The resource that gave it.
---@param parts table The HUD's parts.
---@param value any The part's value.
local function mergeCapitale(owner, parts, value)
    value = wrapText(value)
    if type(value) ~= "table" then
        parts.capitale = nil
        return
    end

    parts.capitale = State.Merge(parts.capitale or {}, checkKeys(owner, "capitale", value, CAPITALE_KEYS))
end

--- Makes the merge of the scores or tug part: a table merges in, anything else
--- clears it.
---@param part string "scores" or "tug".
---@return fun(owner: string, parts: table, value: any) merge
local function createSidesMerge(part)
    return function(owner, parts, value)
        if type(value) ~= "table" then
            parts[part] = nil
            return
        end

        parts[part] = mergeSides(owner, part, parts[part] or {}, value)
    end
end

--- Makes the merge of a part kept by index: meters and avatars, as many as the
--- layout shows, or the corner's lines.
---@param part string "meters", "avatars" or "corner".
---@param keys table<string, string> The keys each entry takes and their kinds.
---@param count integer? How many entries the part has; the layout's count when
--- nil.
---@return fun(owner: string, parts: table, value: any, layoutParts: table) merge
local function createIndexedMerge(part, keys, count)
    return function(owner, parts, value, layoutParts)
        parts[part] = mergeIndexed(owner, part, parts[part], value, count or layoutParts[part] or 0, keys)
    end
end

--- Makes the merge of the countdown circle or the splash.
---@param part string "circle" or "splash".
---@return fun(owner: string, parts: table, value: any) merge
local function createCircleMerge(part)
    return function(owner, parts, value)
        parts[part] = checkCircle(owner, part, value)
    end
end

--- Merges the wrong way part: true shows it, anything else hides it.
---@param _ string The resource that gave it.
---@param parts table The HUD's parts.
---@param value any The part's value.
local function mergeWrongWay(_, parts, value)
    parts.wrongWay = value == true
end

-- How each part of a patch merges into the HUD's parts, in the order they are
-- read: the part's key, then a function of the owner, the HUD's parts, the part's
-- value and the layout's part counts
local FIRST_MERGES <const> = {
    { "timer", mergeTimer },
    { "message", mergeMessage },
    { "scores", createSidesMerge("scores") },
    { "tug", createSidesMerge("tug") },
    { "meters", createIndexedMerge("meters", METER_KEYS) },
    { "avatars", createIndexedMerge("avatars", AVATAR_KEYS) },
    { "corner", createIndexedMerge("corner", CORNER_KEYS, CORNER_LINES) },
    { "circle", createCircleMerge("circle") },
    { "splash", createCircleMerge("splash") },
}

-- The parts merged after the check of the circle and the splash
local LAST_MERGES <const> = {
    { "transition", mergeTransition },
    { "corona", mergeCorona },
    { "capitale", mergeCapitale },
    { "wrongWay", mergeWrongWay },
}

--- Merges the parts of a patch that a list names, in its order.
---@param hud table The HUD: { owner, entry, parts }.
---@param patch table The parts to change.
---@param merges table[] The list: { key, merge } entries.
local function mergeListed(hud, patch, merges)
    local layoutParts = State.GetLayoutParts(hud.entry)
    for _, entry in ipairs(merges) do
        local value = patch[entry[1]]
        if value ~= nil then
            entry[2](hud.owner, hud.parts, value, layoutParts)
        end
    end
end

--- Merges parts into a HUD's parts. Parts the layout doesn't show are warned
--- about but kept, for a later layout that has them.
---@param hud table The HUD: { owner, entry, parts }.
---@param patch table The parts to change.
function State.MergeParts(hud, patch)
    warnPatch(hud, patch)
    mergeListed(hud, patch, FIRST_MERGES)

    if hud.parts.circle and hud.parts.splash then
        Util.DebugWarn(hud.owner, "The countdown circle and the splash read the same text field, so the circle shows the splash's text while both are set.", nil, "circle-splash")
    end

    mergeListed(hud, patch, LAST_MERGES)
end

--- Creates the empty parts of a new HUD.
---@return table parts
function State.NewParts()
    return { meters = {}, avatars = {}, corner = {} }
end

--- Shows a new HUD, replacing the one on screen.
---@param owner string The resource showing it.
---@param definition table The HUD's definition.
---@return integer? id The HUD's id, or nil for an unknown layout.
function State.Show(owner, definition)
    local entry = State.GetEntry(definition.layout)
    if not entry and definition.layout ~= nil then
        Util.Warn("A HUD has no known layout, so it doesn't show:", {
            { "Resource", owner },
            { "Layout", tostring(definition.layout) },
        })
        return nil
    end

    local previous = State.current
    State.serial = State.serial + 1
    local hud = {
        id = State.serial,
        owner = owner,
        entry = entry,
        parts = State.NewParts(),
    }

    State.MergeParts(hud, definition)
    State.current = hud

    if previous and previous.owner ~= owner then
        TriggerEvent(NativeHud.NAME .. ":replaced", previous.owner, owner)
    end

    NativeHud.Render.Apply(hud)
    NativeHud.Screen.Show(entry)
    NativeHud.Timer.Refresh()
    TriggerEvent(NativeHud.NAME .. ":shown", owner, definition.layout)
    return hud.id
end

--- Gets the HUD on screen when it has an id.
---@param id integer The HUD's id.
---@return table? hud Nil when that HUD was hidden or replaced.
function State.Get(id)
    local hud = State.current
    if hud and hud.id == id then return hud end
    return nil
end

-- The parts kept by index, sent to other resources as { index, value } entries
local INDEXED_PARTS <const> = { meters = true, avatars = true, corner = true }

--- Gets a copy of one part of a HUD, for hud:Get.
---@param hud table The HUD.
---@param key string The part, or "layout".
---@return any value Meters, avatars and corner lines as { index, value } entries.
function State.GetPart(hud, key)
    if key == "layout" then
        if not hud.entry then return false end
        return State.GetLayoutName(hud.entry)
    end

    local value = hud.parts[key]
    if not INDEXED_PARTS[key] then
        if type(value) == "table" then return Util.Copy(value) end
        return value
    end

    local entries = {}
    for index, entry in pairs(value) do
        entries[#entries + 1] = { index = index, value = Util.Copy(entry) }
    end

    return entries
end

--- Merges parts into the HUD on screen and writes what changed.
---@param id integer The HUD's id.
---@param patch table The parts to change.
---@return boolean ok False when that HUD was hidden or replaced.
function State.Update(id, patch)
    local hud = State.Get(id)
    if not hud then return false end

    State.MergeParts(hud, patch)
    NativeHud.Render.Apply(hud)
    NativeHud.Timer.Refresh()
    return true
end

--- Drops the meters and avatars past the HUD's layout count, for good.
---@param hud table The HUD, with its new entry set.
local function dropExtraEntries(hud)
    local layoutParts = State.GetLayoutParts(hud.entry)
    for _, part in ipairs({ "meters", "avatars" }) do
        for index in pairs(hud.parts[part]) do
            if index > (layoutParts[part] or 0) then
                hud.parts[part][index] = nil
            end
        end
    end
end

--- Switches the HUD on screen to another layout, keeping the parts both layouts
--- have.
---@param id integer The HUD's id.
---@param layout string|false The new layout, or false for none.
---@param patch table? Parts to change at the same time.
---@return boolean ok False when the HUD is gone or the layout is unknown.
function State.SetLayout(id, layout, patch)
    local hud = State.Get(id)
    if not hud then return false end

    local entry = State.GetEntry(layout)
    if not entry and layout ~= false then
        Util.Warn("A HUD can't switch to a layout that doesn't exist:", {
            { "Resource", hud.owner },
            { "Layout", tostring(layout) },
        })
        return false
    end

    hud.entry = entry
    dropExtraEntries(hud)

    State.MergeParts(hud, patch or {})
    NativeHud.Render.Apply(hud)
    NativeHud.Screen.Show(entry)
    NativeHud.Timer.Refresh()
    TriggerEvent(NativeHud.NAME .. ":shown", hud.owner, layout or nil)
    return true
end

--- Hides the HUD on screen.
---@param id integer? The HUD's id; nil hides whatever HUD is on screen.
---@return boolean ok False when that HUD was already hidden or replaced.
function State.Hide(id)
    local hud = State.current
    if not hud or (id ~= nil and hud.id ~= id) then return false end

    State.current = nil
    NativeHud.Render.Clear(hud)
    NativeHud.Screen.Hide()
    NativeHud.Timer.Refresh()
    TriggerEvent(NativeHud.NAME .. ":hidden", hud.owner)
    return true
end

--- Hides the HUD on screen when a resource owns it.
---@param owner string The resource's name.
---@return boolean ok False when that resource has no HUD on screen.
function State.HideOwnedBy(owner)
    local hud = State.current
    if not hud or hud.owner ~= owner then return false end
    return State.Hide(hud.id)
end

--- Lists every layout with the parts it shows, in the flow block's order.
---@return table[] layouts { name, entry, meters, avatars } plus part flags.
function State.GetLayouts()
    local entries = HudEntries:GetValues()
    table.sort(entries, function(left, right)
        return HudEntries:GetOrder(left) < HudEntries:GetOrder(right)
    end)

    local layouts = {}
    for _, entry in ipairs(entries) do
        local layout = Util.Copy(State.GetLayoutParts(entry))
        layout.name = HudEntries:GetLayout(entry)
        layout.entry = HudEntries:GetName(entry)
        layout.meters = layout.meters or 0
        layout.avatars = layout.avatars or 0
        layouts[#layouts + 1] = layout
    end

    return layouts
end
