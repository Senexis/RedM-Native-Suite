-- The texts the season page, the VIP pages and the toasts share: a text a
-- resource set, else the resource's own with the pass's names filled in

local Text <const> = NativeLib.Text

---@class Texts
local Texts = {}
NativeRewards.Texts = Texts

--- Gets one of the resource's texts, as a string.
---@param key string The text's key in locales/en.lua.
---@param values table? Its values.
---@return string text
function Texts.Get(key, values)
    return Text.Translate(key, values)
end

--- Gets the values the resource's own texts fill in: the pass's name, its VIP
--- track's name and the day it ends.
---@param pass table The pass.
---@return table values name, vipName, date.
function Texts.GetValues(pass)
    return {
        name = Text.ToString(pass.name),
        vipName = Text.ToString(pass.vipName),
        date = pass.ends and Text.ToString(pass.ends) or Texts.Get("pages.noEnd"),
    }
end

--- Gets a text a resource set, else one of the resource's own.
---@param own any The text that was set, or false.
---@param key string The resource's text, as Texts.Get takes it.
---@param values table Its values.
---@return string text
function Texts.Pick(own, key, values)
    if own then return Text.ToString(own) end
    return Texts.Get(key, values)
end

--- Gets the texts of one of the VIP pages.
---@param pass table The pass.
---@param page string "purchase", "welcome" or "info".
---@return string title
---@return string body
---@return string text
function Texts.GetPage(pass, page)
    local values = Texts.GetValues(pass)
    local title = Texts.Pick(pass[page .. "Title"], ("pages.%s.title"):format(page), values)
    local body = Texts.Pick(pass[page .. "Body"], ("pages.%s.body"):format(page), values)
    local text = Texts.Pick(pass[page .. "Text"], ("pages.%s.text"):format(page), values)
    return title, body, text
end

--- Gets the text of a reward's prompt.
---@param pass table The pass.
---@param reward table The reward.
---@return string text
function Texts.GetPrompt(pass, reward)
    if not reward.prompt then return "" end
    return Texts.Pick(reward.promptText, "prompts." .. reward.prompt, Texts.GetValues(pass))
end
