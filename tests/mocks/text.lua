-- The game's text: the keys the resources show, text entries they add and
-- lookups by key or hash

local Hashes = require("mocks.hashes")

local Text = {}

--- Installs the text natives into the mock.
---@param Mock table The mock, from require("mocks").
---@param context table The state the mock's parts share.
function Text.Install(Mock, context)
    local joaat = Hashes.Joaat
    local u32 = Hashes.U32
    local globals = context.globals
    local texts = {
        IB_SELECT = "Select",
        IB_BACK = "Back",
        IB_EXIT = "Exit",
        IB_ADJUST = "Adjust",
        SHOP_INDEX_CLOSING = "Closing",
        SHOP_WEAPON_STAT_DAMAGE = "Damage",
        IB_PRICE = "Price",
        SHOP_INFO = "Info",
        SHOP_STATS = "Stats",
        SHOP_RECIPE = "Recipe",
        SHOP_BUYER = "Buyers",
    }

    -- The game's text for the keys the resources show (tools/gen_game_text.lua
    -- writes it)

    for key, text in pairs(require("mocks.game_text")) do
        texts[key] = texts[key] or text
    end

    local byHash = {}
    for key, text in pairs(texts) do
        byHash[u32(joaat(key))] = text
    end

    -- The game's "Owned" price text, a hashed key
    byHash[0xEE3167CA] = "Owned"

    globals.AddTextEntry = function(key, text)
        texts[key] = text
        byHash[u32(joaat(key))] = text
    end

    --- Looks up a key or a hash. An unknown key reads as the key itself, an unknown
    --- hash as "".
    globals.GetStringFromHashKey = function(keyOrHash)
        if type(keyOrHash) == "string" then return texts[keyOrHash] or keyOrHash end
        return byHash[u32(keyOrHash)] or ""
    end

    --- Checks whether a key has a text.
    globals.DoesTextLabelExist = function(key)
        return texts[key] ~= nil
    end

    --- Gets the text of a hash, or nil when the hash is nil, 0 or unknown.
    ---@param hashOrKey integer?
    ---@return string?
    function Mock.text(hashOrKey)
        if hashOrKey == nil or hashOrKey == 0 then return nil end
        return byHash[u32(hashOrKey)]
    end
end

return Text
