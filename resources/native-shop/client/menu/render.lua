-- The module that writes the UI. Once per frame it takes the event flags
-- (events.lua) and acts on their latest values in the game's order (page, tab,
-- select, focus, adjust, collection, request), then writes what changed in the
-- menus since the last frame

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local UiApps <const> = NativeLib.Natives.UiApps
local Extras <const> = NativeLib.ExtraPrompts
local Watches <const> = NativeLib.Watches
local Events <const> = NativeShop.Events
local Prompts <const> = NativeShop.Prompts
local Nav <const> = NativeShop.Nav
local State <const> = NativeShop.State
local Values <const> = NativeShop.Values
local Choices <const> = NativeShop.Choices
local Filter <const> = NativeShop.Filter
local Sort <const> = NativeShop.Sort
local ItemDatabase <const> = NativeShop.ItemDatabase
local List <const> = NativeShop.List
local Cooldowns <const> = NativeShop.Cooldowns
local Results <const> = NativeShop.Results
local Scenes <const> = NativeShop.Scenes
local Details <const> = NativeShop.Details
local Keys <const> = NativeShop.Keys
local Config <const> = NativeShop.Config
local Picks <const> = NativeShop.Picks
local Swatches <const> = NativeShop.Swatches
local Search <const> = NativeShop.Search
local Builds <const> = NativeShop.Builds
local ListStates <const> = NativeShop.ListStates
local Spinner <const> = NativeShop.Spinner
local Input <const> = NativeShop.Input

---@class Render
---@field focus integer The 0-based focused index on the current menu.
---@field focused table? The focused item.
---@field written table<string, table> The value last written for each detail, as {
--- value }, reset on page build.
---@field strip table|false|nil The swatches in the palette strip; false when the
--- strip is hidden.
---@field backLabel string? The label Back shows over its own, "Closing" while Back
--- is held.
---@field tabSignature string The tabs written with the page
--- (State.GetTabSignature).
---@field focusHook fun(menu: table, item: table?)? A function told of each focus:
--- native-catalog's customization over its counter book (the OpenForCatalog
--- export).
---@field initialized boolean Whether the databinding roots are built.
---@field dirty table What to write on the next flush, with the changed rows in
--- rows.
local Render = {
    focus = 0,
    focused = nil,
    written = {},
    strip = nil,
    backLabel = nil,
    tabSignature = "",
    focusHook = nil,
    initialized = false,
    dirty = { rows = {} },
}
NativeShop.Render = Render

local FLAGS <const> = Events.FLAGS

-- The prompt name for each prompt event hash
local PROMPT_OF <const> = {}
for _, name in ipairs(Prompts.order) do
    local eventName = Prompts.list[name].event
    if eventName then
        PROMPT_OF[Util.GetHash(eventName)] = name
    end
end

--- Gets the menu on screen.
---@return table? menu Nil when no menu shows.
local function getCurrentMenu()
    local key = Nav.GetCurrentKey()
    return key and State.GetMenu(key)
end

--- Gets the item's palette, if it has swatches. A palette adjusts on any scene;
--- only the palette scene shows the strip.
---@param item table? The item.
---@return table? palette Nil when the item has no swatches.
local function getPalette(item)
    if not item then return nil end

    local palette = item.values.palette
    if type(palette) == "table" and type(palette.swatches) == "table" and #palette.swatches > 0 then
        return palette
    end
end

--- Gets what is busy on a menu: the menu itself, else the row.
---@param menu table The menu.
---@param item table? The row's item.
---@return table? busy Nil when neither is busy.
local function getBusy(menu, item)
    return NativeShop.Busy.GetMenu(menu.key) or NativeShop.Busy.GetRow(menu, item)
end

