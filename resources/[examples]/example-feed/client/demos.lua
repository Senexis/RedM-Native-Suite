-- The feed example: /feeddemo posts each of the game's feed messages through
-- NativeLib.Feed, so you can see every kind and every option the feed takes.
-- /feeddemo lists the demos, /feeddemo <name> posts one, /feeddemo all posts
-- them one after the other and /feeddemo off takes them off. Each message is
-- one call: the options say what it shows, the library posts it with the
-- game's native. The alerts print the button the player pressed, and the
-- event toast prints what its prompt sends on its UI event channel

local Text <const> = NativeLib.Text
local Feed <const> = NativeLib.Feed
local UiEvents <const> = NativeLib.UiEvents

-- The UI event channel the event toast's prompt sends on, and how long we read
-- it after posting
local EVENT_CHANNEL <const> = "example_feed"
local EVENT_WATCH_MS <const> = 15000

-- How long /feeddemo all waits between two messages
local STEP_MS <const> = 4000

-- How long the alert with no button stays before we take it off
local LOCKED_ALERT_MS <const> = 5000

-- The texture dictionary of Red Dead Online's ability card toasts, by its hash
local ABILITY_CARD_DICT <const> = 370323314

-- How long the notice shows before we find it by its text and take it off
local FIND_HELP_MS <const> = 3000

-- The resource whose HUD a game update shows over, how long that HUD shows,
-- and how often and how many times we post the update while its scene loads
local HUD_RESOURCE <const> = "native-hud"
local UPDATE_HUD_MS <const> = 6000
local UPDATE_RETRY_MS <const> = 250
local UPDATE_TRIES <const> = 12

-- How long the ticker shows, longer than the library's 3 seconds
local TICKER_MS <const> = 5000

-- How long the toasts show before we clear their channel
local CLEAR_CHANNEL_MS <const> = 2000

-- How many toasts the clear demo posts
local CLEAR_TOAST_COUNT <const> = 3

-- The countdown alert: where it starts and how long each second takes
local COUNTDOWN_FROM <const> = 5
local COUNTDOWN_STEP_MS <const> = 1000

-- The ids of the messages and alerts on screen, for /feeddemo off
local shown = {}
local alerts = {}

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleFeed] " .. text)
end

