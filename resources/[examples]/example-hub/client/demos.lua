-- The hub example: /hub opens the game's hub page with a rewards tile and four
-- sample coupons, /hub coupons the coupons page, and the subcommands change the
-- tile and the coupons. Holding a coupon's Use prompt marks it used: native-hub
-- only sends the use event, and the example decides what using a coupon does.
-- Every coupon has a footer. Only the public API is used: NativeHub from
-- @native-hub/client/api.lua and the library's Text for this resource's own texts

local Text <const> = NativeLib.Text

-- The sample coupons: their texts' keys in locales/en.lua and their pictures
local SAMPLES <const> = {
    {
        key = "stable",
        icon = { "inventory_items", "consumable_pineapples_can" },
        image = { "award_bundle_ammo_elephant", "award_bundle_ammo_elephant" },
        location = true,
        star = true,
        time = true,
        tooltipTime = true,
    },
    {
        key = "tailor",
        icon = { "inventory_items", "kit_player_pocketwatch" },
        location = true,
    },
    {
        key = "fence",
        icon = { "inventory_items", "consumable_lock_breaker" },
        locked = true,
    },
    {
        key = "ammo",
        icon = { "inventory_items", "ammo_arrow_fire" },
        image = { "ammo_season_box_22_tranquilizer", "ammo_season_box_22_tranquilizer" },
        location = true,
        time = true,
        tooltipTime = true,
    },
}

-- The rank the tile shows, and the coupons added with /hub add so far
local rank = 12
local extras = 0

--- Gets one of this example's texts.
---@param key string The text's key in locales/en.lua.
---@param values table? The values it fills in.
---@return table text
local function translate(key, values)
    return Text.Translate(key, values)
end

--- Gets a sample coupon's keys.
---@param sample table The sample.
---@return table keys
local function getCouponKeys(sample)
    local key = sample.key
    return {
        name = translate(key .. "Name"),
        description = translate(key .. "Description"),
        location = sample.location and translate(key .. "Location") or false,
        locked = sample.locked and translate(key .. "Locked") or false,
        icon = sample.icon,
        image = sample.image or false,
        enabled = not sample.locked,
        star = sample.star == true,
        time = sample.time == true,
        tooltip = translate(key .. "Tooltip"),
        tooltipTime = sample.tooltipTime == true,
        prompt = translate("use"),
        promptEnabled = not sample.locked,
    }
end

--- Sets the tile's rank line.
local function setRank()
    NativeHub.GetTile():SetText(translate("rank", { rank = rank }))
end

--- Sets the tile and the sample coupons, in place of the ones there were.
local function setSample()
    NativeHub.ClearCoupons()
    extras = 0
    for _, sample in ipairs(SAMPLES) do
        NativeHub.AddCoupon(getCouponKeys(sample))
    end

    NativeHub.GetTile():Update({ vip = false, color = "COLOR_WHITE", enabled = true })
    setRank()
end

--- Marks a coupon used: dimmed, its prompt gone and its footer saying so.
---@param coupon table The coupon's handle.
local function markUsed(coupon)
    coupon:Update({
        enabled = false,
        prompt = false,
        star = false,
        time = false,
        tooltip = translate("usedTooltip"),
        tooltipTime = false,
    })
end

NativeHub.AddEventHandler("use", function(event)
    local coupon = event.coupon
    markUsed(coupon)
    print(Text.ToString(translate("usedPrint", { name = Text.ToString(coupon:GetName()) })))
end)

-- native-hub forgets what this resource set when it restarts
NativeHub.AddEventHandler("start", setSample)

--- Opens a page from a thread, printing why it didn't open.
---@param page string "hub" or "coupons".
local function open(page)
    CreateThread(function()
        local ok, reason = NativeHub.Open({ page = page })
        if not ok then
            print(("NativeHub.Open: %s"):format(tostring(reason)))
        end
    end)
end

--- Adds a bonus coupon at the end of the list.
local function addExtra()
    extras = extras + 1
    local name = translate("extraName", { number = extras })
    NativeHub.AddCoupon({
        name = name,
        description = translate("extraDescription"),
        icon = { "inventory_items", "consumable_apple" },
        tooltip = translate("extraTooltip"),
        prompt = translate("use"),
    })
    print(Text.ToString(translate("added", { name = Text.ToString(name) })))
end

--- Gets a coupon by its place in the list.
---@param text string? The place, from 1.
---@return table? coupon
local function getCoupon(text)
    local number = tonumber(text)
    local coupon = number and NativeHub.GetCoupons()[number]
    if not coupon then
        print(Text.ToString(translate("noCoupon", { number = tostring(text) })))
    end

    return coupon
end

RegisterCommand("hub", function(_, arguments)
    local command = arguments[1]
    if command == nil then
        open("hub")
    elseif command == "coupons" then
        open("coupons")
    elseif command == "vip" then
        local vip = not NativeHub.GetTile():GetVip()
        NativeHub.GetTile():Update({ vip = vip, color = vip and "COLOR_VIP" or "COLOR_WHITE" })
    elseif command == "rank" then
        rank = math.tointeger(tonumber(arguments[2])) or rank
        setRank()
    elseif command == "lock" then
        local enabled = not NativeHub.GetTile():GetEnabled()
        NativeHub.GetTile():SetEnabled(enabled)
    elseif command == "add" then
        addExtra()
    elseif command == "remove" then
        local coupon = getCoupon(arguments[2])
        if coupon then
            coupon:Remove()
        end
    elseif command == "use" then
        local coupon = getCoupon(arguments[2])
        if coupon then
            markUsed(coupon)
        end
    elseif command == "clear" then
        NativeHub.ClearCoupons()
        print(Text.ToString(translate("cleared")))
    elseif command == "reset" then
        setSample()
    elseif command == "off" then
        NativeHub.Close()
    else
        print("/hub [coupons|vip|rank <n>|lock|add|remove <n>|use <n>|clear|reset|off]")
    end
end, false)

setSample()
