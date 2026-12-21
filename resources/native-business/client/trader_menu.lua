-- The trader's menu: the game's butcher table app (TRADER), a side menu with the
-- business's materials, production and goods rows, an info panel with the
-- delivery's stats and price, and a footer line. One menu shows at a time; the
-- app closes itself on Back. We fill its TraderMenu datastore and read its
-- TRADER_MENU channel, as the game's own script does

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local UiApps <const> = NativeLib.Natives.UiApps
local App <const> = NativeLib.App
local Format <const> = NativeLib.Format
local UiEvents <const> = NativeLib.UiEvents
local Interrupts <const> = NativeLib.Interrupts
local Details <const> = NativeLib.Details
local AppLaunchResults <const> = NativeLib.Enums.AppLaunchResults
local Businesses <const> = NativeBusiness.Businesses
local State <const> = NativeBusiness.State
local Config <const> = NativeBusiness.Config

---@class TraderMenu
---@field current table? The menu on screen: id, owner, parts, focus, callbacks,
--- watch, startedAt, shown, closeReason and boardId.
---@field serial integer The last id given to a menu.
local TraderMenu = {
    current = nil,
    serial = 0,
}
NativeBusiness.TraderMenu = TraderMenu

local APP <const> = "TRADER"
local CHANNEL <const> = "TRADER_MENU"
local ROOT <const> = "TraderMenu"
App.AddChannel(APP, CHANNEL)

-- The rows, in the menu's order
TraderMenu.ROWS = { "materials", "production", "goods" }

-- What each event on the channel means, by its hash. The resupply mission's name
-- is the scene's, spelled with three S as the game spells it
local EVENTS <const> = {
    [Util.ToUnsigned(joaat("FOCUS_MATERIALS"))] = { focus = "materials" },
    [Util.ToUnsigned(joaat("FOCUS_PRODUCTION"))] = { focus = "production" },
    [Util.ToUnsigned(joaat("FOCUS_GOODS"))] = { focus = "goods" },
    [Util.ToUnsigned(joaat("DONATE_MATERIALS"))] = { action = "donate" },
    [Util.ToUnsigned(joaat("DONATE_QUICK_RESUPPLY"))] = { action = "orderSupplies" },
    [Util.ToUnsigned(joaat("DONATE_RESUPPLY_MISSSION"))] = { action = "resupply", closes = true },
    [Util.ToUnsigned(joaat("TOGGLE_LOCAL_DELIVERY"))] = { distance = "local" },
    [Util.ToUnsigned(joaat("TOGGLE_DISTANT_DELIVERY"))] = { distance = "distant" },
    [Util.ToUnsigned(joaat("START_LOCAL_DELIVERY"))] = {
        action = "deliver",
        distance = "local",
        closes = true,
    },
    [Util.ToUnsigned(joaat("START_DISTANT_DELIVERY"))] = {
        action = "deliver",
        distance = "distant",
        closes = true,
    },
}

-- The wagon sizes: the game's text and the goods a wagon carries
local WAGONS <const> = {
    small = { text = "TRADER_WAGON_SMALL", capacity = 25 },
    medium = { text = "TRADER_WAGON_MEDIUM", capacity = 50 },
    large = { text = "TRADER_WAGON_LARGE", capacity = 100 },
}

-- The keys a menu takes, by part, with the kind of value each holds
TraderMenu.KEYS = {
    materials = {
        value = "number",
        maximum = "number",
        status = "text",
        donate = "boolean",
        progress = "number",
        enabled = "boolean",
    },
    production = {
        halted = "boolean",
        status = "text",
        supplies = "price",
        missions = "boolean",
        progress = "number",
        quickResupply = "boolean",
        missionResupply = "boolean",
    },
    goods = {
        value = "number",
        maximum = "number",
        status = "text",
        deliver = "boolean",
        progress = "number",
        enabled = "boolean",
        hint = "text",
    },
    delivery = {
        wagon = "wagon",
        capacity = "number",
        amount = "number",
        payout = "money",
        worth = "money",
        totalText = "text",
        wagonText = "text",
        capacityText = "text",
        amountText = "text",
    },
    info = { materials = "text", production = "text", goods = "text", showStats = "boolean" },
}

