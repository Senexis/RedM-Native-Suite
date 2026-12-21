-- /native_fishing: the resource's own command, for integrators checking the card
--   /native_fishing
--       prints whether the card shows, what holds it while another UI has the
--       game's card, and every key with who set it

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Card <const> = NativeFishing.Card

-- The keys in the order they print
local KEYS <const> = { "visible", "title", "text" }

RegisterCommand("native_fishing", function()
    local details = {
        { "Shown", tostring(Card.IsShown()) },
        { "Shown by", Card.shownBy or "nobody" },
        { "Held by", Card.GetHolder() or "nothing" },
        { "On screen", tostring(Card.shown) },
    }
    for _, key in ipairs(KEYS) do
        local owner = Card.keys:GetOwner(key) or "default"
        details[#details + 1] = { key, ("%s (%s)"):format(Text.ToString(Card.Get(key)), owner) }
    end

    Util.Log("The fish info card:", details)
end, false)