--- Gets the 1-based index of a palette's chosen swatch, kept within its swatches.
---@param palette table The palette, with at least one swatch.
---@return integer index
local function getSwatchIndex(palette)
    return Util.Clamp(math.floor(palette.value or 1), 1, #palette.swatches)
end

-- ===================================================================
-- Handlers & Events
-- ===================================================================

--- Creates the event table handed to handlers: plain data, completed into handles
--- by api.lua.
---@param menu table The menu.
---@param item table? The item, if the event is about one.
---@param index integer? A 0-based index; the event carries it 1-based. A lazy
--- list's item carries its own position in the list instead, after the core's rows
--- above it.
---@return table event The new event.
local function createEvent(menu, item, index)
    local lazyIndex = item and item.lazyIndex
    local session = Nav.session
    local quantity = State.GetQuantity(item)
    local currency, amount = State.GetCost(item)
    return {
        menu = menu.key,
        item = item and item.id,
        value = Values.Get(item),
        changed = Values.GetChanged(item),
        quantity = quantity and quantity.value,
        currency = currency,
        amount = amount,
        lazy = lazyIndex and true or nil,
        index = lazyIndex or index and index + 1,
        context = session and session.current and session.current.key == menu.key and session.current.context or nil,
        search = menu.searchText,
        filter = Filter.GetChoice(menu) and Choices.GetId(Filter.GetChoice(menu)),
        sort = Sort.GetOrder(menu) and Util.Copy(Sort.GetOrder(menu)) or nil,
    }
end

--- Runs the item's handler, else the menu's.
---@param menu table The menu.
---@param item table? The item.
---@param name string The handler key, such as "onChange".
---@param event table The event.
---@param busy table? For a prompt press, what is busy until the handler returns
--- (Busy.Resolve).
---@param prompt string? The prompt pressed, which offers Retry when a server call
--- fails.
---@return boolean ran Whether a handler ran.
local function runHandler(menu, item, name, event, busy, prompt)
    local slot = item and item.values[name]
    if slot == nil then
        slot = menu.values[name]
    end

    if type(slot) ~= "string" then return false end

    NativeShop.Bridge.RunHandler(menu.owner, slot, event, busy and NativeShop.Busy.Start(menu.owner, busy) or nil, nil, prompt)
    return true
end

--- Runs the menu's handler, if it has one.
---@param menu table The menu.
---@param name string The handler key, such as "onEnter".
---@param event table The event.
---@param busy table? For a prompt press, what is busy until the handler returns
--- (Busy.Resolve).
---@param prompt string? The prompt pressed, which offers Retry when a server call
--- fails.
---@return boolean ran Whether a handler ran.
local function runMenuHandler(menu, name, event, busy, prompt)
    return runHandler(menu, nil, name, event, busy, prompt)
end

--- Creates the event of a focus or press on an item. On a palette row its value is
--- the chosen swatch.
---@param menu table The menu.
---@param item table? The item.
---@param index integer? A 0-based index.
---@return table event The new event.
local function createItemEvent(menu, item, index)
    local event = createEvent(menu, item, index)
    local palette = getPalette(item)
    if palette then
        event.value = getSwatchIndex(palette)
    end

    return event
end

--- Runs the menu's handler for an event, then emits the event to the menu's owner.
---@param menu table The menu.
---@param handlerName string The handler key, such as "onEnter".
---@param eventName string The event's name, such as "enter".
---@param event table The event.
local function runMenuEvent(menu, handlerName, eventName, event)
    runMenuHandler(menu, handlerName, event)
    NativeShop.Bridge.Emit(menu.owner, eventName, event)
end

--- Cancels the builder of a menu being left, runs its held changes and onLeave,
--- and emits "leave".
---@param menu table The menu being left.
---@param to table? The menu shown next.
function Render.Leave(menu, to)
    NativeShop.Bridge.CancelBuild(menu)
    Values.Flush(menu)
    local event = createEvent(menu)
    event.to = to and to.key
    runMenuEvent(menu, "onLeave", "leave", event)
end

--- Restarts the tick count, prints the item database debug dump, then runs onEnter
--- and emits "enter" for a menu being entered.
---@param menu table The menu being entered.
---@param from table? The menu shown before.
local function enterMenu(menu, from)
    local session = Nav.session
    if session then
        session.tickAt = GetGameTimer()
        session.refreshAt = session.tickAt
        session.ticks = 0
    end

    local event = createEvent(menu)
    event.from = from and from.key
    ItemDatabase.DumpMenu(menu)
    runMenuEvent(menu, "onEnter", "enter", event)
end

--- Marks an unseen item (new = "unseen") as seen on its first focus: its star goes,
--- here and on the rows that carried it up, and "seen" is emitted so the owner can
--- remember it. Lazy items have no value to change, so they get the event each
--- time, until their own data says they were seen.
---@param menu table The menu.
---@param item table The focused item.
---@param index integer A 0-based index.
local function markSeen(menu, item, index)
    if item.values.new ~= "unseen" then return end

    if not menu.lazy then
        State.UpdateItem(menu.key, item.id, { new = false })
    end

    NativeShop.Bridge.Emit(menu.owner, "seen", createEvent(menu, item, index))
end

--- Runs onFocus or onBlur for an item and emits "focus" or "blur". On a palette row
--- the event's value is its chosen swatch.
---@param menu table The menu.
---@param item table? The item.
---@param index integer A 0-based index.
---@param gained boolean True for focus, false for blur.
local function runFocusEvent(menu, item, index, gained)
    -- The core's own rows (Search, Sort, Loading, Empty) tell their owner nothing
    if List.IsCoreRow(item) then return end

    local event = createItemEvent(menu, item, index)
    if item then
        if gained then
            markSeen(menu, item, index)
        else
            Values.Flush(menu, item)
        end

        runHandler(menu, item, gained and "onFocus" or "onBlur", event)
    end

    NativeShop.Bridge.Emit(menu.owner, gained and "focus" or "blur", event)
    if gained and Render.focusHook then
        Render.focusHook(menu, item)
    end
end

--- Runs the "before" handlers of a change the player is making. The value has not
--- changed yet.
---@param menu table The menu.
---@param item table The item.
---@param index integer A 0-based index.
---@param extra table Fields added to the event, such as value and previous.
---@return boolean allowed False when a handler canceled the change.
local function allowChange(menu, item, index, extra)
    return NativeShop.Bridge.Check(menu.owner, "change", Util.Assign(createEvent(menu, item, index), extra))
end

--- Runs onChange and emits "change", once the row's debounce has passed when it has
--- one (values.lua).
---@param menu table The menu.
---@param item table? The item, nil for a menu-wide change.
---@param index integer? A 0-based index.
---@param extra table Fields added to the event, such as value and previous.
---@param change table? For a change of a value row's value: { previous } as the
--- row keeps it.
local function runChangeEvent(menu, item, index, extra, change)
    Values.Change(menu, item, Util.Assign(createEvent(menu, item, index), extra), change)
end

--- Puts a value row back on its default from script (Item:Reset), as Restore
--- Default does.
---@param menu table The menu.
---@param item table The row's item.
---@return boolean reset Whether the value changed.
function Render.ResetValue(menu, item)
    return Values.Reset(menu, item, function()
        return createEvent(menu, item)
    end)
end

-- ===================================================================
-- Writing
-- ===================================================================

--- Builds the databinding roots the shop UI reads, starting from an empty tree.
function Render.InitRoots()
    Bind.ForgetAll()
    Bind.GetContainer("GenericShop")
    Bind.GetContainer("InfoBox")
    Bind.Set("GenericShop.DefaultCategoryIndex", "int", 0)
    Bind.Set("GenericShop.CategoryCount", "int", 1)
    Bind.ForceSet("GenericShop.ItemListEntryIndex", "int", 0)
    Bind.Set("GenericShop.PageFilterCurrentPageIndex", "int", 0)
    Bind.GetContainer("GenericShop.ItemListEntries")
    Bind.GetContainer("GenericShop.Prompts")

    -- Clear every list right after adding it, since the tree outlives a restart
    for _, path in ipairs({
        "GenericShop.ItemPaletteList",
        "GenericShop.ItemRecipeImageList",
        "GenericShop.ItemRecipeTextList",
        "GenericShop.Scene.SaddleStats",
        "GenericShop.Scene.StirrupStats",
    }) do
        Bind.ClearList(path)
    end

    Render.initialized = true
end

--- Writes the menu's title and subtitle. With tabs, the subtitle line is the tab's
--- label.
---@param menu table The menu.
local function writeHeader(menu)
    Bind.Set("GenericShop.Title", "label", Bind.GetLabel(menu.values.title or ""))
    local tabs = State.GetTabs(menu)
    local subtitle = menu.values.subtitle
    if tabs then
        subtitle = tabs[State.GetTabIndex(menu)].label or ""
    end

    Bind.Set("GenericShop.PageFilterCurrentPageLabel", "label", Bind.GetLabel(subtitle or ""))
end

--- Gets a detail's value for the focused item: its own, else the menu's fallback.
---@param menu table The menu.
---@param item table? The focused item.
---@param name string The detail's name.
---@return any? value Nil when the detail is hidden (false or unset).
local function getDetailValue(menu, item, name)
    -- Show why a permission grays out the row or one of its prompts, the game's text
    -- for an unavailable resource, a busy row's progress, a cooldown's countdown, the
    -- row's result, then why the row or a prompt is grayed out
    if name == "tooltip" then
        local permission = State.GetDeniedPermission(menu, item) or State.GetDeniedPromptPermission(menu, item)
        if permission then return NativeShop.Permissions.GetTooltip(permission) end

        if State.GetUnavailableResource(menu, item) then
            return Util.GetErrorText(Util.GetTextString(State.UNAVAILABLE_TOOLTIP))
        end

        -- A busy row with no right text shows its progress as its tooltip, once it has one
        local busy = NativeShop.Busy.GetRow(menu, item)
        if busy and not busy.spinner and not NativeShop.Busy.HasStyleKey(State.GetStyle(menu, item), "rightText") then
            local progress = NativeShop.Busy.GetProgressText(busy)
            if progress then return progress end
        end

        local tooltip = Cooldowns.GetTooltip(menu, item) or Results.GetTooltip(menu, item) or State.GetDisabledReason(menu, item)
        if tooltip then return tooltip end
    end

    -- The core's own rows show only their own details, and a chosen option's
    -- description and tooltip show in place of its row's
    local value = item and item.values[name]
    local option = (name == "description" or name == "tooltip") and State.GetOption(item)
    if type(option) == "table" and not Util.IsText(option) and option[name] ~= nil then
        value = option[name]
    end

    if value == nil and not List.IsCoreRow(item) then
        value = menu.values.details and menu.values.details[name]
    end

    if value == false then return nil end
    if Util.IsUnset(value) then
        value = nil
    end

    if name == "price" then return State.GetShownPrice(item, value) end
    return value
end

--- Gets the view the item shows in each of the scene's view groups: the chosen one,
--- or the other when only that one has data.
---@param menu table The menu.
---@param item table? The item.
---@param scene table The menu's scene.
---@return table<string, any> views The view of each group, by group name.
local function getViews(menu, item, scene)
    local views = {}
    for _, group in ipairs(scene.views) do
        views[group] = State.GetShownView(menu, item, group)
    end

    return views
end

--- Writes the focused item's details that changed since the last write, then the
--- scene's own visibility flags.
function Render.WriteDetails()
    local menu = getCurrentMenu()
    if not menu then return end

    local scene = Scenes.Get(menu.values.scene)
    local item = Render.focused
    local views = getViews(menu, item, scene)
    local shown = {}
    for _, detail in ipairs(Details.order) do
        local value = nil
        if scene.details[detail.name] and Scenes.IsDetailShown(scene, detail.name, views) then
            value = getDetailValue(menu, item, detail.name)
        end

        -- Show one of a recipe's lists at a time, the chosen view of the recipeList group
        if detail.name == "recipe" and value ~= nil then
            value = Util.Copy(value)
            value.list = views.recipeList
        end

        -- Show warmth (clothing) over climate (an outfit), as they never show together
        if detail.name == "climate" and shown.warmth then
            value = nil
        end

        if value ~= nil then
            shown[detail.name] = true
        end

        local last = Render.written[detail.name]
        if not last or not Util.IsEqual(last.value, value) then
            Details.Write(detail.name, value, { menu = menu, item = item })
            Render.written[detail.name] = { value = Util.Copy(value) }
        end
    end

    -- Work out the scene's own visibility flags from what is shown
    local anyShown = false
    for detailName in pairs(shown) do
        if detailName ~= "tooltip" and detailName ~= "infoBoxTitle" then
            anyShown = true
        end
    end

    local sceneWriter = Bind.CreateWriter("GenericShop.Scene")
    local footer = anyShown

    -- Flip the footer flag on the effects screen, where false shows the effects
    if views.effects then
        footer = views.effects == "info"
    end

    -- Let the recipe lists and the rest of the footer take turns on the recipes
    -- screen, as with the game's Info. With the recipe shown the footer flag is off,
    -- and with the info shown the footer keeps its title, which then reads "Info"
    if views.recipe and getDetailValue(menu, item, "recipe") ~= nil then
        footer = views.recipe == "info"
        if views.recipe == "info" then
            sceneWriter:WriteBool("RecipeFooterVisible", true)
            sceneWriter:WriteInt("RecipeTitle", 1)
        end
    end

    -- The divider shows whenever the footer has anything in it, as in the game's own
    -- shops. The business panel brings its own divider (left from its cut price), so
    -- the scene's stays off
    sceneWriter:WriteBool("FooterVisible", footer)
    sceneWriter:WriteBool("SplitterVisible", (anyShown or shown.tooltip == true) and not shown.business)
    sceneWriter:WriteBool("StatsVisible", shown.horseStats or shown.horseInfo or shown.vehicleStats or shown.vehicleDescription)
    sceneWriter:WriteBool("AltHorseStats", views.horse == "info")
    sceneWriter:WriteBool("AltVehicleStats", views.vehicle == "description")
    sceneWriter:WriteBool("WeaponStatsVisible", shown.weaponStats == true)
    sceneWriter:WriteBool("SaddleStatsVisible", shown.saddleStats == true)
    sceneWriter:WriteBool("StirrupStatsVisible", shown.stirrupStats == true)
    sceneWriter:WriteBool("ItemPriceFooterVisible", scene.grid == true and shown.price == true)
end

--- Gets the slider on the focused item, for the Adjust prompt and left/right: the
--- item's own, else the menu's. Only on scenes that show a slider.
---@param menu table The menu.
---@param item table? The focused item.
---@return table? slider Nil when the item has no slider.
local function getSlider(menu, item)
    local scene = Scenes.Get(menu.values.scene)
    if not scene.details.slider then return nil end

    local own = item and item.values.slider
    if own == false then return nil end
    if type(own) == "table" then return own end

    local menuSlider = menu.values.details and menu.values.details.slider
    if type(menuSlider) == "table" then return menuSlider end
end

--- Gets the chosen swatch of a palette item.
---@param item table? The item.
---@return table? swatch Nil when the item has no palette.
local function getSwatch(item)
    local palette = getPalette(item)
    if not palette then return nil end

    return palette.swatches[getSwatchIndex(palette)]
end

--- Gets what left and right adjust on an item, in order of precedence.
---@param menu table The menu.
---@param item table? The item.
---@return string? kind "options", "range", "toggle", "palette", "slider" or
--- "quantity"; nil when nothing adjusts.
local function getAdjustKind(menu, item)
    local kind = Values.GetKind(item)
    if kind and kind ~= "input" then return kind end
    if getPalette(item) then return "palette" end
    if getSlider(menu, item) then return "slider" end
    if State.GetQuantity(item) then return "quantity" end
end

--- Checks whether the item or the menu has a handler.
---@param menu table The menu.
---@param item table? The item.
---@param name string The handler key, such as "onSelect".
---@return boolean
local function hasHandler(menu, item, name)
    return item and type(item.values[name]) == "string" or type(menu.values[name]) == "string"
end

--- Checks whether Toggle switches an item's price between cash and gold: the price
--- can convert and neither the item nor the menu handles Toggle or sets its prompt.
---@param menu table The menu.
---@param item table? The item.
---@return boolean
local function isConvertible(menu, item)
    if not State.CanConvert(item) or hasHandler(menu, item, "onToggle") then return false end

    local itemPrompts = item.values.prompts
    local menuPrompts = menu.values.prompts
    if type(itemPrompts) == "table" and itemPrompts.toggle ~= nil then return false end
    return not (type(menuPrompts) == "table" and menuPrompts.toggle ~= nil)
end

--- Checks whether Select does anything on an item: a handler, a menu to open, or a
--- toggle or input to change.
---@param menu table The menu.
---@param item table? The item.
---@return boolean
local function isSelectable(menu, item)
    return hasHandler(menu, item, "onSelect") or (item and type(item.values.opens) == "string") or Values.IsSelectable(item)
end

--- Checks whether a row's chosen option, the row or its menu sets a prompt.
---@param menu table The menu.
---@param item table The row's item.
---@param name string The prompt name.
---@return boolean set Whether any of them sets it.
local function isPromptSet(menu, item, name)
    local option = State.GetOption(item)
    local optionPrompts = type(option) == "table" and option.prompts
    if type(optionPrompts) == "table" and optionPrompts[name] ~= nil then return true end
    if type(item.values.prompts) == "table" and item.values.prompts[name] ~= nil then
        return true
    end
    return type(menu.values.prompts) == "table" and menu.values.prompts[name] ~= nil
end

--- Checks whether Option puts a value row back on its default: the row has changed
--- from its default, and neither a handler nor a prompt of the row, its chosen
--- option or the menu takes Option.
---@param menu table The menu.
---@param item table? The item.
---@return boolean
local function isResettable(menu, item)
    if not Values.IsChanged(item) or hasHandler(menu, item, "onOption") then return false end
    if isPromptSet(menu, item, "option") then return false end

    return item.values.prompts ~= false
end

-- The view groups Info switches by itself, with the game's label for each view:
-- the label names the view a press switches to. Option does the same for the two
-- lists of a recipe
local DEFAULT_TOGGLES <const> = {
    info = {
        horse = { stats = "SHOP_INFO", info = "SHOP_STATS" },
        vehicle = { stats = "SHOP_INFO", description = "SHOP_STATS" },
        effects = { effects = "SHOP_INFO", info = "SHOP_STATS" },
        recipe = { recipe = "SHOP_INFO", info = "SHOP_RECIPE" },
    },
    option = {
        recipeList = { entries = "SHOP_BUYER", buyers = "SHOP_RECIPE" },
    },
}

--- Gets the view group a prompt switches by itself on the focused item, as the
--- game's shops do: Info on a scene with a view group, Option between a recipe's
--- lists, when the item has data for both views and neither the item nor the menu
--- handles the prompt. Off with the menu's autoToggle = false.
---@param menu table The menu.
---@param item table? The focused item.
---@param name string The prompt name, such as "info".
---@return string? group The view group, nil when the prompt switches none.
---@return string? label The game's label key for the view a press switches to.
local function getDefaultToggle(menu, item, name)
    local toggles = DEFAULT_TOGGLES[name]
    if not toggles or menu.values.autoToggle == false then return nil end
    if hasHandler(menu, item, "on" .. Util.Capitalize(name)) then return nil end

    for _, group in ipairs(Scenes.Get(menu.values.scene).views) do
        local labels = toggles[group]
        local views = Keys.VIEWS[group]
        local hidden = group == "recipeList" and State.GetView(menu, item, "recipe") ~= "recipe"
        if labels and not hidden and State.HasViewData(menu, item, group, views[1]) and State.HasViewData(menu, item, group, views[2]) then
            return group, labels[State.GetView(menu, item, group)]
        end
    end
end

--- Gets the prompt that already switches a view group by itself on an item, as
--- getDefaultToggle reads it.
---@param menu table The menu.
---@param item table? The item.
---@param group string The view group.
---@return string? name The prompt name, such as "info"; nil when none does.
function Render.GetAutoTogglePrompt(menu, item, group)
    for name in pairs(DEFAULT_TOGGLES) do
        if getDefaultToggle(menu, item, name) == group then return name end
    end
end

--- Gets the prompt that opens the keyboard to type a value on a row, as Type:
--- Select when nothing else uses it, else Option when nothing else uses it and the
--- row has no default to restore. A range row has it, and an options row with
--- Config.typeInOptions options or more; typeIn turns it on or off.
---@param menu table The menu.
---@param item table? The row's item.
---@return string? name "select" or "option"; nil when the row has no Type prompt.
local function getTypePrompt(menu, item)
    if not item or List.IsCoreRow(item) or item.values.prompts == false then return nil end

    local kind = Values.GetKind(item)
    local typeIn = item.values.typeIn
    if typeIn == nil then
        typeIn = menu.values.typeIn
    end

    if typeIn == false or (kind ~= "range" and kind ~= "options") then return nil end
    if kind == "options" and typeIn ~= true and #item.values.options < (Config.typeInOptions or math.huge) then
        return nil
    end

    local selectUsed = isSelectable(menu, item) or Picks.IsPickable(menu, item) or isPromptSet(menu, item, "select") or item.values.owned == true
    if not selectUsed then return "select" end

    local optionUsed = hasHandler(menu, item, "onOption") or isPromptSet(menu, item, "option") or item.values.default ~= nil
    if not optionUsed and not getDefaultToggle(menu, item, "option") then return "option" end
end

--- Gets the prompts of an item's chosen swatch, else of its chosen option.
---@param item table? The item.
---@return table? prompts Nil when neither has a prompts table.
local function getChoicePrompts(item)
    local swatch = getSwatch(item)
    if swatch and type(swatch.prompts) == "table" then return swatch.prompts end

    local option = State.GetOption(item)
    if type(option) == "table" and type(option.prompts) == "table" then return option.prompts end
end

--- Gets the game's label for Back: Exit on the first menu, else Back.
---@return any label
local function getBackLabel()
    return Util.GetGameText(Nav.IsFirst() and "IB_EXIT" or "IB_BACK")
end

--- Gets the label for Select on an item: its value's, else the game's Select.
---@param item table? The item.
---@return any label
local function getSelectLabel(item)
    return Values.GetSelectLabel(item) or Util.GetGameText("IB_SELECT")
end

--- Gets a prompt's state while its menu, or its focused row, is busy. Every
--- prompt but Back hides: at once on a cancelable one, where Back reads Cancel,
--- else once it has lasted its showDelayMs, and on a busy menu that can't be
--- canceled Back hides too.
---@param menu table The menu.
---@param item table? The focused item.
---@param name string The prompt name.
---@return boolean decided Whether being busy decides the prompt's state.
---@return table? state The state when decided; nil hides the prompt.
local function getBusyPromptState(menu, item, name)
    local menuBusy = NativeShop.Busy.GetMenu(menu.key)
    local busy = menuBusy or NativeShop.Busy.GetRow(menu, item)
    if not busy then return false, nil end

    if busy.cancel then
        if name ~= "back" then return true, nil end
        return true, { label = busy.cancel, enabled = true, visible = true }
    end

    -- Until a busy state that can't be canceled shows, the prompts stay as they
    -- were, though presses are ignored
    if NativeShop.Busy.IsShown(busy) and (name ~= "back" or menuBusy) then return true, nil end
    return false, nil
end

--- Gets the core's own value for a prompt nothing sets: Retry after a failed
--- server call, Select only where it does something, Adjust where left and right
--- do, and the prompts that type, reset, convert or switch views by themselves.
---@param menu table The menu.
---@param item table? The focused item.
---@param name string The prompt name.
---@param retry boolean Whether the prompt is a Retry.
---@return any value Nil when the core shows nothing for it.
local function getDefaultPromptValue(menu, item, name, retry)
    if retry then return Util.GetGameText("IB_RETRY") end
    if name == "select" and Picks.IsPickable(menu, item) then
        return Util.GetGameText("IB_SELECT")
    end
    if name == "select" and isSelectable(menu, item) then return getSelectLabel(item) end
    if getTypePrompt(menu, item) == name then return Util.GetText("values.type") end
    if name == "back" then return getBackLabel() end
    if name == "adjust" and (getAdjustKind(menu, item) or hasHandler(menu, item, "onAdjust")) then
        return Util.GetGameText("IB_ADJUST")
    end

    if name == "option" and isResettable(menu, item) then
        return Util.GetGameText("MO_RDF_SINGLE")
    end
    if name == "toggle" and isConvertible(menu, item) then
        return State.GetCurrency(item) == "gold" and Util.GetText("prices.useCash") or Util.GetGameText("SHOP_USE_GOLD")
    end

    local _, label = getDefaultToggle(menu, item, name)
    if label then return Util.GetGameText(label) end
end

--- Finds a prompt's value on the focused item: the chosen swatch's or option's,
--- the item's, then the menu's, else the core's default.
---@param menu table The menu.
---@param item table? The focused item.
---@param name string The prompt name.
---@param choicePrompt any The chosen swatch's or option's value for the prompt.
---@param retry boolean Whether the prompt is a Retry.
---@return any value Nil when the prompt is hidden.
local function findPromptValue(menu, item, name, choicePrompt, retry)
    -- Read the item's value, then let the chosen swatch's or option's come first
    local itemPrompts = item and item.values.prompts
    local promptValue
    if itemPrompts == false then
        if name ~= "back" and not retry then return nil end
    elseif type(itemPrompts) == "table" then
        promptValue = itemPrompts[name]
    end

    if choicePrompt ~= nil and itemPrompts ~= false then
        promptValue = choicePrompt
    end

    -- Show only their own prompts and Back on the core's own rows
    if promptValue == nil and name ~= "back" and List.IsCoreRow(item) then return nil end

    -- Hide Select on something owned unless the item itself says what Select does
    if name == "select" and promptValue == nil and not retry and item and item.values.owned == true then
        return nil
    end

    -- Fall back on the menu's value, then the core's
    if promptValue == nil and type(menu.values.prompts) == "table" then
        promptValue = menu.values.prompts[name]
    end

    if promptValue == nil then
        promptValue = getDefaultPromptValue(menu, item, name, retry)
    end

    return promptValue
end

--- Gets the label of a prompt whose value gives none.
---@param item table? The focused item.
---@param name string The prompt name.
---@return any label Empty for a prompt the core has no label for.
local function getFallbackLabel(item, name)
    if name == "back" then return getBackLabel() end
    if name == "select" then return getSelectLabel(item) end
    if name == "adjust" then return Util.GetGameText("IB_ADJUST") end
    return ""
end

--- Grays a prompt out on the focused item where a disabled item, a denied
--- permission or a locked swatch does not allow what it does. Every check runs,
--- as a permission read warns when it isn't set.
---@param menu table The menu.
---@param item table? The focused item.
---@param name string The prompt name.
---@param state table The prompt's state, changed in place.
---@param choicePrompt any The chosen swatch's or option's value for the prompt.
local function grayOutPrompt(menu, item, name, state, choicePrompt)
    -- Gray out what a disabled item or a blocked option does not allow
    local acts = name == "select" or name == "option" or name == "toggle"
    if acts and (State.IsDisabled(menu, item) or State.GetBlockedOption(menu, item)) then
        state.enabled = false
    end

    -- A disabled value row keeps its value, so Adjust grays out unless onAdjust still
    -- runs
    if name == "adjust" and Values.GetKind(item) and State.IsDisabled(menu, item) and not hasHandler(menu, item, "onAdjust") then
        state.enabled = false
    end

    -- A denied permission on the row or the prompt grays it out; on the row, every
    -- prompt but Back, so nothing about the row can change
    if name ~= "back" and State.GetDeniedPermission(menu, item) then
        state.enabled = false
    end

    if state.permission and not NativeShop.Permissions.IsAllowed(State.GetKey(menu.owner, state.permission)) then
        state.enabled = false
    end

    -- A locked swatch grays out Select unless the swatch says otherwise
    local swatch = getSwatch(item)
    if name == "select" and swatch and swatch.locked == true and choicePrompt == nil then
        state.enabled = false
    end
end

--- Gets the state of one prompt for the focused item: item prompts over menu
--- prompts over defaults.
---@param menu table The menu.
---@param item table? The focused item.
---@param name string The prompt name, such as "select".
---@param ownBack boolean? Whether to read Back's own state, without the label a
--- held Back shows over it.
---@return table? state The normalized prompt (label, enabled, visible); nil when
--- it is hidden.
local function getPromptState(menu, item, name, ownBack)
    -- Let a busy menu or row decide first
    local decided, busyState = getBusyPromptState(menu, item, name)
    if decided then return busyState end

    -- Show Back's label override, such as "Closing" while it is held
    if name == "back" and Render.backLabel and not ownBack then
        return { label = Render.backLabel, enabled = true, visible = true }
    end

    -- Find the prompt's value, turned into Retry after a server call it made failed
    local choicePrompts = getChoicePrompts(item)
    local choicePrompt = choicePrompts and choicePrompts[name]
    local retry = Results.GetRetry(menu, item, name) ~= nil
    local promptValue = findPromptValue(menu, item, name, choicePrompt, retry)

    -- Hide Modify on scenes with tabs, which take its buttons
    local state = Prompts.Normalize(promptValue)
    if not state then return nil end
    if name == "modify" and Scenes.Get(menu.values.scene).tabs then return nil end

    if retry then
        state.label = Util.GetGameText("IB_RETRY")
    end

    -- Hold Select on a costly price unless the prompt says whether to hold
    local holdSet = type(promptValue) == "table" and not Util.IsText(promptValue) and promptValue.hold ~= nil
    if name == "select" and not holdSet and State.IsCostly(item) then
        state.hold = true
    end

    if state.label == nil then
        state.label = getFallbackLabel(item, name)
    end

    grayOutPrompt(menu, item, name, state, choicePrompt)

    -- The core's own currency and view switches neither use nor wait for a cooldown
    local free = not hasHandler(menu, item, "on" .. Util.Capitalize(name)) and ((name == "toggle" and isConvertible(menu, item)) or getDefaultToggle(menu, item, name) ~= nil)
    if free then
        state.free = true
    elseif Cooldowns.GetRemaining(menu, item and item.id, name) > 0 then
        state.enabled = false
    end

    return state
end

Render.GetPromptState = getPromptState

--- Gets the key and extra prompts for the focused item, in order: every name beyond
--- the seven in its swatch's, its own or the menu's prompts that is shown. A key
--- prompt has its fixed control; an extra's comes from the first table that gives
--- one, so an item can relabel or gray out an extra its menu defines.
---@param menu table The menu.
---@param item table? The focused item.
---@return table[] extras The extra prompts, each with name, control, label,
--- enabled, hold and order.
local function getExtraPrompts(menu, item)
    if List.IsCoreRow(item) then return {} end

    local busy = getBusy(menu, item)
    if busy and (busy.cancel or NativeShop.Busy.IsShown(busy)) then return {} end

    local sources = {}
    local choicePrompts = getChoicePrompts(item)
    if choicePrompts then
        sources[#sources + 1] = choicePrompts
    end

    if item and type(item.values.prompts) == "table" then
        sources[#sources + 1] = item.values.prompts
    end

    if type(menu.values.prompts) == "table" then
        sources[#sources + 1] = menu.values.prompts
    end

    return Extras.Collect(sources, Prompts.IsExtra, function(name)
        local state = getPromptState(menu, item, name)
        if state and Prompts.GetKeyControl(name) then
            state.control = Prompts.GetKeyControl(name)
        end

        return state
    end, function(name)
        Util.DebugWarn(menu.owner, ("Extra prompt '%s' has no control. Not showing it."):format(name), Util.GetWhere(menu.key, item and item.id, "prompts"))
    end)
end

-- The controls a script prompt draws on while the player can walk, on keyboard and
-- pad alike. The mouse wheel, INPUT_WHISTLE and INPUT_RELOAD draw on keyboard only
local WALKING_CONTROLS <const> = {
    INPUT_GAME_MENU_TAB_LEFT_SECONDARY = true,
    INPUT_GAME_MENU_TAB_RIGHT_SECONDARY = true,
}

--- Warns once per menu in a session about its extra prompts that may not draw while
--- the player can walk, as the walking control context doesn't reach their keys.
---@param session table The session.
local function warnWalkingExtras(session)
    local menu = getCurrentMenu()
    if not menu then return end

    session.walkingExtrasWarned = session.walkingExtrasWarned or {}
    if session.walkingExtrasWarned[menu.key] then return end

    local hidden = {}
    for _, extra in ipairs(Extras.shown) do
        if not WALKING_CONTROLS[extra.control] then
            hidden[#hidden + 1] = extra.name
        end
    end

    if #hidden == 0 then return end

    session.walkingExtrasWarned[menu.key] = true
    Util.DebugWarn(menu.owner, ("Extra prompts that may not draw while the player can walk (allowWalking): %s. Z and X (secondaryLeft, secondaryRight) draw."):format(table.concat(hidden, ", ")), Util.GetWhere(menu.key, nil, "prompts"))
end

--- Writes every prompt for the focused item, the extra ones too.
function Render.WritePrompts()
    local menu = getCurrentMenu()
    if not menu then return end

    for _, name in ipairs(Prompts.order) do
        Prompts.Write(name, getPromptState(menu, Render.focused, name))
    end

    Extras.Show(getExtraPrompts(menu, Render.focused))
end

--- Gets a swatch's name as a label.
---@param swatch table? The swatch.
---@return any label The label, empty without a swatch.
local function getSwatchName(swatch)
    return Bind.GetLabel(swatch and swatch.name or "")
end

--- Writes the palette strip's index, name and arrows for the chosen swatch.
---@param palette table The palette.
local function writePaletteIndex(palette)
    local swatchCount = #palette.swatches
    local value = getSwatchIndex(palette)
    Bind.WriteInt("GenericShop.currentPaletteIndex", value - 1)
    Bind.Set("GenericShop.ItemPaletteItemName", "label", getSwatchName(palette.swatches[value]))
    Bind.WriteBool("GenericShop.Scene.SliderLeftArrowEnabled", value > 1)
    Bind.WriteBool("GenericShop.Scene.SliderRightArrowEnabled", value < swatchCount)
end

--- Writes the palette strip on the palette scene, in the order the UI needs: index,
--- count, name and arrows, then the swatches, then uiPaletteVisible. The swatches
--- are rebuilt only when they differ from what is shown; otherwise only the index
--- is written.
function Render.WritePalette()
    local menu = getCurrentMenu()
    if not menu or not Scenes.Get(menu.values.scene).palette then return end

    local palette = getPalette(Render.focused)
    if not palette then
        if Render.strip ~= false then
            Bind.Set("GenericShop.uiPaletteVisible", "bool", false)
            Render.strip = false
        end

        return
    end

    if Render.strip and Util.IsEqual(Render.strip, palette.swatches) then
        writePaletteIndex(palette)
        return
    end

    local swatchCount = #palette.swatches
    local value = getSwatchIndex(palette)
    Bind.Set("GenericShop.currentPaletteIndex", "int", value - 1)
    Bind.Set("GenericShop.paletteItemCount", "int", swatchCount)
    Bind.Set("GenericShop.ItemPaletteItemName", "label", getSwatchName(palette.swatches[value]))
    Bind.Set("GenericShop.Scene.SliderLeftArrowEnabled", "bool", value > 1)
    Bind.Set("GenericShop.Scene.SliderRightArrowEnabled", "bool", value < swatchCount)

    -- Rebuild the swatches, then show the strip
    local listPath = "GenericShop.ItemPaletteList"
    Bind.ClearList(listPath)
    Bind.Remove("GenericShop.ItemPaletteEntries")
    for swatchIndex, swatch in ipairs(palette.swatches) do
        local path = "GenericShop.ItemPaletteEntries.paletteEntry_" .. swatchIndex
        Bind.GetContainer(path)
        local swatchWriter = Bind.CreateWriter(path)
        swatchWriter:WriteBool("visible", true)
        swatchWriter:WriteImage(nil, "textureDictionary", "texture", Swatches.Resolve(swatch))
        swatchWriter:WriteBool("uiItemNew", swatch.new == true)
        swatchWriter:WriteBool("owned", swatch.owned == true)
        swatchWriter:WriteBool("equipped", swatch.equipped == true)
        swatchWriter:WriteBool("locked", swatch.locked == true)
        swatchWriter:WriteBool("itemEnabled", swatch.enabled ~= false)
        swatchWriter:WriteLabel("itemName", swatch.name or "")
        Bind.Insert(listPath, path, "GSUI_PALETTE_SWATCH_ITEM")
    end

    Bind.Set("GenericShop.uiPaletteVisible", "bool", true)
    Render.strip = Util.Copy(palette.swatches)
end

--- Writes everything that follows the focused item: details, prompts and the
--- palette strip.
local function writeFocused()
    Render.WriteDetails()
    Render.WritePrompts()
    Render.WritePalette()
end

Render.WriteFocused = writeFocused

-- ===================================================================
-- Focus
-- ===================================================================

--- Gets the id the current focus is remembered by (see List.GetFocusRef).
---@return any? ref An item id or a 1-based position.
function Render.GetFocusRef()
    return List.GetFocusRef(Render.focus)
end

--- Marks the focused row as the one that opened a menu whose items builder failed:
--- its tooltip says so until the player leaves its menu.
function Render.MarkFailed()
    local menu = getCurrentMenu()
    if not menu or not Render.focused then return end

    Results.Show(menu, Render.focused.id, false, Util.GetText("menus.failed"))
end

-- How many contexts a menu remembers focus for; past it, the one used longest ago
-- is forgotten
local MAX_FOCUS_CONTEXTS <const> = 50

-- Counts focus memory uses, to know which context was used longest ago
local focusUses = 0

--- Gets where a menu remembers focus for a context: the menu itself without a
--- context, else its memory for that context.
---@param menu table The menu.
---@param context any The context the menu was gone to with.
---@param create boolean? Creates the context's memory when there is none yet.
---@return table? memory { focus, tabFocus }; nil for a context with none, unless
--- create is set.
local function getFocusMemory(menu, context, create)
    if context == nil then return menu end

    local key = Util.GetValueKey(context)
    local memory = menu.contextFocus[key]
    if not memory and create then
        -- Forget the context used longest ago when the menu remembers too many
        local count = 0
        local oldestKey = nil
        for otherKey, other in pairs(menu.contextFocus) do
            count = count + 1
            if not oldestKey or other.usedAt < menu.contextFocus[oldestKey].usedAt then
                oldestKey = otherKey
            end
        end

        if count >= MAX_FOCUS_CONTEXTS then
            menu.contextFocus[oldestKey] = nil
        end

        memory = { tabFocus = {} }
        menu.contextFocus[key] = memory
    end

    if memory then
        focusUses = focusUses + 1
        memory.usedAt = focusUses
    end

    return memory
end

--- Gets the context of the menu on screen.
---@param menu table The menu.
---@return any context Nil when the menu is not on screen or has none.
local function getShownContext(menu)
    local session = Nav.session
    if not session or not session.current or session.current.key ~= menu.key then return nil end
    return session.current.context
end

--- Remembers the current focus on the menu on screen, and on its current tab, for
--- the context it was gone to with.
---@param menu table The menu.
local function rememberFocus(menu)
    local memory = getFocusMemory(menu, getShownContext(menu), true)
    local ref = List.GetFocusRef(Render.focus)
    memory.focus = ref
    local tab = State.GetCurrentTab(menu)
    if tab ~= nil then
        memory.tabFocus[tab] = ref
    end
end

--- Takes a focus move to a 0-based index (from the UI, or from script with move =
--- true). When the focused item changes, writes what follows it and runs blur, then
--- focus.
---@param index number The 0-based index, clamped to the list.
---@param move boolean? Whether to move the UI's focus there too.
function Render.SetFocus(index, move)
    local menu = getCurrentMenu()
    if not menu then return end

    if List.count > 0 then
        index = Util.Clamp(math.floor(index), 0, List.count - 1)
    else
        index = 0
    end

    if move then
        List.Focus(index)
    end

    -- Take the new focus, then write and run events only when the item changed
    local previousItem = Render.focused
    local previousIndex = Render.focus
    local item = List.GetEntry(index)
    Render.focus = index
    Render.focused = item
    rememberFocus(menu)
    local same = index == previousIndex and (item and item.id) == (previousItem and previousItem.id)
    if not same then
        writeFocused()
        if previousItem then
            runFocusEvent(menu, previousItem, previousIndex, false)
        end

        runFocusEvent(menu, item, index, true)
    end
end

--- Moves focus to an item id or 1-based position, on screen when the menu is shown;
--- otherwise the menu remembers it for when it shows.
---@param menu table The menu.
---@param ref any An item id or a 1-based position.
function Render.MoveFocusTo(menu, ref)
    if Nav.GetCurrentKey() == menu.key and List.menu == menu then
        local index = List.GetIndex(ref)
        if index then
            Render.SetFocus(index, true)
        end
    else
        menu.focus = ref
        local tab = State.GetCurrentTab(menu)
        if tab ~= nil then
            menu.tabFocus[tab] = ref
        end
    end
end

-- ===================================================================
-- Pages
-- ===================================================================

--- Takes the page the session asked for, else the menu on screen again, and
--- clears the request.
---@param session table The session.
---@return table? pending The page: key, focus, context, history and rebuild; nil
--- when there is none.
local function takePendingPage(session)
    local pending = session.pending
    if not pending and session.current then
        pending = {
            key = session.current.key,
            focus = Render.GetFocusRef(),
            context = session.current.context,
            history = session.current.history,
            rebuild = true,
        }
    end

    session.pending = nil
    session.requested = nil
    session.requestedAt = nil
    return pending
end

--- Leaves the menu shown before a page is built: remembers its focus, runs blur on
--- its focused item and, when another menu comes, leaves it.
---@param previousMenu table The menu shown before.
---@param menu table The menu built now.
---@param same boolean Whether the two are the same menu.
local function leaveShownMenu(previousMenu, menu, same)
    rememberFocus(previousMenu)
    if Render.focused then
        runFocusEvent(previousMenu, Render.focused, Render.focus, false)
    end

    if not same then
        Render.Leave(previousMenu, menu)
    end
end

--- Finds the focus of a page being built: the one asked for, else the tab's, else
--- the menu's, remembered for the context; a context the menu has no memory for
--- yet starts from the menu's own.
---@param menu table The menu.
---@param pending table The page asked for.
---@return any ref The id of the row to focus.
local function getBuildFocusRef(menu, pending)
    local memory = getFocusMemory(menu, pending.context) or menu
    local ref = pending.focus
    if ref == nil and State.GetTabs(menu) then
        ref = memory.tabFocus[State.GetCurrentTab(menu)]
    end

    if ref == nil then
        ref = memory.focus
    end

    return ref
end

--- Writes a page: asks for the menu's scene, then writes its header, tabs, focus,
--- palette strip and focused item in the same frame.
---@param menu table The menu.
---@param index integer The 0-based focused index.
local function writePage(menu, index)
    -- Ask for the scene
    local scene = Scenes.Get(menu.values.scene)
    if not Nav.RequestTransition(scene.key) then
        local details = Util.GetWhere(menu.key)
        details[#details + 1] = { "Scene", scene.key }
        Util.Warn("The shop's UI did not accept the menu's scene. The menu may show the previous scene's layout.", details)
    end

    -- Write the header, the tab bar and the focus
    local tabs = State.GetTabs(menu)
    writeHeader(menu)
    Render.tabSignature = State.GetTabSignature(menu)
    local tabIndex = tabs and State.GetTabIndex(menu) - 1 or 0
    Bind.Set("GenericShop.CategoryCount", "int", tabs and #tabs or 1)
    Bind.Set("GenericShop.DefaultCategoryIndex", "int", tabIndex)
    Bind.Set("GenericShop.PageFilterCurrentPageIndex", "int", tabIndex)
    Bind.ForceSet("GenericShop.ItemListEntryIndex", "int", index)

    -- Hide the palette strip until the focused item shows it, then write that item
    if scene.palette then
        Bind.Set("GenericShop.uiPaletteVisible", "bool", false)
        Render.strip = false
    end

    if menu.values.swatches == "open" and not menu.lazy then
        Swatches.Preload(menu)
    end

    writeFocused()
end

--- Builds the pending page, or the current one again when nothing is pending. Its
--- data is written right after the scene transition is requested, in the same
--- frame.
function Render.Build()
    local session = Nav.session
    local pending = takePendingPage(session)
    if not pending then return end

    local menu = State.GetMenu(pending.key)
    if not menu then
        Util.Warn(("Menu '%s' no longer exists. Closing the shop."):format(tostring(pending.key)))
        Nav.Close("error")
        return
    end

    -- Leave the menu shown before
    local previousMenu = session.current and State.GetMenu(session.current.key)
    local same = previousMenu == menu
    if previousMenu then
        leaveShownMenu(previousMenu, menu, same)
    end

    -- Make the menu current and build its items
    local first = session.current == nil
    session.current = { key = menu.key, context = pending.context, history = pending.history }
    Nav.ApplyMenuOptions(session)
    if Results.key ~= menu.key then
        Results.Forget()
    end

    Picks.OnShown(session, pending)

    local failed = false
    if menu.builder and not pending.rebuild and not pending.built then
        failed = not NativeShop.Bridge.Build(menu, pending.context)
    end

    if pending.tab ~= nil then
        menu.tab = pending.tab
    end

    List.Prepare(menu)

    -- Focus the item found, once a builder that waits returns too
    local ref = getBuildFocusRef(menu, pending)
    if menu.loading then
        menu.loadingFocus = ref
    end

    local index = List.GetIndex(ref) or List.GetFirstAvailable()
    Render.focus = index
    Render.focused = List.GetEntry(index)
    Render.written = {}
    Render.strip = nil
    Render.dirty = { rows = {} }
    writePage(menu, index)

    -- Run the enter, open and focus events
    if not same then
        enterMenu(menu, previousMenu)
    end

    if first then
        NativeShop.Bridge.Emit(menu.owner, "open", { menu = menu.key })
    end

    if Render.focused then
        runFocusEvent(menu, Render.focused, index, true)
    end

    -- Mark the row the player comes back to from a menu that failed, or leave one that
    -- failed now
    if pending.markFailed then
        Render.MarkFailed()
    end

    if failed then
        Nav.LeaveFailed()
    end
end

--- Switches the tab for the player. The UI writes the new tab index itself; the
--- direction is used only when that index cannot be read.
---@param direction integer? 1 or -1.
local function switchTab(direction)
    local menu = getCurrentMenu()
    local tabs = menu and State.GetTabs(menu)
    if not tabs then return end

    local index = Bind.ReadInt("GenericShop.PageFilterCurrentPageIndex")
    if type(index) ~= "number" or index < 0 or index >= #tabs then
        index = Util.Wrap(State.GetTabIndex(menu) + (direction or 1), #tabs) - 1
    end

    -- Leave the focused item on the old tab
    local previous = State.GetCurrentTab(menu)
    rememberFocus(menu)
    if Render.focused then
        runFocusEvent(menu, Render.focused, Render.focus, false)
    end

    -- Switch the tab and write its rows, then run the tab and focus events
    menu.tab = tabs[index + 1].id
    writeHeader(menu)
    List.Prepare(menu)
    local memory = getFocusMemory(menu, getShownContext(menu)) or menu
    local focusIndex = List.GetIndex(memory.tabFocus[menu.tab]) or List.GetFirstAvailable()
    Render.focus = focusIndex
    Render.focused = List.GetEntry(focusIndex)
    List.Reset()
    writeFocused()
    Render.RunTabEvent(menu, previous)
    if Render.focused then
        runFocusEvent(menu, Render.focused, focusIndex, true)
    end
end

--- Runs onTab and emits the "tab" event, for the player's switches and the
--- script's.
---@param menu table The menu.
---@param previous any The tab id before the switch.
function Render.RunTabEvent(menu, previous)
    local event = createEvent(menu)
    event.tab = State.GetCurrentTab(menu)
    event.previous = previous
    runMenuEvent(menu, "onTab", "tab", event)
end

--- Runs the tab event when the script switches a menu's tab. state.lua calls it.
---@param menu table The menu.
---@param previous any The tab id before the switch.
State.OnTabChange = function(menu, previous)
    Render.RunTabEvent(menu, previous)
end

-- ===================================================================
-- Prompts & Adjustables
-- ===================================================================

--- Checks whether Back does anything: not while its prompt is hidden or grayed out
--- (holding it to close still works, unless holdToClose is off). Input.lua asks it
--- too, so the player's own Hold to Close Off never leaves them without a way out.
---@return boolean
function Render.IsBackAllowed()
    local menu = getCurrentMenu()
    if not menu then return true end

    local state = getPromptState(menu, List.GetEntry(Render.focus), "back", true)
    return state ~= nil and state.enabled
end

--- Gets the 0-based index of the row a prompt press acts on. A prompt on a palette
--- row carries the swatch's index, not the row's, so it acts on the focused row.
---@param selectEvent table The select event: prompt and index.
---@return integer index
local function takePressedIndex(selectEvent)
    local index = selectEvent.index
    if index == nil or index < 0 or getPalette(List.GetEntry(Render.focus)) then
        return Render.focus
    end

    -- Let focus follow the row the player pressed first, so the handler, the row's
    -- details and any refresh after it all agree on that row
    if index ~= Render.focus and index < List.count then
        Render.SetFocus(index)
    end

    return index
end

--- Acts on a prompt press: flips a toggle row or edits an input row, else runs the
--- item's handler, else opens its menu, else the menu's handler or a view toggle.
---@param menu table The menu.
---@param item table? The pressed item.
---@param index integer A 0-based index.
---@param name string The prompt name.
---@param event table The press's event.
---@param state table The prompt's state.
local function actOnPress(menu, item, index, name, event, state)
    local handler = "on" .. Util.Capitalize(name)
    local busy = NativeShop.Busy.Resolve(menu, item, state)
    if name == "select" and Values.IsSelectable(item) then
        local createRowEvent = function()
            return createEvent(menu, item, index)
        end

        if Values.GetKind(item) == "toggle" then
            Values.Adjust(menu, item, 1, createRowEvent)
        else
            Values.Edit(menu, item, createRowEvent)
        end
    elseif name == "option" and isResettable(menu, item) then
        Values.Reset(menu, item, function()
            return createEvent(menu, item, index)
        end)
    elseif getTypePrompt(menu, item) == name then
        Values.TypeIn(menu, item, function(current, row, value)
            Render.MoveTo(current, row, value)
        end)
    elseif item and type(item.values[handler]) == "string" then
        NativeShop.Bridge.RunHandler(menu.owner, item.values[handler], event, busy and NativeShop.Busy.Start(menu.owner, busy) or nil, nil, name)
    elseif name == "select" and item and type(item.values.opens) == "string" then
        Nav.GoTo(State.GetKey(menu.owner, item.values.opens))
    elseif name == "toggle" and isConvertible(menu, item) then
        State.SwitchCurrency(item)
        Render.Mark(menu, item, { row = true, details = true, prompts = true })
    elseif not runMenuHandler(menu, handler, event, busy, name) then
        local group = getDefaultToggle(menu, item, name)
        local previous, view
        if group then
            previous, view = State.ToggleView(menu, item, group)
        end

        if view then
            Render.ApplyViewChange(menu, item, group, previous, view)
        end
    end
end

--- Presses a prompt: runs the item's handler, else opens its menu (Select only),
--- else runs the menu's handler, then emits "prompt". Nothing happens while the
--- prompt is grayed out or the item is disabled.
---@param selectEvent table The select event: index (-1 for the focused row),
--- prompt hash, direction.
local function pressPrompt(selectEvent)
    local menu = getCurrentMenu()
    if not menu then return end

    local name = PROMPT_OF[selectEvent.prompt]
    if not name then return end

    -- Exit if the prompt is grayed out or the item is disabled
    local index = takePressedIndex(selectEvent)
    local item = List.GetEntry(index)
    if name ~= "back" and getBusy(menu, item) then return end

    local state = getPromptState(menu, item, name)
    if not state or not state.enabled then return end

    local acts = name == "select" or name == "option" or name == "toggle"
    if acts and (State.IsDisabled(menu, item) or State.GetBlockedOption(menu, item)) then return end

    -- Let the search and the sort handle their own rows; Loading and Empty are
    -- disabled
    if List.IsCoreRow(item) then
        Search.Press(menu, item, name)
        return
    end

    -- Clear the row's last result, so what this press does shows on its own
    local retry = Results.GetRetry(menu, item, name)
    if item then
        Results.Clear(menu, item.id)
    end

    local event = createItemEvent(menu, item, index)
    if name == "modify" then
        event.direction = selectEvent.direction or 1
    end

    -- Let the "before" handlers cancel the press
    local promptEvent = Util.Copy(event)
    promptEvent.prompt = name
    if not NativeShop.Bridge.Check(menu.owner, "prompt", promptEvent) then return end

    -- Retry the server call that failed, else pick the row when the menu is a
    -- picker, or one gone to from it, else act on the press
    if retry then
        NativeShop.Bridge.Retry(menu, item, retry)
    elseif name == "select" and Picks.IsPickable(menu, item) then
        Nav.FinishPick(Picks.GetActive(Nav.session), {
            menu = menu.key,
            item = item.id,
            index = item.lazyIndex or index + 1,
        })
    else
        Cooldowns.StartPress(menu, item, name, state)
        actOnPress(menu, item, index, name, event, state)
    end

    NativeShop.Bridge.Emit(menu.owner, "prompt", promptEvent)
end

--- Presses an extra prompt: plays SELECT, runs the item's onPrompt, else the
--- menu's, then emits "prompt". Nothing happens while the prompt is grayed out or
--- hidden, or the menu is busy.
---@param name string The extra prompt's name.
local function pressExtra(name)
    local menu = getCurrentMenu()
    if not menu or NativeShop.Busy.IsShownMenuBusy() then return end

    local item = Render.focused
    if NativeShop.Busy.GetRow(menu, item) then return end
    local state = getPromptState(menu, item, name)
    if not state or not state.enabled then return end

    -- The game plays no sound for a script prompt; its shops play SELECT for a
    -- press they take
    Util.PlaySound("SELECT")

    local retry = Results.GetRetry(menu, item, name)
    if item then
        Results.Clear(menu, item.id)
    end

    local event = createItemEvent(menu, item, Render.focus)
    event.prompt = name

    if not NativeShop.Bridge.Check(menu.owner, "prompt", Util.Copy(event)) then return end

    -- Retry the server call that failed
    if retry then
        NativeShop.Bridge.Retry(menu, item, retry)
        NativeShop.Bridge.Emit(menu.owner, "prompt", Util.Copy(event))
        return
    end

    Cooldowns.StartPress(menu, item, name, state)
    runHandler(menu, item, "onPrompt", event, NativeShop.Busy.Resolve(menu, item, state), name)
    NativeShop.Bridge.Emit(menu.owner, "prompt", Util.Copy(event))
end

--- Moves a palette row's chosen swatch for left and right, or to the swatch the
--- strip chose, and runs onChange.
---@param menu table The menu.
---@param item table The focused item.
---@param index integer A 0-based index.
---@param adjustEvent table The adjust event: delta, or absolute (a 0-based swatch
--- index).
local function adjustPalette(menu, item, index, adjustEvent)
    -- Work out the swatch the press moves to
    local palette = getPalette(item)
    local swatchCount = #palette.swatches
    local previous = getSwatchIndex(palette)
    local value
    if adjustEvent.absolute then
        value = Util.Clamp(adjustEvent.absolute + 1, 1, swatchCount)
    else
        value = Values.Step(previous, adjustEvent.delta or 0, 1, swatchCount, 1, true)
    end

    if value == previous then return end

    -- Put the strip back on the old swatch when the change is canceled, as the game
    -- moves it before we hear of it
    local showsStrip = Scenes.Get(menu.values.scene).palette
    local change = { value = value, previous = previous, option = palette.swatches[value].name }
    if not allowChange(menu, item, index, change) then
        if showsStrip then
            writePaletteIndex(palette)
        end

        return
    end

    -- Choose the swatch, then write the strip, the row and the prompts
    palette.value = value
    if showsStrip then
        writePaletteIndex(palette)
    end

    List.UpdateRow(item)
    Render.WritePrompts()
    runChangeEvent(menu, item, index, change)
end

--- Moves an options row's chosen option for left and right, and runs onChange.
---@param menu table The menu.
---@param item table The focused item.
---@param index integer A 0-based index.
---@param adjustEvent table The adjust event: delta, and noWrap to stop at the
--- ends.
local function adjustOptions(menu, item, index, adjustEvent)
    local options = item.values.options
    local previous = Values.Get(item)
    local value = Values.Step(previous, adjustEvent.delta or 0, 1, #options, 1, item.values.wrap ~= false and not adjustEvent.noWrap)
    if value == previous then return end

    local change = {
        value = value,
        previous = previous,
        option = Util.GetTextString(State.GetOptionLabel(options[value])),
    }
    if not allowChange(menu, item, index, change) then return end

    local kept = item.values.value
    item.values.value = value
    List.UpdateRow(item)
    Render.WriteDetails()
    Render.WritePrompts()
    runChangeEvent(menu, item, index, change, { previous = kept })
end

--- Moves the focused item's slider for left and right, up to what it can reach,
--- and runs onChange.
---@param menu table The menu.
---@param item table The focused item.
---@param index integer A 0-based index.
---@param adjustEvent table The adjust event: delta.
local function adjustSlider(menu, item, index, adjustEvent)
    local slider = getSlider(menu, item)
    local max = math.floor(slider.max or 10)
    local reachable = math.floor(Util.Clamp(slider.reachable or max, 1, max))
    local previous = math.floor(Util.Clamp(slider.value or 1, 1, reachable))
    local value = Values.Step(previous, adjustEvent.delta or 0, 1, reachable)
    if value == previous then return end
    if not allowChange(menu, item, index, { value = value, previous = previous }) then return end

    slider.value = value
    Render.WriteDetails()
    runChangeEvent(menu, item, index, { value = value, previous = previous })
end

--- Moves a row's quantity for left and right, within its min and max, and runs
--- onChange.
---@param menu table The menu.
---@param item table The focused item.
---@param index integer A 0-based index.
---@param adjustEvent table The adjust event: delta.
local function adjustQuantity(menu, item, index, adjustEvent)
    local quantity = State.GetQuantity(item)
    local value = Values.Step(quantity.value, adjustEvent.delta or 0, quantity.min, quantity.max)
    if value == quantity.value then return end
    if not allowChange(menu, item, index, { quantity = value, previous = quantity.value }) then
        return
    end

    item.values.quantity = Util.Assign(Util.Assign({}, item.values.quantity), { value = value })
    List.UpdateRow(item)
    Render.WriteDetails()

    -- The total decides whether Select is held and whether the price converts to gold
    Render.WritePrompts()
    runChangeEvent(menu, item, index, { quantity = value, previous = quantity.value })
end

--- Moves the row's own value for left and right (options, range, toggle, palette,
--- slider or quantity) and runs onChange. onAdjust runs afterwards, in
--- adjustFocused(); on rows with nothing to adjust only onAdjust runs.
---@param menu table The menu.
---@param item table The focused item.
---@param index integer A 0-based index.
---@param adjustEvent table The adjust event: delta, or absolute (a 0-based swatch
--- index), and noWrap to stop at the ends of options or a range that wrap.
---@param kind string "options", "range", "toggle", "palette", "slider" or
--- "quantity".
local function adjustValue(menu, item, index, adjustEvent, kind)
    if kind == "palette" then
        adjustPalette(menu, item, index, adjustEvent)
    elseif kind == "options" then
        adjustOptions(menu, item, index, adjustEvent)
    elseif kind == "range" or kind == "toggle" then
        Values.Adjust(menu, item, adjustEvent.delta or 0, function()
            return createEvent(menu, item, index)
        end, adjustEvent.noWrap)
    elseif kind == "slider" then
        adjustSlider(menu, item, index, adjustEvent)
    elseif kind == "quantity" then
        adjustQuantity(menu, item, index, adjustEvent)
    end
end

--- Moves a range or options row straight to a value the player typed, as left and
--- right would step it there: the "before" change handlers can keep the old value,
--- then onChange runs. Only while the row's menu shows.
---@param menu table The menu.
---@param item table The row's item.
---@param value any The range's number, or the option's position.
function Render.MoveTo(menu, item, value)
    if Nav.GetCurrentKey() ~= menu.key or List.menu ~= menu then return end

    local index = List.GetIndex(item.id)
    local kind = Values.GetKind(item)
    if not index or State.IsDisabled(menu, item) or State.GetDeniedPermission(menu, item) then
        return
    end

    local delta
    if kind == "range" then
        local range = Values.GetRange(item)
        delta = math.floor((value - range.value) / range.step + 0.5)
    elseif kind == "options" then
        delta = value - Values.Get(item)
    else
        return
    end

    if delta ~= 0 then
        adjustValue(menu, item, index, { delta = delta, noWrap = true }, kind)
    end
end

--- Adjusts the focused row for left and right: the row's own value moves first,
--- then onAdjust runs with the direction and "prompt" is emitted. Nothing happens
--- while Adjust is grayed out.
---@param adjustEvent table The adjust event: delta or absolute, and palette when
--- it came from the strip.
local function adjustFocused(adjustEvent)
    local menu = getCurrentMenu()
    if not menu then return end

    local item = Render.focused
    local index = Render.focus
    local state = getPromptState(menu, item, "adjust")
    if state and not state.enabled then return end
    if State.GetDeniedPermission(menu, item) then return end

    -- Let the sort and the filter move their own rows
    if item and item.coreRow == "sort" then
        Sort.Adjust(menu, adjustEvent.delta)
        return
    end

    if item and item.coreRow == "filter" then
        Filter.Adjust(menu, adjustEvent.delta)
        return
    end

    -- Work out what the press moves
    local kind = getAdjustKind(menu, item)
    if adjustEvent.palette and getPalette(item) then
        kind = "palette"
    end

    -- Keep the value of a disabled value row, as its grayed arrows show
    if Values.GetKind(item) == kind and State.IsDisabled(menu, item) then
        kind = nil
    end

    -- Let the "before" handlers cancel a left or right press, before the value moves
    local pressed = not adjustEvent.absolute and adjustEvent.delta and adjustEvent.delta ~= 0
    local direction = pressed and (adjustEvent.delta > 0 and 1 or -1) or nil
    local beforeEvent = createEvent(menu, item, index)
    beforeEvent.direction = direction
    beforeEvent.prompt = "adjust"
    if pressed and not NativeShop.Bridge.Check(menu.owner, "prompt", beforeEvent) then
        if kind == "palette" and Scenes.Get(menu.values.scene).palette then
            writePaletteIndex(getPalette(item))
        end

        return
    end

    -- Clear the row's last result, then move the row's own value
    if item then
        Results.Clear(menu, item.id)
    end

    if kind then
        adjustValue(menu, item, index, adjustEvent, kind)
    end

    if not pressed or Nav.session == nil then return end

    local event = createEvent(menu, item, index)
    event.direction = direction
    if not runHandler(menu, item, "onAdjust", event) and not kind then return end

    local promptEvent = Util.Copy(event)
    promptEvent.prompt = "adjust"
    NativeShop.Bridge.Emit(menu.owner, "prompt", promptEvent)
end

--- Applies a view change (from script or a handler): one write, then onChange with
--- group and view.
---@param menu table The menu.
---@param item table? The item, nil for a menu-wide view.
---@param group string The view group.
---@param previous any The view before the change.
---@param view any The new view.
function Render.ApplyViewChange(menu, item, group, previous, view)
    if previous == view then return end

    if Nav.GetCurrentKey() == menu.key and (item == nil or item == Render.focused) then
        Render.WriteDetails()
        Render.WritePrompts()
    end

    local index = item and List.GetIndex(item.id)
    runChangeEvent(menu, item, index, {
        group = group,
        view = view,
        value = view,
        previous = previous,
    })
end

-- ===================================================================
-- Changes from Script
-- ===================================================================

--- Marks what a change to a menu or item needs written on the next flush. state.lua
--- calls it whenever a menu or item changes.
---@param menu table The menu that changed.
---@param item table? The item that changed, nil for a change to the menu itself.
---@param touch table What changed: removed, scene, tab, shape, header, prompts,
--- details, row.
function Render.Mark(menu, item, touch)
    -- Close the shop on the next flush when a menu in the session is removed
    local dirty = Render.dirty
    if touch.removed then
        if Nav.IsUsing(menu.key) then
            dirty.removed = true
        end

        return
    end

    -- Rewrite the rows that open menus when a row elsewhere changed
    -- They may carry up its sale or new, or gray out when nothing there is available
    if Nav.GetCurrentKey() ~= menu.key then
        if (touch.row or touch.shape) and Nav.session then
            dirty.marks = true
        end

        return
    end

    -- Mark what changed on the menu on screen
    if touch.scene or touch.tab then
        dirty.scene = true
    end

    if touch.shape then
        dirty.shape = true
    end

    if touch.header then
        dirty.header = true
    end

    if touch.prompts and (item == nil or item == Render.focused) then
        dirty.prompts = true
    end

    if touch.details and (item == nil or item == Render.focused) then
        dirty.details = true
    end

    if touch.row and item then
        dirty.rows[item] = true
    end
end

--- Marks a change to a menu or item. state.lua calls it whenever one changes; see
--- Render.Mark.
---@param menu table The menu that changed.
---@param item table? The item that changed, nil for a change to the menu itself.
---@param touch table What changed.
State.OnChange = function(menu, item, touch)
    Render.Mark(menu, item, touch)
end

--- Checks whether anything was marked for the next flush.
---@param dirty table What was marked (Render.dirty).
---@return boolean
local function hasMarks(dirty)
    for key in pairs(dirty) do
        if key ~= "rows" then return true end
    end

    return next(dirty.rows) ~= nil
end

--- Rewrites the list of the menu on screen after its rows changed, keeping focus
--- on the same item, and runs blur and focus when the focused item changed.
---@param menu table The menu on screen.
---@param dirty table What was marked, with focusRef and focusFirst.
local function rewriteShape(menu, dirty)
    -- Find the row to keep focus on: the same item, else the first available when
    -- asked, else the same index within the list
    local ref = dirty.focusRef or List.GetFocusRef(Render.focus)
    local templates = List.templates
    local oldCount = List.count
    List.Prepare(menu)
    local index = List.GetIndex(ref)
    if index == nil and dirty.focusFirst then
        index = List.GetFirstAvailable()
    end

    index = index or Util.Clamp(Render.focus, 0, math.max(List.count - 1, 0))

    -- Rewrite the list with focus there, with the details and prompts it shows
    local previousItem = Render.focused
    local previousFocus = Render.focus
    Render.focus = index
    Render.focused = List.GetEntry(index)
    List.Update(index, templates, oldCount, previousFocus)
    dirty.details = true
    dirty.prompts = true
    if Render.focused == previousItem then return end

    -- Tell the owner focus moved to another item
    if previousItem then
        runFocusEvent(menu, previousItem, index, false)
    end

    if Render.focused then
        runFocusEvent(menu, Render.focused, index, true)
    end
end

--- Writes the rows that changed on the menu on screen. A change elsewhere rewrites
--- the rows that open menus, with the prompts, as the focused row may have grayed
--- out or come back.
---@param menu table The menu on screen.
---@param dirty table What was marked, with the changed rows in rows.
local function writeChangedRows(menu, dirty)
    if dirty.marks then
        for _, item in ipairs(menu.items) do
            if type(item.values.opens) == "string" then
                dirty.rows[item] = true
            end
        end

        dirty.prompts = true
    end

    for item in pairs(dirty.rows) do
        List.UpdateRow(item)
    end
end

--- Writes what was marked since the last flush. A removed menu closes the shop, and
--- a scene or tab change builds the page again; otherwise only what changed is
--- written.
function Render.Flush()
    local dirty = Render.dirty
    if not hasMarks(dirty) then return end

    -- Close the shop when a menu in the session was removed
    Render.dirty = { rows = {} }
    if dirty.removed then
        Nav.Close("script")
        return
    end

    local menu = getCurrentMenu()
    if not menu then return end

    -- Build the page again when the scene or tabs changed
    -- The tab bar is written with the page, so a tab left out or back rebuilds it
    -- While another page is on its way, the rebuild waits for the next flush
    if dirty.scene or (dirty.shape and State.GetTabSignature(menu) ~= Render.tabSignature) then
        if not Nav.Rebuild() then
            Render.dirty.scene = true
        end

        return
    end

    -- Rewrite the list when its rows changed, and write the header, else only the
    -- rows that changed
    if dirty.shape then
        rewriteShape(menu, dirty)
    end

    if dirty.header then
        writeHeader(menu)
    end

    if not dirty.shape then
        writeChangedRows(menu, dirty)
    end

    if dirty.details then
        Render.WriteDetails()
        Render.WritePalette()
    end

    if dirty.prompts then
        Render.WritePrompts()
    end
end

--- Builds a menu's rows again (menu:Refresh()), rewriting the list on the next
--- flush; a failed builder sends the player back. A menu off screen drops its kept
--- rows (builds.lua) instead.
---@param menu table The menu.
function Render.Refresh(menu)
    -- A lazy list counts its items again
    if menu.lazy then
        menu.lazyGeneration = (menu.lazyGeneration or 0) + 1
    end

    -- Off screen, the menu's builder runs the next time it is entered
    if Nav.GetCurrentKey() ~= menu.key then
        Builds.Drop(menu)
        return
    end

    -- Remember the focus for a builder that waits, unless it is on Loading already
    local ref = Render.GetFocusRef()
    if ref ~= ListStates.LOADING_ID then
        menu.loadingFocus = ref
    end

    if menu.builder and not NativeShop.Bridge.Build(menu, Nav.session.current.context) then
        Nav.LeaveFailed()
        return
    end

    Render.dirty.shape = true
end

--- Writes the menu on screen again in place with every text read anew. A menu
--- with tabs builds its page again, as the tab bar is written with the page.
function Render.RedrawTexts()
    local menu = getCurrentMenu()
    if not menu then return end

    -- A text reads the same as before (its key and values), so forget what was
    -- written, or the details would keep the old language
    Render.written = {}
    Render.dirty.details = true

    if State.GetTabs(menu) then
        Nav.Rebuild(true)
        return
    end

    if menu.builder then
        Render.Refresh(menu)
    else
        Render.dirty.shape = true
    end

    Render.dirty.header = true
end

--- Shows the items of a builder that waited, on the menu on screen: focus goes from
--- Loading to the item it was on before, else to the first available one.
---@param menu table The menu.
function Render.OnBuilt(menu)
    if Nav.GetCurrentKey() ~= menu.key then return end

    Render.dirty.shape = true
    if Render.GetFocusRef() == ListStates.LOADING_ID then
        Render.dirty.focusRef = menu.loadingFocus
        Render.dirty.focusFirst = true
    end
end

--- Leaves the menu on screen once a builder that waited raised an error, as on a
--- refresh (see Nav.LeaveFailed). Menus that are not on screen yet fail as they are
--- gone to (nav.lua).
---@param menu table The menu.
function Render.OnBuildFailed(menu)
    if Nav.GetCurrentKey() ~= menu.key then return end

    Nav.LeaveFailed()
end

--- Rewrites the list of the menu on screen on the next flush, running its items
--- builder again when it has one, with focus on one of the core's rows.
---@param menu table The menu.
---@param focusRef any The id of the row to keep focus on.
local function rewriteList(menu, focusRef)
    if Nav.GetCurrentKey() ~= menu.key then return end

    if menu.builder then
        Render.Refresh(menu)
    else
        Render.dirty.shape = true
    end

    Render.dirty.focusRef = focusRef
end

--- Shows a menu's new search: on screen, its items builder runs again, or its list
--- is filtered again, with focus kept on the same row. Then runs onSearch and emits
--- "search".
---@param menu table The menu.
function Render.OnSearch(menu)
    rewriteList(menu, Search.ROW_ID)

    -- Clear the Search and Sort rows' last results, which were about the old rows
    -- (a search turns the sort to Relevance and back)
    Results.Clear(menu, Search.ROW_ID)
    Results.Clear(menu, Sort.ROW_ID)
    runMenuEvent(menu, "onSearch", "search", createEvent(menu))
end

--- Shows a menu's new sort: on screen, its items builder runs again, or its list is
--- put in order again, with focus kept on the Sort row. Then runs onSort and emits
--- "sort".
---@param menu table The menu.
function Render.OnSort(menu)
    rewriteList(menu, Sort.ROW_ID)

    -- Clear the Sort row's last result, which was about the old order
    Results.Clear(menu, Sort.ROW_ID)
    runMenuEvent(menu, "onSort", "sort", createEvent(menu))
end

--- Shows a menu's new filter: on screen, its items builder runs again, or its list
--- is filtered again, with focus kept on the Filter row. Then runs onFilter and
--- emits "filter".
---@param menu table The menu.
function Render.OnFilter(menu)
    rewriteList(menu, Filter.ROW_ID)

    -- Clear the Filter row's last result, which was about the old rows
    Results.Clear(menu, Filter.ROW_ID)
    runMenuEvent(menu, "onFilter", "filter", createEvent(menu))
end

-- How long a shop closed under another app is followed, waiting for the game to
-- run it again
local TAKEOVER_WAIT_MS <const> = 600000

-- How many frames the shop's loop keeps the convars' values before reading them
-- again, and the frames it has run since the shop opened
local CONVAR_KEEP_FRAMES <const> = 30
local framesRun = 0

--- Forgets everything about the shop on screen, once it has closed.
function Render.OnClosed()
    Util.KeepConvars(false)
    framesRun = 0
    Watches.Start()
    Values.FlushAll()
    Results.Forget()
    Extras.Clear()
    Swatches.Reset()
    NativeShop.Busy.OnClosed()
    Spinner.Hide()
    Builds.OnClosed()
    Render.focused = nil
    Render.focus = 0
    Render.written = {}
    Render.strip = nil
    Render.backLabel = nil
    Render.dirty = { rows = {} }
    List.Prepare(nil)
end

--- Sets the label Back shows over its own, such as "Closing" while it is held.
---@param label string? Nil puts the prompt's own label back.
function Render.SetBackLabel(label)
    if Render.backLabel == label then return end

    Render.backLabel = label
    if getCurrentMenu() then
        Render.WritePrompts()
    end
end

-- ===================================================================
-- The Tick
-- ===================================================================

--- Runs the current menu's onTick every tickInterval ms (1000 by default) while it
--- shows. Not while a new screen is being built; a tick still running is skipped
--- (api.lua).
---@param session table The session.
local function runMenuTick(session)
    local menu = getCurrentMenu()
    if not menu or type(menu.values.onTick) ~= "string" or session.requested or not session.current then
        return
    end

    local now = GetGameTimer()
    if now - (session.tickAt or now) < (menu.values.tickInterval or 1000) then return end

    session.tickAt = now
    session.ticks = (session.ticks or 0) + 1
    local event = createEvent(menu)
    event.tick = session.ticks
    NativeShop.Bridge.RunTick(menu.owner, menu.values.onTick, event)
end

--- Runs the current menu's items builder again every refreshEvery ms while it
--- shows, as menu:Refresh() does. The time starts again while a builder that waits
--- is loading.
---@param session table The session.
local function runMenuRefresh(session)
    local menu = getCurrentMenu()
    local every = menu and menu.values.refreshEvery
    if not every or session.requested or not session.current then return end

    local now = GetGameTimer()
    if menu.loading then
        session.refreshAt = now
        return
    end

    if now - (session.refreshAt or now) < every then return end

    session.refreshAt = now
    Render.Refresh(menu)
end

--- Follows a shop closed while another app held it: the game runs it again once
--- that app closes, so it is closed again then.
---@param running boolean Whether the shop's app runs.
local function followClosedUnder(running)
    if running then
        Util.Trace("A shop closed under another app runs again. Closing it again.")
        UiApps.Close(Util.APP)
        Nav.closedUnderAt = nil
    elseif not UiApps.IsActive(Util.APP) or GetGameTimer() - Nav.closedUnderAt >= TAKEOVER_WAIT_MS then
        Nav.closedUnderAt = nil
    end
end

--- Takes over a shop the feed started for a toast while no session is open.
---@param running boolean Whether the shop's app runs.
---@return table? session The session of the toast's menu; nil when there is none.
local function adoptToastShop(running)
    -- After our own close the app still reads as running for a few frames, so only a
    -- start after it has stopped is the feed's
    if not running then
        Nav.closing = false
    end

    if not running or Nav.closing or not NativeShop.Toast.IsPending() then return nil end

    -- Show the toast's menu
    local toast = NativeShop.Toast.Take()
    if not Nav.Adopt(toast.key, toast.focus) then
        Nav.Close(NativeShop.Interrupts.IsDisabled() and "disabled" or "error")
        return nil
    end

    return Nav.session
end

--- Runs a frame of a session whose app another app took over: the UI's events
--- are dropped and its controls left alone, while the timed work, the menu's tick,
--- the interrupts and the orbit camera go on. The changes are written once the
--- app runs again.
---@param session table The session.
local function runTakenOver(session)
    if not session.takenOver then
        session.takenOver = true
        Util.Trace("Another app took the screen over the shop. Holding the menu.")
    end

    Nav.MarkActive()
    Extras.RunFrame(false, pressExtra)
    Values.RunFrame()
    NativeShop.Busy.RunFrame(getCurrentMenu())
    Spinner.RunFrame(getCurrentMenu(), Render.focused)
    Builds.RunFrame(getCurrentMenu(), Render.focused)
    Cooldowns.RunFrame(getCurrentMenu())
    Nav.CheckInterrupts(session)
    if Nav.session ~= session then return end
    runMenuTick(session)
    if Nav.session ~= session then return end
    Input.RunHeldFrame(session)
end

--- Follows a session whose shop app stopped: the menu stays while the keyboard
--- hides the shop or another app holds it, else the session ends when something
--- else closed the shop.
---@param session table The session.
local function followStoppedApp(session)
    -- Keep the menu until the keyboard is done, as the game's keyboard hides the shop
    if session.seenRunning and NativeShop.Keyboard.IsHoldingShop(session) then
        Nav.MarkActive()
        if not session.keyboardStopped then
            session.keyboardStopped = true
            Util.Trace("The shop's app stopped while the keyboard is up. Keeping the menu.")
        end

        Extras.RunFrame(false, pressExtra)
        return
    end

    if not session.seenRunning or session.launching then return end

    -- Another app over the shop stops it but keeps it active, and the game runs it
    -- again once that app closes: hold the session
    if UiApps.IsActive(Util.APP) then
        runTakenOver(session)
        return
    end

    -- End the session when something else (the game, another script) closed the shop

    Util.Trace("The shop's app stopped without a close from the core. Ending the session.")
    local menu = session.current and State.GetMenu(session.current.key)
    Nav.session = nil
    Input.Stop(session)
    Render.OnClosed()
    if menu then
        NativeShop.Bridge.Emit(menu.owner, "close", { menu = menu.key, reason = "player" })
    end
end

--- Takes Back: ignored when let go after a hold that asked the guards, it cancels
--- a cancelable busy menu or focused row, else it goes back.
---@param set table The UI's events this frame (Events.Take).
---@param session table The session.
---@param blocked boolean Whether the keyboard or a busy menu blocks input.
local function takeBack(set, session, blocked)
    if not Events.HasFlag(set, FLAGS.EXIT) then return end

    local cancelable = NativeShop.Busy.GetMenu(Nav.GetCurrentKey()) or NativeShop.Busy.GetRow(getCurrentMenu(), Render.focused)
    if Input.IsHeldBack(session) then
        Util.Trace("Back was let go after a hold that asked the menus' guards. Ignoring it.")
    elseif not NativeShop.Keyboard.IsBlockingShop() and cancelable and cancelable.cancel then
        NativeShop.Busy.Cancel(cancelable)
    elseif not blocked and Render.IsBackAllowed() then
        Nav.GoBack("player")
    end
end

--- Follows the focus the UI moved, except on a busy menu, which keeps its focus.
---@param set table The UI's events this frame (Events.Take).
local function followFocus(set)
    -- A cancelable busy menu leaves Back on, and the UI can still move its focus
    -- (the arrows, the mouse wheel), so we move it back. A focus the list's own
    -- rewrite moved is still followed
    local held = NativeShop.Busy.IsShownMenuBusy() and set.focus.index ~= Render.focus and Render.focused ~= nil and List.GetEntry(Render.focus) == Render.focused
    if held then
        List.Focus(Render.focus)
    else
        Render.SetFocus(set.focus.index)
    end
end

--- Acts on the player's input: tabs, Back, Select, focus and left or right. While
--- the player types on the keyboard, the keys reach the shop too, so only focus,
--- which the UI has already moved, is followed; a busy menu moves it back.
---@param set table The UI's events this frame (Events.Take).
---@param session table The session.
---@param blocked boolean Whether the keyboard or a busy menu blocks input.
local function takeInput(set, session, blocked)
    -- Switch tabs, then take Back and Select
    if Events.HasFlag(set, FLAGS.TAB) and not blocked then
        switchTab(set.tab)
    end

    takeBack(set, session, blocked)
    if Events.HasFlag(set, FLAGS.SELECT) and set.select and not blocked and Nav.session == session then
        pressPrompt(set.select)
    end

    -- Follow the focus, then adjust the focused row unless it is busy
    if (Events.HasFlag(set, FLAGS.FOCUS) or Events.HasFlag(set, FLAGS.FOCUS_BY_PAGE)) and set.focus and Nav.session == session then
        followFocus(set)
    end

    local rowBusy = NativeShop.Busy.GetRow(getCurrentMenu(), Render.focused) ~= nil
    if Events.HasFlag(set, FLAGS.ADJUST) and set.adjust and not blocked and not rowBusy and Nav.session == session then
        adjustFocused(set.adjust)
    end
end

--- Writes the list's rows the UI asked for, and the collection it sent.
---@param set table The UI's events this frame (Events.Take).
local function writeAskedRows(set)
    if Events.HasFlag(set, FLAGS.COLLECTION) and set.collection then
        List.TakeCollection(set.collection, Render.focus)
    end

    if Events.HasFlag(set, FLAGS.REQUEST) and set.request then
        List.WriteRows(set.request.start, set.request.range)
        if List.menu and List.menu.lazy then
            Render.focused = List.GetEntry(Render.focus)
        end
    end
end

--- Marks every row and the details of the menu on screen, as when an image
--- dictionary has just loaded.
local function markAllRows()
    local menu = getCurrentMenu()
    if not menu then return end

    for _, item in ipairs(menu.items) do
        Render.dirty.rows[item] = true
    end

    Render.dirty.details = true
end

--- Runs the extra prompts, hidden while a screen is built or the player types.
---@param session table The session.
---@param transitioning boolean Whether the shop's app was in a transition this
--- frame.
local function runExtraPrompts(session, transitioning)
    local visible = not session.requested and not NativeShop.Keyboard.IsBlockingShop() and not transitioning
    if visible and session.options.allowWalking and #Extras.shown > 0 then
        warnWalkingExtras(session)
    end

    Extras.RunFrame(visible, pressExtra)
end

--- Runs one frame of the shop: acts on the UI's events, flushes script changes and
--- runs the tick and controls. Also adopts a shop the feed started for a toast.
function Render.Tick()
    -- Take no input while the player types on the keyboard or the menu on screen is
    -- busy
    local set = Events.Take()
    local blocked = NativeShop.Keyboard.IsBlockingShop() or NativeShop.Busy.IsShownMenuBusy()
    local session = Nav.session
    Swatches.StartBatch()
    local running = UiApps.IsRunning(Util.APP)

    -- Close a shop closed under another app once the game runs it again
    if not session and Nav.closedUnderAt then
        followClosedUnder(running)
        return
    end

    -- Take over a shop the feed started for a toast
    if not session then
        session = adoptToastShop(running)
        if not session then return end
    end

    -- Handle the shop's app having stopped
    if not running then
        followStoppedApp(session)
        return
    end

    -- Build the databinding roots when the tree is new
    session.seenRunning = true
    session.keyboardStopped = nil
    session.takenOver = nil
    if not Render.initialized or not Bind.IsValid(Bind.containers["GenericShop"]) then
        Render.InitRoots()
    end

    -- The game's input timer can't see typing or a busy menu, so they count as active
    -- for the idle interrupt
    if blocked then
        Nav.MarkActive()
    end

    -- Build the page when the UI turned to it, else act on the player's input
    if Events.HasFlag(set, FLAGS.NEXT) or Events.HasFlag(set, FLAGS.PREV) then
        Render.Build()
    else
        takeInput(set, session, blocked)
    end

    if Nav.session ~= session then return end

    -- Write the list's rows the UI asked for
    writeAskedRows(set)

    -- A page asked for later this frame sets session.requested, so one read serves the
    -- frame
    local transitioning = UiApps.IsTransitioning(Util.APP)
    List.CheckStalled(transitioning)

    -- Write the images whose dictionary has just loaded
    if Bind.HasDictLoaded() then
        markAllRows()
    end

    -- Run the held changes that are due, then flush the changes from script
    Values.RunFrame()
    NativeShop.Busy.RunFrame(getCurrentMenu())
    Spinner.RunFrame(getCurrentMenu(), Render.focused)
    Builds.RunFrame(getCurrentMenu(), Render.focused)
    Cooldowns.RunFrame(getCurrentMenu())
    Render.Flush()

    -- Run the extra prompts, then close or hide the shop when the player is
    -- interrupted or the screen goes black
    if Nav.session ~= session then return end
    runExtraPrompts(session, transitioning)
    if Nav.session ~= session then return end
    Nav.CheckInterrupts(session)

    -- Run the menu's tick and refresh, then the controls
    if Nav.session ~= session then return end
    runMenuTick(session)
    if Nav.session ~= session then return end
    runMenuRefresh(session)
    if Nav.session ~= session then return end
    Input.RunFrame(session)
end

-- Start the shop's one loop, which runs only while the shop is in use
-- (Nav.IsActive): each frame it reads the UI's events, then runs a tick. Nav.Wake
-- starts it, and an error in a tick is printed and closes the shop
Render.Start, Render.IsRunning = Util.CreateLoop("render", function()
    return Nav.IsActive()
end, function()
    framesRun = framesRun + 1
    if framesRun % CONVAR_KEEP_FRAMES == 1 then
        Util.KeepConvars(true)
    end

    Events.Drain()
    local ok, failure = pcall(Render.Tick)
    if not ok then
        Util.Error("A render tick failed:", { tostring(failure) })
        if Nav.session then
            pcall(Nav.Close, "error")
        end
    end
end)

--- Rewrites the rows on screen that lead to a resource that just started or
--- stopped, so they gray out or come back while the shop is open.
---@param resource string The resource that started or stopped.
local function updateResourceRows(resource)
    local menu = getCurrentMenu()
    if not menu then return end

    for _, item in ipairs(menu.items) do
        local opens = item.values.opens
        if type(opens) == "string" and State.GetKey(menu.owner, opens):match("^(.-):") == resource then
            Render.Mark(menu, item, { row = true, prompts = true, details = true })
        end
    end
end

AddEventHandler("onResourceStart", updateResourceRows)
AddEventHandler("onResourceStop", updateResourceRows)

-- Close the shop when this resource stops (consumers get "close" with reason
-- "stop"), then release the databinding tree and the streamed textures, which
-- would otherwise outlive the resource
AddEventHandler("onResourceStop", function(name)
    if name ~= Util.RESOURCE then return end

    Nav.Close("stop")

    Bind.Remove("GenericShop")
    Bind.Remove("InfoBox")
    Nav.ReleaseDicts()
end)
