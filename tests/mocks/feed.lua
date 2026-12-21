-- Mocks of the game's feed natives that NativeLib.Feed calls: every post with
-- its structs, the find, update and channel natives, the sticky alerts' states
-- and the channels cleared. A test installs it after the mocks of lib.lua:
--   require("mocks.feed").Install(Mock)
-- It takes the sample toast's native over from lib.lua, so Mock.toasts stays
-- empty while it is installed

local Feed = {}

-- The natives that post to the feed, by hash, with the kind each posts
local POSTS <const> = {
    [0xB2920B9760F0F36B] = "ticker",
    [0x049D5C615BD38BAD] = "help",
    [0x860DDFE97CC94DF0] = "oneShard",
    [0xA6F4216AB10EB08E] = "twoShard",
    [0x02BCC0FE9EBA3529] = "threeShard",
    [0x8D1249BD28791878] = "gameUpdate",
    [0x2024F4F333095FB1] = "missionName",
    [0x893128CDB4B81FBB] = "reticle",
    [0xB249EBCB30DD88E0] = "transaction",
    [0x3F9FDDBA79117C69] = "rankUp",
    [0x26E87218390E6729] = "toast",
    [0xC927890AA64E9661] = "dualToast",
    [0xAFF5BE9BA496CE40] = "collectorToast",
    [0x38838A646FB30AAE] = "naturalistToast",
    [0x339E16B41780FC35] = "warning",
    [0x9F2CC2439A04E7BA] = "error",
    [0x815C4065AE6E6071] = "death",
    [0xC48152BC6B3E821C] = "voiceChat",
    [0x18D6869FBFFEC0F8] = "tipToast",
}

-- The other feed natives, by hash, with the name their calls are kept under
local CALLS <const> = {
    [0x4E88A65968A55C78] = "findHelp",
    [0x0FD07141AD048AAE] = "findMessage",
    [0xBC6F454E310124DA] = "updateAlert",
    [0x6035E8FBCA32AC5E] = "clearAll",
    [0xB7223B91CD6B7E07] = "isChannelReady",
    [0x6D85126F6CCF02C9] = "setChannelValue",
    [0xC5C395C60B542A3C] = "isStickyChannelActive",
}

-- _UI_STICKY_FEED_GET_MESSAGE_STATE, and the states it answers
local GET_STICKY_STATE <const> = 0x07954320D77F6A3D
local STICKY_SHOWN <const> = 4
local STICKY_GONE <const> = 6

--- Reads a struct of 8-byte slots, as the feed natives get it.
---@param Mock table The mock.
---@param buffer table The DataView's blob.
---@return integer[] values
local function readSlots(Mock, buffer)
    local view = Mock.DataView.Wrap(buffer)
    local values = {}
    for index = 1, buffer:len() // 8 do
        values[index] = view:GetInt64((index - 1) * 8)
    end

    return values
end

--- Installs the mocks into the mock's globals. Mock.feedPosts lists each post,
--- { kind, id, data, display, arguments } with the structs as slot values;
--- Mock.feedCalls keeps the last arguments of each other native by name;
--- Mock.clearedFeedChannels lists { channel, first, second } per clear;
--- Mock.clearedStickyMessages lists the alert ids taken off; Mock.feedReads
--- lists the channels whose current message was read.
---@param Mock table The mock, with the mocks of lib.lua installed.
function Feed.Install(Mock)
    local globals = Mock.globals
    Mock.feedPosts = {}
    Mock.feedCalls = {}
    Mock.clearedFeedChannels = {}
    Mock.clearedStickyMessages = {}
    Mock.feedReads = {}
    local stickyStates = {}

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local kind = POSTS[nativeHash]
        if kind then
            local arguments = table.pack(...)
            local post = {
                kind = kind,
                id = #Mock.feedPosts + 1,
                data = readSlots(Mock, arguments[1]),
                display = readSlots(Mock, arguments[2]),
                arguments = arguments,
            }
            Mock.feedPosts[post.id] = post
            stickyStates[post.id] = STICKY_SHOWN
            return post.id
        end

        if CALLS[nativeHash] then
            Mock.feedCalls[CALLS[nativeHash]] = table.pack(...)
            return 0
        end

        if nativeHash == GET_STICKY_STATE then return stickyStates[(...)] or STICKY_GONE end

        return invoke(nativeHash, ...)
    end

    --- Records a channel cleared in Mock.clearedFeedChannels.
    globals.UiFeedClearChannel = function(channel, first, second)
        Mock.clearedFeedChannels[#Mock.clearedFeedChannels + 1] = { channel, first, second }
    end

    --- Records the channel read in Mock.feedReads; answers message 7.
    globals.UiFeedGetCurrentMessage = function(channel)
        Mock.feedReads[#Mock.feedReads + 1] = channel
        return 7
    end

    --- Takes an alert off: records it in Mock.clearedStickyMessages.
    globals.UiStickyFeedClearMessage = function(id)
        Mock.clearedStickyMessages[#Mock.clearedStickyMessages + 1] = id
        stickyStates[id] = STICKY_GONE
    end
end

return Feed
