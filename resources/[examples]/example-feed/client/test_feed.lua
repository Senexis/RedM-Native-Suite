-- Command for the feed's unknown parameters:
-- /test_feed <kind> [data|display|flag <slot> <value>]...
-- posts one message with any data slot, display slot or trailing flag set, so
-- each unknown parameter can be tried in game. Kinds: toast, dual, tip,
-- rankup, transaction, shard, shard3, update, mission, reticle, warning, error,
-- death

local Feed <const> = NativeLib.Feed

-- The message each kind posts before the slots are set
local KINDS <const> = {
    toast = function(options)
        options.title = "Test Toast"
        options.text = "Data and display slots"
        options.icon = { dict = "hud_toasts", texture = "toast_catalogue" }
        return Feed.PostToast(options)
    end,
    dual = function(options)
        options.title = "Test Dual Layer"
        options.text = "Data and display slots"
        options.icon = { dict = 370323314, texture = "ABILITY_CARDS_ICON_COMBAT" }
        options.background = {
            dict = 370323314,
            texture = "ABILITY_CARDS_BACKGROUND",
            color = "ABILITY_CARD_COMBAT_TIER_3",
        }
        return Feed.PostToast(options)
    end,
    tip = function(options)
        options.title = "Test Tip"
        options.text = "Data and display slots"
        options.icon = { dict = "hud_toasts", texture = "toast_catalogue" }
        options.tip = true
        return Feed.PostToast(options)
    end,
    rankup = function(options)
        options.title = "Test Rank Up"
        options.text = "Data and display slots"
        options.rank = 7
        return Feed.PostRankUp(options)
    end,
    transaction = function(options)
        options.text = "Test Transaction"
        options.icon = { dict = "inventory_items", texture = "generic_envelope" }
        options.durationMs = 2000
        return Feed.PostTransaction(options)
    end,
    shard = function(options)
        options.title = "Test Shard"
        options.subtitle = "Data and display slots"
        return Feed.PostShard(options)
    end,
    shard3 = function(options)
        options.title = "Test Shard"
        options.subtitle = "Second line"
        options.text = "Third line"
        return Feed.PostShard(options)
    end,
    update = function(options)
        options.text = "Test game update"
        return Feed.PostGameUpdate(options)
    end,
    mission = function(options)
        options.text = "Test Mission"
        return Feed.PostMissionName(options)
    end,
    reticle = function(options)
        options.text = "+1"
        return Feed.PostReticleMessage(options)
    end,
    warning = function(options)
        options.title = "Test Warning"
        options.text = "Data and display slots"
        options.buttons = {
            accept = "IB_YES",
            back = "IB_NO",
            option = "IB_RETRY",
            optionAlt = "IB_EXIT",
        }
        return Feed.PostAlert(options)
    end,
    error = function(options)
        options.style = "error"
        options.title = "Test Error"
        options.text = "Data and display slots"
        return Feed.PostAlert(options)
    end,
    death = function(options)
        options.style = "death"
        options.title = "Test Death"
        return Feed.PostAlert(options)
    end,
}

RegisterCommand("test_feed", function(_, arguments)
    local post = KINDS[arguments[1] or ""]
    if not post then
        print("[ExampleFeed] /test_feed <kind> [data|display|flag <slot> <value>]...")
        return
    end

    local options = {
        dataSlots = {},
        displaySlots = {},
        flags = {},
        onButton = function(button, id)
            print(("[ExampleFeed] Alert %d: the player pressed %s."):format(id, button))
        end,
    }

    -- Read the slots: each is a struct, a 1-based slot and a number
    local index = 2
    while arguments[index + 2] do
        local struct = arguments[index]
        local slot = tonumber(arguments[index + 1])
        local value = tonumber(arguments[index + 2])
        if slot and value then
            if struct == "data" then
                options.dataSlots[slot] = value
            elseif struct == "display" then
                options.displaySlots[slot] = value
            elseif struct == "flag" then
                options.flags[slot] = value ~= 0
            end
        end

        index = index + 3
    end

    print(("[ExampleFeed] Posted, id %s."):format(tostring(post(options))))
end, false)