--- Keeps a feed message's id, for /feeddemo off.
---@param id integer? The id the post gave.
local function keep(id)
    shown[#shown + 1] = id
    say(("Posted, id %s."):format(tostring(id)))
end

--- Prints the button the player pressed on an alert.
---@param button string The button's name.
---@param id integer The alert's id.
local function printButton(button, id)
    say(("Alert %d: the player pressed %s."):format(id, button))
end

--- Posts a sticky alert and keeps its id.
---@param options table The alert, as Feed.PostAlert takes it.
---@return integer id
local function postAlert(options)
    options.onButton = printButton
    options.onCleared = function(id)
        say(("Alert %d was cleared by the game."):format(id))
    end

    local id = Feed.PostAlert(options)
    alerts[#alerts + 1] = id
    say(("Alert posted, id %s."):format(tostring(id)))
    return id
end

--- Loads native-hud's API into this resource when native-hud runs: a game update
--- shows only in the score timer's feed, which only a native-hud HUD puts on
--- screen.
---@return boolean loaded
local function loadHud()
    if NativeHud then return true end
    if GetResourceState(HUD_RESOURCE) ~= "started" then return false end

    local source = LoadResourceFile(HUD_RESOURCE, "client/api.lua")
    if not source then return false end

    load(source, "@@native-hud/client/api.lua", "t")()
    return NativeHud ~= nil
end

--- Posts a game update over a native-hud timer, retrying until the timer's scene
--- has loaded, since the game drops it before then. Without native-hud: id 0.
local function postGameUpdate()
    local options = { text = Text.Translate("update.lead"), color = "COLOR_RED" }
    if not loadHud() then
        keep(Feed.PostGameUpdate(options))
        say("A game update shows only over a native-hud HUD: start native-hud and post it again.")
        return
    end

    local hud = NativeHud.Show({ layout = "timer", timer = { countdownMs = UPDATE_HUD_MS } })
    CreateThread(function()
        -- The HUD's scene loads over a few frames
        local id = 0
        for _ = 1, UPDATE_TRIES do
            Wait(UPDATE_RETRY_MS)
            id = Feed.PostGameUpdate(options)
            if id ~= 0 then
                break
            end
        end

        keep(id)
        Wait(UPDATE_HUD_MS)
        if hud then
            hud:Hide()
        end
    end)
end

--- Reads the event toast's channel for a while and prints what arrives.
local function watchEvents()
    CreateThread(function()
        local endsAt = GetSystemTime() + EVENT_WATCH_MS
        while GetSystemTime() < endsAt do
            UiEvents.Drain(EVENT_CHANNEL, function(event)
                say(("UI event on %s: event %s, int %d, hash %s, datastore %d."):format(EVENT_CHANNEL, NativeLib.Util.ToHex(event.event), event.intParam, NativeLib.Util.ToHex(event.hash), event.datastore))
            end)
            Wait(0)
        end
    end)
end

-- Each demo, by its name in /feeddemo, in the order /feeddemo all posts them
local DEMOS = {
    {
        name = "shard",
        about = "a shard with its heading alone",
        post = function()
            keep(Feed.PostShard({
                title = Text.Translate("shard.title"),
                sound = { name = "match_start", soundSet = "rdro_gamemode_generic_sounds" },
            }))
        end,
    },
    {
        name = "shard2",
        about = "a shard with a line under the heading",
        post = function()
            keep(Feed.PostShard({
                title = Text.Translate("shard.title"),
                subtitle = Text.Translate("shard.subtitle"),
                durationMs = 5000,
            }))
        end,
    },
    {
        name = "shard3",
        about = "a shard with two lines under the heading",
        post = function()
            keep(Feed.PostShard({
                title = Text.Translate("shard.title"),
                subtitle = Text.Translate("shard.subtitle"),
                text = Text.Translate("shard.text"),
                sound = { name = "match_end", soundSet = "RDRO_Adversary_Sounds" },
            }))
        end,
    },
    {
        name = "update",
        about = "a game update in a posse's color",
        post = postGameUpdate,
    },
    {
        name = "mission",
        about = "a mission's name",
        post = function()
            keep(Feed.PostMissionName({ text = Text.Translate("mission.name") }))
        end,
    },
    {
        name = "reticle",
        about = "a plain message by the reticle",
        post = function()
            keep(Feed.PostReticleMessage({ text = Text.Translate("reticle.penalty") }))
        end,
    },
    {
        name = "reticle2",
        about = "a reticle message on its background",
        post = function()
            keep(Feed.PostReticleMessage({
                text = Text.Translate("reticle.points"),
                special = true,
            }))
        end,
    },
    {
        name = "voice",
        about = "who is talking on voice chat, in a posse's color",
        post = function()
            local id = Feed.PostVoiceChat({
                text = Text.Translate("voice.name"),
                color = "COLOR_BLUE",
            })
            keep(id)
            if id == 0 then
                say("The game shows who talks only while voice chat is on: Settings, Audio, Voice Chat.")
            end
        end,
    },
    {
        name = "help",
        about = "a notice, found by its text and taken off after 3 seconds",
        post = function()
            local text = Text.Translate("help.text")
            Feed.PostHelp(text, FIND_HELP_MS * 2)
            CreateThread(function()
                Wait(FIND_HELP_MS)
                local id = Feed.FindHelp(text)
                say(("Found the notice by its text: id %d."):format(id))
                Feed.Remove(id)
            end)
        end,
    },
    {
        name = "ticker",
        about = "a ticker line at the middle right, for about 3 seconds",
        post = function()
            keep(Feed.PostTicker(Text.Translate("ticker.text"), TICKER_MS))
            say("A ticker goes by itself after about 3 seconds; /feeddemo off takes it off early.")
        end,
    },
    {
        name = "clear",
        about = "three toasts, then their channel cleared after 2 seconds",
        post = function()
            for index = 1, CLEAR_TOAST_COUNT do
                keep(Feed.PostToast({
                    title = Text.Translate("toast.clearTitle", { index = index }),
                    text = Text.Translate("toast.clearText"),
                    icon = { dict = "hud_toasts", texture = "toast_catalogue" },
                }))
            end

            CreateThread(function()
                Wait(CLEAR_CHANNEL_MS)
                say(("The toasts channel shows message %d; clearing it."):format(Feed.GetCurrentMessage("TOAST")))
                Feed.ClearChannel("TOAST")
            end)
        end,
    },
    {
        name = "cash",
        about = "a transaction with a small icon",
        post = function()
            keep(Feed.PostTransaction({
                text = Text.Translate("transaction.cash"),
                icon = { dict = "itemtype_textures", texture = "itemtype_cash" },
                durationMs = 2000,
            }))
        end,
    },
    {
        name = "pelt",
        about = "a transaction with an inventory item's big icon and three quality stars",
        post = function()
            keep(Feed.PostTransaction({
                text = Text.Translate("transaction.bear"),
                icon = { dict = "satchel_textures", texture = "animal_bear_black" },
                quality = 3,
                durationMs = 2000,
            }))
        end,
    },
    {
        name = "weapon",
        about = "a transaction with a weapon's wide icon",
        post = function()
            keep(Feed.PostTransaction({
                text = Text.Translate("transaction.revolver"),
                icon = { dict = "multiwheel_weapons", texture = "weapon_revolver_doubleaction" },
                durationMs = 2000,
            }))
        end,
    },
    {
        name = "loss",
        about = "a red transaction for an item lost",
        post = function()
            keep(Feed.PostTransaction({
                text = Text.Translate("transaction.lost", { count = 5 }),
                icon = { dict = "ammo_types", texture = "ammo_arrow" },
                negative = true,
                color = "COLOR_RED",
                sound = { name = "Transaction_Negative", soundSet = "Transaction_Feed_Sounds" },
                durationMs = 2000,
            }))
        end,
    },
    {
        name = "long",
        about = "a transaction whose text doesn't fit",
        post = function()
            keep(Feed.PostTransaction({
                text = Text.Translate("transaction.long"),
                icon = { dict = "inventory_items", texture = "generic_envelope" },
                color = "COLOR_OBJECTIVE",
                durationMs = 2000,
            }))
        end,
    },
    {
        name = "toast",
        about = "a plain toast with a gold icon and a second line",
        post = function()
            keep(Feed.PostToast({
                title = Text.Translate("toast.title"),
                text = Text.Translate("toast.text"),
                icon = { dict = "hud_toasts", texture = "toast_catalogue", color = "COLOR_GOLD" },
                interactionText = Text.Translate("toast.line"),
                sound = { name = "Mission_Complete_Enter", soundSet = "Mission_Complete_Sounds" },
            }))
        end,
    },
    {
        name = "app",
        about = "a toast whose prompt opens the rewards app",
        post = function()
            keep(Feed.PostToast({
                title = Text.Translate("toast.appTitle"),
                text = Text.Translate("toast.appText"),
                app = "rewards",
                interactionText = Text.Translate("toast.appPrompt"),
            }))
        end,
    },
    {
        name = "event",
        about = "a toast whose prompt sends a UI event, printed here",
        post = function()
            keep(Feed.PostToast({
                title = Text.Translate("toast.eventTitle"),
                text = Text.Translate("toast.eventText"),
                channel = EVENT_CHANNEL,
                hash = "EXAMPLE_FEED_EVENT",
                int = 7,
                interactionText = Text.Translate("toast.eventPrompt"),
                highPriority = true,
            }))
            watchEvents()
        end,
    },
    {
        name = "now",
        about = "a toast shown at once instead of queuing",
        post = function()
            keep(Feed.PostToast({
                title = Text.Translate("toast.nowTitle"),
                text = Text.Translate("toast.nowText"),
                icon = { dict = "hud_toasts", texture = "toast_catalogue" },
                immediate = true,
            }))
        end,
    },
    {
        name = "dual",
        about = "a dual-layer toast: an ability card's icon on its tier's background",
        post = function()
            -- Red Dead Online's ability card toast: its dictionary's name isn't
            -- known, so it goes by its hash
            keep(Feed.PostToast({
                title = Text.Translate("toast.dualTitle"),
                text = Text.Translate("toast.dualText"),
                icon = { dict = ABILITY_CARD_DICT, texture = "ABILITY_CARDS_ICON_COMBAT" },
                background = {
                    dict = ABILITY_CARD_DICT,
                    texture = "ABILITY_CARDS_BACKGROUND",
                    color = "ABILITY_CARD_COMBAT_TIER_3",
                },
            }))
        end,
    },
    {
        name = "dual2",
        about = "a dual-layer toast with the hud_toasts ability textures",
        post = function()
            keep(Feed.PostToast({
                title = Text.Translate("toast.dualTitle"),
                text = Text.Translate("toast.dualText"),
                icon = { dict = "hud_toasts", texture = "toast_mp_ability_combat" },
                background = {
                    dict = "hud_toasts",
                    texture = "toast_mp_ability_bg",
                    color = "ABILITY_CARD_COMBAT_TIER_3",
                },
            }))
        end,
    },
    {
        name = "collector",
        about = "a collector toast whose prompt opens the weekly collection",
        post = function()
            keep(Feed.PostToast({
                title = Text.Translate("toast.collectorTitle"),
                text = Text.Translate("toast.collectorText"),
                icon = { dict = "hud_toasts", texture = "toast_catalogue" },
                collection = "WEEKLY_COLLECTABLES",
                interactionText = Text.Translate("toast.appPrompt"),
            }))
        end,
    },
    {
        name = "naturalist",
        about = "a toast posted as the field guide's, opening the naturalist app",
        post = function()
            keep(Feed.PostToast({
                title = Text.Translate("toast.naturalistTitle"),
                text = Text.Translate("toast.naturalistText"),
                icon = { dict = "hud_toasts", texture = "toast_catalogue" },
                app = "naturalist",
                appLink = true,
                interactionText = Text.Translate("toast.appPrompt"),
            }))
        end,
    },
    {
        name = "rankup",
        about = "a rank-up toast with the rank on its badge",
        post = function()
            keep(Feed.PostRankUp({
                title = Text.Translate("rankUp.title"),
                text = Text.Translate("rankUp.text"),
                rank = 5,
                icon = {
                    dict = "toasts_mp_generic",
                    texture = "mp_rank_toast",
                    color = "COLOR_TOKENS",
                },
            }))
        end,
    },
    {
        name = "warning",
        about = "a warning alert with four buttons, two of them held",
        post = function()
            postAlert({
                title = Text.Translate("alert.warningTitle"),
                text = Text.Translate("alert.warningText"),
                buttons = {
                    accept = "IB_YES",
                    back = "IB_NO",
                    option = { text = "IB_RETRY", held = true },
                    optionAlt = { text = "IB_EXIT", held = true },
                },
            })
        end,
    },
    {
        name = "error",
        about = "an error alert with an OK button",
        post = function()
            postAlert({
                style = "error",
                title = Text.Translate("alert.errorTitle"),
                text = Text.Translate("alert.errorText"),
            })
        end,
    },
    {
        name = "death",
        about = "a death alert with its sound",
        post = function()
            postAlert({
                style = "death",
                title = Text.Translate("alert.deathTitle"),
                buttons = { accept = "IB_ACCEPT", back = "IB_BACK" },
                sound = { name = "TITLE_SCREEN_ENTER", soundSet = "DEATH_FAIL_RESPAWN_SOUNDS" },
            })
        end,
    },
    {
        name = "countdown",
        about = "an error alert that counts down from 5, then goes",
        post = function()
            local id = postAlert({
                style = "error",
                title = Text.Translate("alert.countdownTitle"),
                text = Text.Translate("alert.countdownText", { seconds = COUNTDOWN_FROM }),
                buttons = {},
            })
            CreateThread(function()
                for seconds = COUNTDOWN_FROM - 1, 1, -1 do
                    Wait(COUNTDOWN_STEP_MS)
                    if not Feed.IsAlertShowing(id) then return end

                    Feed.UpdateAlert(id, {
                        title = Text.Translate("alert.countdownTitle"),
                        text = Text.Translate("alert.countdownText", { seconds = seconds }),
                    })
                end

                Wait(COUNTDOWN_STEP_MS)
                say(("Any alert showing: %s."):format(tostring(Feed.IsAlertScreenActive())))
                Feed.RemoveAlert(id)
            end)
        end,
    },
    {
        name = "locked",
        about = "an alert with no button, taken off after 5 seconds",
        post = function()
            local id = postAlert({
                title = Text.Translate("alert.noneTitle"),
                text = Text.Translate("alert.noneText"),
                buttons = {},
            })
            CreateThread(function()
                Wait(LOCKED_ALERT_MS)
                Feed.RemoveAlert(id)
            end)
        end,
    },
}

--- Finds a demo by its name.
---@param name string
---@return table? demo
local function findDemo(name)
    for _, demo in ipairs(DEMOS) do
        if demo.name == name then return demo end
    end
end

--- Takes every message and alert we posted off the screen.
local function removeAll()
    for _, id in ipairs(shown) do
        Feed.Remove(id)
    end

    for _, id in ipairs(alerts) do
        Feed.RemoveAlert(id)
    end

    shown = {}
    alerts = {}
end

RegisterCommand("feeddemo", function(_, arguments)
    local name = arguments[1]
    if name == "off" then
        removeAll()
        return
    end

    if name == "all" then
        CreateThread(function()
            for _, demo in ipairs(DEMOS) do
                if demo.name == "warning" then
                    break
                end

                say(("%s: %s."):format(demo.name, demo.about))
                demo.post()
                Wait(STEP_MS)
            end
        end)
        return
    end

    local demo = name and findDemo(name)
    if demo then
        demo.post()
        return
    end

    for _, each in ipairs(DEMOS) do
        say(("/feeddemo %s: %s"):format(each.name, each.about))
    end
    say("/feeddemo all: every message but the alerts, one after the other; /feeddemo off: takes them off")
end, false)

AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end
    removeAll()
end)
