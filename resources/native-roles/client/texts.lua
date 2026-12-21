-- The texts the role cards, the role's page and the toasts share: a role's names
-- (its own, else its style's), tiers and kits, prices, and the lines the game
-- writes for a rank, with the game's own texts first

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Styles <const> = NativeRoles.Styles
local State <const> = NativeRoles.State

---@class Texts
local Texts = {}
NativeRoles.Texts = Texts

--- Gets one of the resource's texts, as a string.
---@param key string The text's key in locales/en.lua.
---@param values table? Its values.
---@return string text
function Texts.Get(key, values)
    return Text.Translate(key, values)
end

--- Gets one of the game's texts with its numbered placeholders filled.
---@param text table The game text, from NativeLib.Text.GetGameText.
---@param ... any The values.
---@return string text
function Texts.Fill(text, ...)
    return Text.FillNumbered(Text.ToString(text), ...)
end

--- Gets a text of a role: its own, else its style's.
---@param role table The role.
---@param key string "name", "description", "tooltip" or "rankUp".
---@return any text A text value, or nil.
function Texts.GetRoleText(role, key)
    if role[key] then return role[key] end

    local style = Styles.Get(role.style or nil)
    return style and style[key] or nil
end

--- Gets a role's name.
---@param role table The role.
---@return string name
function Texts.GetName(role)
    local name = Texts.GetRoleText(role, "name")
    return name ~= nil and Text.ToString(name) or role.id
end

--- Gets the name of a tab's tier: the role's own, the game's (Novice ...
--- Prestigious), else the tab's ranks.
---@param role table The role.
---@param tab integer The tab, from 1.
---@return any text
function Texts.GetTier(role, tab)
    local own = role.tiers and role.tiers[tab]
    if own then return own end

    local tier = Styles.GetTier(tab)
    if tier then return tier end

    local first = State.GetFirstRank(tab)
    return Texts.Get("page.tab", { first = first, last = first + State.TAB_SIZE - 1 })
end

--- Gets the heading of a tab's kit: the role's own, the game's (Novice Kit ...),
--- else the tier's name with "Kit".
---@param role table The role.
---@param tab integer The tab, from 1.
---@return any text
function Texts.GetKit(role, tab)
    local own = role.kits and role.kits[tab]
    if own then return own end
    if not role.tiers or role.tiers[tab] == nil then
        local kit = Styles.GetKit(tab)
        if kit then return kit end
    end

    return Texts.Get("page.kit", { tier = Text.ToString(Texts.GetTier(role, tab)) })
end

--- Checks whether a price costs nothing.
---@param price table The price.
---@return boolean
function Texts.IsFree(price)
    return (price.cash or 0) == 0 and (price.gold or 0) == 0
end

--- Gets a price as text: money as the game writes it, or gold bars.
---@param price table { cash = dollars } or { gold = bars }.
---@return string text
function Texts.GetPrice(price)
    if price.gold then
        return Texts.Get("gold", {
            amount = Format.Number(price.gold, price.gold % 1 == 0 and 0 or 2),
        })
    end

    return Format.Money(price.cash or 0)
end

--- Gets the progress line of a role's card: its own text, else the game's
--- "450/1000XP".
---@param role table The role.
---@return string text
function Texts.GetCardProgress(role)
    if role.progressText then return Text.ToString(role.progressText) end

    local value, max = Util.GetProgress(role)
    return Texts.Fill(Text.GetGameText("RP_XP"), value, max)
end

--- Gets the line of a focused rank: its own text, else the game's for its status
--- (complete, its progress, or locked).
---@param rank table The rank.
---@param number integer The rank's number.
---@return string text
function Texts.GetRankLine(rank, number)
    if rank.progressText then return Text.ToString(rank.progressText) end

    if rank.status == "complete" then
        return Texts.Fill(Text.GetGameText("RP_RANK_COMPLETE"), number)
    end
    if rank.status == "locked" then
        return Texts.Fill(Text.GetGameText("RP_RANK_LOCKED"), number)
    end

    local value, max = Util.GetProgress(rank)
    return Texts.Fill(Text.GetGameText("RP_RANK_XP"), number, value, max)
end

--- Gets the line under a reward or item that says what it is worth.
---@param entry table The rank or item.
---@return string text "" when it has no retail price.
function Texts.GetRetail(entry)
    if not entry.retail then return "" end
    return Texts.Get("page.retail", { price = Format.Money(entry.retail) })
end