-- The keys that aren't parts
TraderMenu.TOP_KEYS = {
    leader = "boolean",
    locked = "boolean",
    footer = "footer",
    board = "boolean",
    price = "offer",
}

-- ===================================================================
-- Checking and Merging
-- ===================================================================

--- Checks a price's rank: none, a number, or { level, texture } with a texture
--- of menu_textures (the badge's only dictionary).
---@param value any
---@return boolean
local function isRank(value)
    if value == nil or type(value) == "number" then return true end
    return type(value) == "table" and type(value.level) == "number" and (value.texture == nil or type(value.texture) == "string")
end

--- Checks that a value is of a kind a key takes.
---@param kind string The key's kind.
---@param value any
---@return boolean
local function isKind(kind, value)
    if kind == "number" then return type(value) == "number" and value == value end
    if kind == "text" then return Text.IsText(value) end
    if kind == "wagon" then return WAGONS[value] ~= nil end
    if kind == "money" then
        if type(value) == "number" then return true end
        return type(value) == "table" and (value["local"] == nil or type(value["local"]) == "number") and (value.distant == nil or type(value.distant) == "number")
    end
    if kind == "price" then
        return type(value) == "table" and (type(value.cash) == "number" or type(value.gold) == "number") and isRank(value.rank)
    end
    if kind == "footer" then
        return Text.IsText(value) or (type(value) == "table" and Text.IsText(value.text))
    end
    if kind == "offer" then return type(value) == "table" and isKind("price", value.price) end

    return type(value) == kind
end

--- Warns in debug mode about a key a menu doesn't take, or a value it can't show.
---@param owner string The resource that gave it.
---@param message string
---@param key string
---@param value any
local function warnKey(owner, message, key, value)
    local details = { { "Key", key } }
    if value ~= nil then
        details[#details + 1] = { "Value", tostring(value) }
    end

    Util.DebugWarn(owner, message, details)
end

--- Merges a part's keys into a menu's parts, false setting a key back to its
--- default.
---@param menu table The menu: { owner, parts }.
---@param name string The part's name.
---@param value any The part's keys; anything but a table is left out.
local function mergePart(menu, name, value)
    if type(value) ~= "table" then
        warnKey(menu.owner, "A trader menu part must be a table, so it is left out:", name)
        return
    end

    -- Merge each key the part takes and leave out the rest
    local part = menu.parts[name]
    for partKey, partValue in pairs(value) do
        local kind = TraderMenu.KEYS[name][partKey]
        if not kind then
            warnKey(menu.owner, "A trader menu part has a key it doesn't take, so it is left out:", name .. "." .. partKey)
        elseif partValue == false then
            part[partKey] = nil
        elseif isKind(kind, partValue) then
            part[partKey] = partValue
        else
            warnKey(menu.owner, "A trader menu has a value it can't show, so it is left out:", name .. "." .. partKey, partValue)
        end
    end
end

--- Merges one key of a patch into a menu's parts: a part merges its keys, anything
--- else replaces the key, and false sets a key (or a whole part) back to its
--- default.
---@param menu table The menu: { owner, parts }.
---@param key string The key's name.
---@param value any The key's new value.
local function mergeKey(menu, key, value)
    if TraderMenu.KEYS[key] then
        if value == false then
            menu.parts[key] = {}
        else
            mergePart(menu, key, value)
        end
        return
    end

    local kind = TraderMenu.TOP_KEYS[key]
    if not kind then
        warnKey(menu.owner, "A trader menu has a key it doesn't take, so it is left out:", key)
    elseif value == false and kind ~= "boolean" then
        menu.parts[key] = nil
    elseif value == false or isKind(kind, value) then
        menu.parts[key] = value
    else
        warnKey(menu.owner, "A trader menu has a value it can't show, so it is left out:", key, value)
    end
end

--- Merges a patch into a menu's parts, key by key.
---@param menu table The menu: { owner, parts }.
---@param patch table The keys to change.
function TraderMenu.MergeParts(menu, patch)
    for key, value in pairs(patch) do
        mergeKey(menu, key, value)
    end
end

--- Makes a menu's empty parts.
---@return table parts
local function newParts()
    local parts = {}
    for name in pairs(TraderMenu.KEYS) do
        parts[name] = {}
    end

    return parts
end

-- ===================================================================
-- Reading the Parts
-- ===================================================================

--- Gets a bar's value and maximum as whole numbers, the value within 0..maximum.
---@param part table A part with value and maximum.
---@return integer value
---@return integer maximum
local function getAmounts(part)
    local maximum = math.max(1, math.floor((part.maximum or 100) + 0.5))
    local value = Util.Clamp(math.floor((part.value or 0) + 0.5), 0, maximum)
    return value, maximum
end

--- Gets how full a bar is, from 0 to 1.
---@param part table
---@return number ratio
local function getRatio(part)
    local value, maximum = getAmounts(part)
    return value / maximum
end

--- Reads a game text by key, as a string.
---@param key string
---@return string text
local function gameText(key)
    return Text.GetGameString(key, key)
end

--- Reads a text as a string, red when asked.
---@param text any A game text key's text, a text value or a string.
---@param red boolean?
---@return string text
local function colored(text, red)
    text = Text.ToString(text)
    if red then return Text.ToErrorText(text) end
    return text
end

--- Gets the label key for a text the UI reads by key: a game key as it is, anything
--- else made into a key of its own.
---@param text any
---@return string key
local function labelKey(text)
    if text == "" then return "" end

    local key = Bind.GetLabel(text)
    if type(key) == "string" then return key end
    return Text.ToString(text)
end

--- Gets a money value for a distance: a number for both, or { local, distant }.
---@param value number|table|nil
---@param distance string
---@return number? dollars
local function getMoney(value, distance)
    if type(value) == "number" then return value end
    if type(value) == "table" then return value[distance] end
    return nil
end

--- Sets the status line of each row: the resource's own text, else the game's by
--- how full the materials are, whether production is halted and the goods' amount.
---@param view table The view being built.
---@param parts table The menu's parts.
local function setStatusLines(view, parts)
    local materials = parts.materials
    local production = parts.production
    local goods = parts.goods
    local materialsRatio = getRatio(materials)
    local halted = production.halted == true

    if materials.status then
        view.materials.status = Text.ToString(materials.status)
    elseif materialsRatio == 0 then
        view.materials.status = colored(gameText("TRADER_MATERIALS_EMPTY"), true)
    elseif materialsRatio <= 0.25 then
        view.materials.status = colored(gameText("TRADER_MATERIALS_LOW"), true)
    else
        view.materials.status = gameText("TRADER_MATERIALS_PLENT")
    end

    if production.status then
        view.production.status = Text.ToString(production.status)
    else
        view.production.status = colored(gameText(halted and "TRADER_PRODUCTION_HALT" or "TRADER_PRODUCTION_OPS"), halted)
    end

    if goods.status then
        view.goods.status = Text.ToString(goods.status)
    else
        local goodsValue, goodsMaximum = getAmounts(goods)
        view.goods.status = Text.FillNumbered(gameText("TRADER_GOODS_AMOUNT"), goodsValue, goodsMaximum)
    end
end

--- Replaces what the menu worked out with what the resource set itself.
---@param view table The view being built.
---@param parts table The menu's parts.
local function applyOwnValues(view, parts)
    local goods = parts.goods
    local delivery = parts.delivery
    local info = parts.info

    for _, name in ipairs({ "materials", "production", "goods" }) do
        local part = parts[name]
        for _, key in ipairs({ "progress", "enabled", "quickResupply", "missionResupply" }) do
            if part[key] ~= nil then
                view[name][key] = part[key]
            end
        end
    end

    if goods.hint ~= nil then
        view.goods.hint = Text.ToString(goods.hint)
    end

    for key, field in pairs({
        totalText = "total",
        wagonText = "wagon",
        capacityText = "capacity",
        amountText = "amount",
    }) do
        if delivery[key] ~= nil then
            view.stats[field] = Text.ToString(delivery[key])
        end
    end

    if info.showStats ~= nil then
        view.showStats = info.showStats
    end

    if parts.price ~= nil then
        local offer = parts.price
        view.price = {
            label = Text.ToString(offer.label),
            price = offer.price,
            canBuy = offer.canBuy ~= false,
        }
    end
end

--- Works out the info panel and footer while the materials row is focused.
---@param view table The view being built.
---@param parts table The menu's parts.
---@return string? footer The footer's text key.
---@return boolean footerRed
---@return table? price
local function getMaterialsFocus(view, parts)
    view.info = parts.info.materials or Text.GetGameText("TRADER_MATERIALS_INFO")

    local footerRed = getRatio(parts.materials) <= 0.25
    return footerRed and "TRADER_MATERIALS_FOOTER_LOW" or "TRADER_MATERIALS_FOOTER_PLENT", footerRed, nil
end

--- Works out the info panel, footer and quick resupply price while the production
--- row is focused.
---@param view table The view being built.
---@param parts table The menu's parts.
---@return string? footer The footer's text key.
---@return boolean? footerRed
---@return table? price
local function getProductionFocus(view, parts)
    view.info = parts.info.production or Text.GetGameText("TRADER_PRODUCTION_RS1")
    if parts.production.halted ~= true then return "TRADER_PRODUCTION_NOACTION", nil, nil end

    local footerRed = getRatio(parts.materials) <= 0.25
    local footer = footerRed and "TRADER_MATERIALS_FOOTER_LOW" or nil
    if not parts.production.supplies then return footer, footerRed, nil end

    return footer, footerRed, {
        label = gameText("TRADER_PRODUCTION_QUICK"),
        price = parts.production.supplies,
        canBuy = view.production.quickResupply,
    }
end

--- Works out the info panel, footer and delivery price while the goods row is
--- focused.
---@param view table The view being built.
---@param parts table The menu's parts.
---@param distance string The delivery's distance: "local" or "distant".
---@return string footer The footer's text key.
---@return boolean? footerRed
---@return table? price
local function getGoodsFocus(view, parts, distance)
    view.showStats = true
    view.info = parts.info.goods or ""

    local footer = distance == "local" and "TRADER_GOODS_LOW_RISK" or "TRADER_GOODS_HIGH_RISK"
    if parts.leader == false then
        footer = "TRADER_GOODS_ONLY_LEADER"
    end

    local goodsValue = getAmounts(parts.goods)
    local payout = getMoney(parts.delivery.payout, distance)
    if not payout or goodsValue <= 0 then return footer, nil, nil end

    return footer, nil, {
        label = gameText(distance == "local" and "TRADER_PRODUCTION_L_DELIVERY" or "TRADER_PRODUCTION_D_DELIVERY"),
        price = { cash = payout },
        canBuy = true,
    }
end

--- Sets the footer: the focused row's, red while the board is on a mission, or the
--- resource's own.
---@param view table The view being built.
---@param parts table The menu's parts.
---@param footer string? The focused row's footer text key.
---@param footerRed boolean? Whether the footer is red.
local function setFooter(view, parts, footer, footerRed)
    if parts.locked then
        footer = "TRADER_ON_MISSION"
        footerRed = true
    end

    view.footer = footer and gameText(footer) or ""
    view.footerColor = footerRed and "COLOR_RED" or "COLOR_WHITE"

    -- A footer of the resource's own
    if parts.footer ~= nil then
        local own = type(parts.footer) == "table" and parts.footer or { text = parts.footer }
        view.footer = Text.ToString(own.text)
        view.footerColor = type(own.color) == "string" and own.color or "COLOR_WHITE"
    end
end

--- Works out what the menu shows from its parts: the game's rules, with any text
--- the resource gave in their place.
---@param menu table The menu.
---@return table view
function TraderMenu.GetView(menu)
    local parts = menu.parts
    local materials = parts.materials
    local production = parts.production
    local goods = parts.goods
    local delivery = parts.delivery
    local leader = parts.leader ~= false
    local open = leader and not parts.locked
    local distance = menu.distance
    local wagon = WAGONS[delivery.wagon or "small"]

    local materialsRatio = getRatio(materials)
    local goodsValue, goodsMaximum = getAmounts(goods)
    local capacity = math.max(0, math.floor((delivery.capacity or wagon.capacity) + 0.5))
    local amount = math.floor((delivery.amount or math.min(goodsValue, capacity)) + 0.5)
    local halted = production.halted == true

    local view = {
        materials = {
            progress = materialsRatio,
            -- The game lets the player donate until the materials are full
            enabled = materials.donate ~= false and materialsRatio < 1 and not parts.locked,
        },
        production = {
            progress = halted and 0 or 1,
            quickResupply = halted and production.supplies ~= nil and production.supplies.canBuy ~= false and open,
            missionResupply = halted and production.missions ~= false and open,
        },
        goods = {
            progress = goodsValue / goodsMaximum,
            enabled = goods.deliver ~= false and goodsValue > 0 and open,
            hint = distance == "local" and "TRADER_DONATE_LOCAL" or "TRADER_DONATE_DISTANT",
        },
        stats = {
            total = Format.Money(getMoney(delivery.worth, distance) or 0),
            wagon = gameText(wagon.text),
            capacity = tostring(capacity),
            amount = tostring(amount),
        },
    }

    setStatusLines(view, parts)

    -- The info panel, price and footer for the focused row
    local footer, footerRed, price
    if menu.focus == "materials" then
        footer, footerRed, price = getMaterialsFocus(view, parts)
    elseif menu.focus == "production" then
        footer, footerRed, price = getProductionFocus(view, parts)
    else
        footer, footerRed, price = getGoodsFocus(view, parts, menu.distance)
    end

    setFooter(view, parts, footer, footerRed)
    view.price = price

    applyOwnValues(view, parts)

    return view
end

-- ===================================================================
-- Writing the Menu
-- ===================================================================

--- Writes the price under the info panel, or hides it, with the library's price
--- footer. Gold is in whole bars.
---@param price table? { label, price = { cash|gold, was, rank }, canBuy }.
local function writePrice(price)
    local writer = Bind.CreateWriter(ROOT .. ".Info.Price")
    if not price then
        Details.WritePrice(writer, nil)
        return
    end

    local amount = price.price
    local was = amount.was
    if was == (amount.gold or amount.cash) then
        was = nil
    end

    Details.WritePrice(writer, {
        cash = amount.cash,
        gold = amount.gold,
        was = was,
        rank = amount.rank,
        label = price.label,
        dim = price.canBuy ~= true,
    })
end

--- Writes every field of the menu. Bind skips what is unchanged, so this runs after
--- any change.
---@param menu table The menu.
function TraderMenu.Render(menu)
    local view = TraderMenu.GetView(menu)

    Bind.Set(ROOT .. ".Materials.Description", "raw", view.materials.status)
    Bind.Set(ROOT .. ".Materials.Progress", "float", view.materials.progress)
    Bind.Set(ROOT .. ".Materials.enabled", "bool", view.materials.enabled)

    Bind.Set(ROOT .. ".Production.Description", "raw", view.production.status)
    Bind.Set(ROOT .. ".Production.Progress", "float", view.production.progress)
    Bind.Set(ROOT .. ".Production.quickResupplyEnabled", "bool", view.production.quickResupply)
    Bind.Set(ROOT .. ".Production.missionResupplyEnabled", "bool", view.production.missionResupply)

    Bind.Set(ROOT .. ".Goods.Description", "raw", view.goods.status)
    Bind.Set(ROOT .. ".Goods.Progress", "float", view.goods.progress)
    Bind.Set(ROOT .. ".Goods.enabled", "bool", view.goods.enabled)
    Bind.Set(ROOT .. ".Goods.deliveryHintText", "raw", view.goods.hint)

    Bind.Set(ROOT .. ".Info.ShowDeliveryStats", "bool", view.showStats == true)
    Bind.Set(ROOT .. ".Info.Description", "raw", labelKey(view.info))
    Bind.Set(ROOT .. ".Info.TotalGoods", "raw", view.stats.total)
    Bind.Set(ROOT .. ".Info.WagonSize", "raw", view.stats.wagon)
    Bind.Set(ROOT .. ".Info.WagonCapacity", "raw", view.stats.capacity)
    Bind.Set(ROOT .. ".Info.DeliveryAmount", "raw", view.stats.amount)
    writePrice(view.price)

    Bind.Set(ROOT .. ".footer_tooltip_text", "raw", view.footer)
    Bind.Set(ROOT .. ".footer_tooltip_color", "hash", view.footerColor)
end

-- ===================================================================
-- The Trader's Board Beside It
-- ===================================================================

--- Gets the trader board's parts for the menu's bars, when the menu shows the
--- board.
---@param menu table
---@return table definition
local function getBoard(menu)
    local parts = menu.parts
    local materialsValue, materialsMaximum = getAmounts(parts.materials)
    local goodsValue, goodsMaximum = getAmounts(parts.goods)
    local capacity = WAGONS[parts.delivery.wagon or "small"].capacity
    local threshold = math.floor(capacity / goodsMaximum * 100 + 0.5)

    return {
        business = "trader",
        materials = {
            value = materialsValue,
            maximum = materialsMaximum,
            low = materialsValue / materialsMaximum <= 0.25,
        },
        goods = {
            value = goodsValue,
            maximum = goodsMaximum,
            low = goodsValue == 0,
            threshold = Businesses.THRESHOLDS[threshold] and threshold or false,
        },
        halted = parts.production.halted == true,
    }
end

--- Shows, updates or hides the trader board beside the menu, as the menu's board
--- key says.
---@param menu table
local function syncBoard(menu)
    local board = menu.boardId and State.Get(menu.boardId)
    if menu.parts.board ~= true then
        if board then
            State.Hide(menu.boardId)
        end

        menu.boardId = nil
        return
    end

    -- A board another resource showed over ours stays
    if menu.boardId and not board then return end

    if board then
        local definition = getBoard(menu)
        definition.business = nil
        State.Update(menu.boardId, definition)
    else
        menu.boardId = State.Show(menu.owner, getBoard(menu))
    end
end

-- ===================================================================
-- Opening and Closing
-- ===================================================================

--- Calls one of the owner's callbacks, warning when it fails.
---@param menu table
---@param name string The callback's name, for the warning.
---@param ... any Its arguments.
local function callBack(menu, name, ...)
    local callback = menu.callbacks[name]
    if not callback then return end

    Util.CallOwned(menu.owner, "A trader menu", name, callback, ...)
end

--- Ends the menu on screen: removes its fields, hides its board and tells its owner
--- why it closed.
---@param reason string Why it closed.
local function finish(reason)
    local menu = TraderMenu.current
    if not menu then return end

    TraderMenu.current = nil
    Bind.Remove(ROOT)
    if menu.boardId then
        State.Hide(menu.boardId)
    end

    Util.Trace("The trader menu closed:", { { "Owner", menu.owner }, { "Reason", reason } })
    callBack(menu, "onClose", { reason = reason, shown = menu.shown == true })
end

--- Handles one event from the menu: a row focused, the delivery distance switched,
--- or a prompt.
---@param menu table
---@param event table The event, as NativeLib.UiEvents reads it.
local function handleEvent(menu, event)
    local meaning = EVENTS[event.hash]
    if not meaning then
        Util.Trace("The trader menu sent an event we don't know:", {
            { "Hash", Util.ToHex(event.hash) },
        })
        return
    end

    if meaning.focus then
        menu.focus = meaning.focus
        TraderMenu.Render(menu)
        callBack(menu, "onFocus", meaning.focus)
        return
    end

    if meaning.distance and not meaning.action then
        if menu.distance ~= meaning.distance then
            menu.distance = meaning.distance
            TraderMenu.Render(menu)
            callBack(menu, "onDistance", meaning.distance)
        end

        return
    end

    Util.Trace("The trader menu's prompt was used:", { { "Action", meaning.action } })
    callBack(menu, "onAction", meaning.action, {
        distance = meaning.distance or menu.distance,
        focus = menu.focus,
    })

    -- The game closes the menu when a mission or a delivery starts
    if meaning.closes and TraderMenu.current == menu then
        menu.closeReason = menu.closeReason or meaning.action
    end
end

--- Runs one frame of the menu on screen: reads its events, notices when it shows
--- and closes, and closes it for an interrupt or a Close call.
---@param menu table
---@return boolean open Whether the menu is still open.
local function runFrame(menu)
    -- Another app over the menu stops it but keeps it active, and the game runs it
    -- again once that app closes: the menu stays, and its events are dropped
    if App.IsRunning(APP) then
        menu.shown = true
    elseif menu.shown and App.IsHeld(APP) then
        UiEvents.Clear(CHANNEL)
        Interrupts.Poll(menu, Config.notifyDurationMs)
        if menu.closeReason then
            App.CloseHeld(APP)
            finish(menu.closeReason)
            return false
        end

        return true
    elseif menu.shown or GetGameTimer() - menu.startedAt > Config.showTimeoutMs then
        finish(menu.closeReason or (menu.shown and "player" or "error"))
        return false
    end

    UiEvents.Drain(CHANNEL, function(event)
        if TraderMenu.current == menu then
            handleEvent(menu, event)
        end
    end)

    Interrupts.Poll(menu, Config.notifyDurationMs)

    if menu.closeReason and not menu.closing then
        menu.closing = true
        App.Close(APP)
    end

    return true
end

--- Opens the trader's menu.
---@param owner string The resource that opens it.
---@param definition table The menu's parts.
---@param options table interrupts (a table over the config, or false for none) and
--- the callbacks onAction, onFocus, onDistance and onClose.
---@return integer? id The menu's id; nil when it doesn't open.
---@return string? reason "busy", "disabled", "error" or an interrupt's reason.
function TraderMenu.Open(owner, definition, options)
    if TraderMenu.current or App.IsRunning(APP) then return nil, "busy" end

    local enabled, reason = Interrupts.Admit(options.interrupts, Config.notifyDurationMs)
    if not enabled then return nil, reason end

    local notifyPlayer = options.interrupts ~= false
    local menu = {
        owner = owner,
        parts = newParts(),
        focus = "materials",
        callbacks = {
            onAction = options.onAction,
            onFocus = options.onFocus,
            onDistance = options.onDistance,
            onClose = options.onClose,
        },
        notify = notifyPlayer,
    }

    TraderMenu.MergeParts(menu, definition)
    -- The goods row's distance picker is the scene's own and always starts on local
    menu.distance = "local"

    Bind.Remove(ROOT)
    TraderMenu.Render(menu)

    App.ClearEvents(APP)
    local result = UiApps.Launch(APP)
    if result ~= nil and result ~= AppLaunchResults.APP_LAUNCH_SUCCESS then
        Bind.Remove(ROOT)
        Util.Warn("The trader menu did not launch.", {
            { "Resource", owner },
            { "Result", AppLaunchResults:ToString(result) },
        })
        return nil, result == AppLaunchResults.APP_LAUNCH_BLOCKED and "busy" or "error"
    end

    -- Watch for interrupts only once the open can no longer fail
    local watch = Interrupts.Watch(enabled)
    TraderMenu.serial = TraderMenu.serial + 1
    menu.id = TraderMenu.serial
    menu.watch = watch
    menu.startedAt = GetGameTimer()
    TraderMenu.current = menu
    syncBoard(menu)
    Util.Trace("The trader menu opened:", { { "Owner", owner } })

    CreateThread(function()
        while TraderMenu.current == menu and runFrame(menu) do
            Wait(0)
        end
    end)

    return menu.id, nil
end

--- Gets the menu on screen when it has an id.
---@param id integer
---@return table? menu Nil when that menu closed.
function TraderMenu.Get(id)
    local menu = TraderMenu.current
    if menu and menu.id == id then return menu end
    return nil
end

--- Merges parts into the menu on screen and writes what changed.
---@param id integer The menu's id.
---@param patch table The keys to change.
---@return boolean ok False when that menu closed.
function TraderMenu.Update(id, patch)
    local menu = TraderMenu.Get(id)
    if not menu then return false end

    TraderMenu.MergeParts(menu, patch)

    TraderMenu.Render(menu)
    syncBoard(menu)
    return true
end

--- Closes the menu on screen, with the app's close animation.
---@param id integer? The menu's id; any menu when nil.
---@param reason string? Why: "script" by default.
---@return boolean closing False when that menu isn't open.
function TraderMenu.Close(id, reason)
    local menu = TraderMenu.current
    if not menu or (id ~= nil and menu.id ~= id) then return false end

    menu.closeReason = menu.closeReason or reason or "script"
    return true
end

--- Closes the menu on screen at once, as when the resource stops and no frame
--- follows.
---@param reason string Why it closed.
function TraderMenu.CloseNow(reason)
    if not TraderMenu.current then return end

    if App.IsRunning(APP) then
        App.Close(APP, true)
    end

    finish(reason)
end

-- Close the menu when any resource turns the suite's UIs off, and tell the player
-- why
Interrupts.OnDisable = function(text)
    local menu = TraderMenu.current
    if not menu then return end

    TraderMenu.Close(menu.id, "disabled")
    if menu.notify then
        Interrupts.Notify(text or Interrupts.GetReasonText("now"), Config.notifyDurationMs)
    end
end
