-- /native_inspect: the resource's own command, for integrators checking the card
--   /native_inspect
--       prints whether the card shows, and every key with who set it

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Card <const> = NativeInspect.Card

-- The keys in the order they print
local KEYS <const> = {
    "visible",
    "title",
    "tip",
    "damage",
    "damageMax",
    "damagePerfectCondition",
    "range",
    "rangeMax",
    "rangePerfectCondition",
    "fireRate",
    "fireRateMax",
    "fireRatePerfectCondition",
    "reloadTime",
    "reloadTimeMax",
    "reloadTimePerfectCondition",
    "accuracy",
    "accuracyMax",
    "accuracyPerfectCondition",
    "condition",
    "conditionMax",
}

RegisterCommand("native_inspect", function()
    local details = {
        { "Shown", tostring(Card.IsShown()) },
        { "Shown by", Card.shownBy or "nobody" },
    }
    for _, key in ipairs(KEYS) do
        local owner = Card.keys:GetOwner(key) or "default"
        details[#details + 1] = { key, ("%s (%s)"):format(Text.ToString(Card.Get(key)), owner) }
    end

    Util.Log("The weapon inspect card:", details)
end, false)
