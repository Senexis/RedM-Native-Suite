-- CfxLua, RedM's Lua, adds compile-time hashes: `name` is the joaat hash of name.
-- Plain Lua 5.4 and luacheck can't read them, so the mock and tools/lint.lua
-- turn each one into its number first, keeping every line where it was

local CfxLua = {}

--- Gets the game's joaat hash of a string, lowercased first, as a signed 32-bit
--- integer like joaat() and `name` give in game.
---@param text any Converted with tostring.
---@return integer
function CfxLua.joaat(text)
    if type(text) == "number" then return text end

    text = tostring(text):lower()
    local hash = 0
    for index = 1, #text do
        hash = (hash + text:byte(index)) & 0xFFFFFFFF
        hash = (hash + (hash << 10)) & 0xFFFFFFFF
        hash = hash ~ (hash >> 6)
    end

    hash = (hash + (hash << 3)) & 0xFFFFFFFF
    hash = hash ~ (hash >> 11)
    hash = (hash + (hash << 15)) & 0xFFFFFFFF
    if hash >= 0x80000000 then
        hash = hash - 0x100000000
    end

    return hash
end

--- Gets the position just past the closing bracket of a long string or comment,
--- such as ]==].
---@param source string
---@param level string The equals signs between the brackets.
---@param from integer Where to start looking.
---@return integer
local function longBracketEnd(source, level, from)
    local _, stop = source:find("]" .. level .. "]", from, true)
    return (stop or #source) + 1
end

--- Gets the position just past the closing quote of a quoted string that starts at
--- start.
---@param source string
---@param start integer The opening quote.
---@return integer
local function quotedEnd(source, start)
    local quote = source:sub(start, start)
    local position = start + 1
    while position <= #source do
        local char = source:sub(position, position)
        if char == "\\" then
            position = position + 2
        elseif char == quote or char == "\n" then
            return position + 1
        else
            position = position + 1
        end
    end

    return position
end

--- Turns CfxLua source into plain Lua: every `name` outside strings and comments
--- becomes its hash in parentheses. Nothing else changes, so line numbers stay the
--- same.
---@param source string
---@return string
function CfxLua.toPlainLua(source)
    local out = {}
    local position = 1
    while position <= #source do
        local char = source:sub(position, position)
        local stop
        if source:sub(position, position + 1) == "--" then
            local level = source:match("^%-%-%[(=*)%[", position)
            if level then
                stop = longBracketEnd(source, level, position)
            else
                stop = source:find("\n", position, true) or #source + 1
            end
        elseif char == '"' or char == "'" then
            stop = quotedEnd(source, position)
        elseif source:match("^%[=*%[", position) then
            stop = longBracketEnd(source, source:match("^%[(=*)%[", position), position)
        elseif char == "`" then
            local closing = assert(source:find("`", position + 1, true), "unclosed ` hash")
            out[#out + 1] = ("(%d)"):format(CfxLua.joaat(source:sub(position + 1, closing - 1)))
            position = closing + 1
        else
            stop = source:find("[-\"'%[`]", position + 1) or #source + 1
        end

        if stop then
            out[#out + 1] = source:sub(position, stop - 1)
            position = stop
        end
    end

    return table.concat(out)
end

--- Blanks out every string and comment: each character in one becomes a space,
--- except line breaks. What is left is only code, at the same positions, so
--- brackets can be matched safely.
---@param source string
---@return string
function CfxLua.codeOnly(source)
    local out = {}
    local position = 1
    while position <= #source do
        local char = source:sub(position, position)
        local stop
        local blank = true
        if source:sub(position, position + 1) == "--" then
            local level = source:match("^%-%-%[(=*)%[", position)
            if level then
                stop = longBracketEnd(source, level, position)
            else
                stop = source:find("\n", position, true) or #source + 1
            end
        elseif char == '"' or char == "'" then
            stop = quotedEnd(source, position)
        elseif source:match("^%[=*%[", position) then
            stop = longBracketEnd(source, source:match("^%[(=*)%[", position), position)
        else
            stop = source:find("[-\"'%[]", position + 1) or #source + 1
            blank = false
        end

        local text = source:sub(position, stop - 1)
        out[#out + 1] = blank and text:gsub("[^\n]", " ") or text
        position = stop
    end

    return table.concat(out)
end

return CfxLua
