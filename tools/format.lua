-- Formats the repository's Lua files. Run from the repo root:
--   lua5.4 tools/format.lua                 format every file in place
--   lua5.4 tools/format.lua a.lua b.lua     format only these files
--   lua5.4 tools/format.lua --check         exit 1 if anything would change
--
-- StyLua (stylua.toml) does the formatting and puts every block on its own lines.
-- There is no line width limit, so StyLua would put any table on one line; this
-- adds three house rules on top:
--   - A table that makes its line longer than SHORT_LINE gets one field per line.
--     StyLua keeps a table expanded when a line break follows its {, so one is put
--     there and StyLua runs again.
--   - An if whose body is a single short return stays on one line: `if not ok
--     then return end`.
--   - A whole-line comment holds at most 80 characters of text; longer paragraphs
--     are rewrapped

package.path = "tests/?.lua;" .. package.path
local CfxLua = require("mocks.cfxlua")

-- Tables longer than this are expanded, and an if with a return is joined only
-- within it
local SHORT_LINE = 100

-- StyLua runs at most this many times per file while tables are still being
-- expanded
local MAX_PASSES = 10
local check = false
local only = {}
for _, argument in ipairs(arg) do
    if argument == "--check" then
        check = true
    else
        only[#only + 1] = argument
    end
end

--- Runs a shell command and returns its output lines.
---@param command string
---@return string[]
local function lines(command)
    local out = {}
    local pipe = assert(io.popen(command))
    for line in pipe:lines() do
        out[#out + 1] = line
    end

    pipe:close()
    return out
end

--- Reads a whole file.
---@param path string
---@return string
local function read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("a")
    file:close()
    return source
end

--- Lists the files to format: the given paths, or else every tracked Lua file. The
--- fxmanifest files are left out: they keep their unparenthesised directives (see
--- .styluaignore).
---@param paths string[] The command line's paths; none means every file.
---@return string[] files
local function listFiles(paths)
    local files = {}
    for _, path in ipairs(#paths > 0 and paths or lines("git ls-files '*.lua'")) do
        if not path:find("fxmanifest%.lua$") then
            files[#files + 1] = path
        end
    end

    return files
end

--- Puts a line break after the { of each outermost table that alone makes its
--- line longer than SHORT_LINE, outside regions StyLua ignores. StyLua's next
--- pass then shows whether the tables inside still need it.
---@param source string
---@return string
---@return boolean expanded Whether any table was expanded.
local function expandTables(source)
    local code = CfxLua.codeOnly(source)
    local insertAt = {}
    local lineStart = 1
    local ignored = false
    while lineStart <= #code do
        local lineEnd = (code:find("\n", lineStart, true) or #code + 1) - 1
        local line = source:sub(lineStart, lineEnd)
        local length = utf8.len(line) or lineEnd - lineStart + 1

        -- Leave the lines StyLua ignores as they are
        if line:find("^%s*%-%- stylua: ignore start") then
            ignored = true
        elseif line:find("^%s*%-%- stylua: ignore end") then
            ignored = false
        end

        if length > SHORT_LINE and not ignored then
            local open = {}
            local position = lineStart
            while position <= lineEnd do
                local char = code:sub(position, position)
                if char == "{" then
                    open[#open + 1] = position
                elseif char == "}" and #open > 0 then
                    local opening = table.remove(open)
                    local fields = position - opening - 1
                    if #open == 0 and fields > 0 and length - fields <= SHORT_LINE then
                        insertAt[#insertAt + 1] = opening
                    end
                end

                position = position + 1
            end
        end

        lineStart = lineEnd + 2
    end

    if #insertAt == 0 then return source, false end

    local out = {}
    local copied = 0
    for _, opening in ipairs(insertAt) do
        out[#out + 1] = source:sub(copied + 1, opening) .. "\n"
        copied = opening
    end

    out[#out + 1] = source:sub(copied + 1)
    return table.concat(out), true
end

--- Splits source into its lines, without the empty line after its final newline.
---@param source string
---@return string[] result
local function splitLines(source)
    local result = {}
    for line in (source .. "\n"):gmatch("(.-)\n") do
        result[#result + 1] = line
    end

    if result[#result] == "" then
        result[#result] = nil
    end

    return result
end

--- Joins `if condition then` / `return ...` / `end` into one line where it fits.
---@param source string
---@return string
local function collapseReturns(source)
    local input = splitLines(source)

    local out = {}
    local lineIndex = 1
    while lineIndex <= #input do
        local indent, condition = input[lineIndex]:match("^(%s*)(if .+ then)$")
        local returnLine = indent and input[lineIndex + 1] and input[lineIndex + 1]:match("^" .. indent .. "    (return.*)$")
        local joined = returnLine and ("%s%s %s end"):format(indent, condition, returnLine)
        if joined and input[lineIndex + 2] == indent .. "end" and not returnLine:find("--", 1, true) and #joined <= SHORT_LINE then
            out[#out + 1] = joined
            lineIndex = lineIndex + 3
        else
            out[#out + 1] = input[lineIndex]
            lineIndex = lineIndex + 1
        end
    end

    return table.concat(out, "\n") .. "\n"
end

-- A comment line holds at most this many characters of text after its "-- " or
-- "--- "
local COMMENT_TEXT = 80

--- Splits a tag line's text into the part that stays together (the tag, its name
--- and its type) and the description after it. Types may hold spaces inside
--- brackets, as in fun(a: b).
---@param text string The text after "--- ", starting with "@".
---@return string head The tag, name and type.
---@return string description The rest, possibly empty.
local function splitTag(text)
    local tag = text:match("^@(%w+)")
    local wordsBefore = ({
        param = 2,
        field = 2,
        ["return"] = 1,
        class = 1,
        type = 1,
        alias = 1,
    })[tag]
    if not wordsBefore then return text, "" end

    local position = #tag + 2
    local words = 0
    while words < wordsBefore and position <= #text do
        position = text:find("%S", position) or #text + 1
        local depth = 0
        while position <= #text do
            local character = text:sub(position, position)
            if character == "(" or character == "<" or character == "{" or character == "[" then
                depth = depth + 1
            elseif character == ")" or character == ">" or character == "}" or character == "]" then
                depth = depth - 1
            elseif character == " " and depth <= 0 and text:sub(position - 1, position - 1) ~= ":" and text:sub(position - 1, position - 1) ~= "," then
                break
            end

            position = position + 1
        end

        words = words + 1
    end

    return text:sub(1, position - 1), (text:sub(position):gsub("^%s+", ""))
end

--- Splits comment text into words, keeping each `code` span whole so it never
--- breaks across lines.
---@param text string The text.
---@return string[] words The words.
local function splitWords(text)
    local words = {}
    local current = ""
    local inCode = false
    for character in text:gmatch(utf8.charpattern) do
        if character == "`" then
            inCode = not inCode
        end

        if character == " " and not inCode then
            if current ~= "" then
                words[#words + 1] = current
            end

            current = ""
        else
            current = current .. character
        end
    end

    if current ~= "" then
        words[#words + 1] = current
    end

    return words
end

--- Fills words into lines of at most COMMENT_TEXT characters of text.
---@param first string The first line's start: a tag head or a list marker, or "".
---@param words string[] The words.
---@param hanging string What each later line starts with.
---@return string[] texts One text a line.
local function fillWords(first, words, hanging)
    local texts = {}
    local current = first
    for _, word in ipairs(words) do
        local candidate = current .. " " .. word
        if current:match("^%s*$") or current:match(" $") then
            candidate = current .. word
        end

        if utf8.len(candidate) > COMMENT_TEXT and current:match("%S") and not current:match(" $") then
            texts[#texts + 1] = current
            current = hanging .. word
        else
            current = candidate
        end
    end

    texts[#texts + 1] = current
    return texts
end

--- Finds the comment parts of each line, leaving out long strings and comments
--- and fenced code.
---@param input string[] The file's lines.
---@return table<integer, table> parts The parts by line index.
local function getCommentParts(input)
    local parts = {}
    local longEnd = nil
    local fenced = false
    for index, line in ipairs(input) do
        if longEnd then
            if line:find(longEnd, 1, true) then
                longEnd = nil
            end
        else
            local indent, prefix, text = line:match("^(%s*)(%-%-%-?) ?(.*)$")
            local level = line:match("%[(=*)%[")
            if level and not line:find("]" .. level .. "]", 1, true) then
                longEnd = "]" .. level .. "]"
            elseif indent and not text:match("^%[=*%[") then
                if text:match("^```") then
                    fenced = not fenced
                elseif not fenced then
                    parts[index] = { indent = indent, prefix = prefix, text = text }
                end
            end
        end
    end
    return parts
end

--- Gets how a comment line starts a paragraph: its marker or tag head, its hanging
--- indent and its words, or nil when it stays as it is.
---@param part table The line's comment parts.
---@return table? start
local function getParagraphStart(part)
    local text = part.text
    if text == "" or text:match("^[=-]+$") or text:match("^|") then return nil end
    if text:match("^@") then
        local head, description = splitTag(text)
        return { first = head, hanging = "", rest = description }
    end

    local marker = text:match("^(%s*[-*] )") or text:match("^(%s*%d+%. )")
    if marker then
        return {
            first = marker,
            hanging = (" "):rep(#marker),
            rest = text:sub(#marker + 1),
            list = true,
        }
    end

    if text:match("^%s") then return nil end
    return { first = "", hanging = "", rest = text }
end

--- Wraps whole-line comments whose text runs past COMMENT_TEXT characters, a
--- paragraph at a time: consecutive comment lines with the same indent and prefix.
--- Banners, tables, code examples and indented lines stay as they are; a list item
--- wraps under its own text, and a tag line (---@param) wraps its description onto
--- plain lines after it.
---@param source string
---@return string
local function wrapComments(source)
    local input = splitLines(source)
    local parts = getCommentParts(input)

    local out = {}
    local index = 1
    while index <= #input do
        local part = parts[index]
        local start = part and getParagraphStart(part)
        if not start then
            out[#out + 1] = input[index]
            index = index + 1
        else
            -- Gather the paragraph: plain lines with the same indent and prefix, or a list
            -- item's lines under its text
            local last = index
            local tooLong = utf8.len(part.text) > COMMENT_TEXT
            while parts[last + 1] and parts[last + 1].indent == part.indent and parts[last + 1].prefix == part.prefix do
                local text = parts[last + 1].text
                local continues
                if start.list then
                    continues = text:sub(1, #start.hanging) == start.hanging and text:sub(#start.hanging + 1, #start.hanging + 1):match("%S") ~= nil
                else
                    local next = getParagraphStart(parts[last + 1])
                    continues = next ~= nil and next.first == ""
                end

                if not continues then
                    break
                end
                last = last + 1
                tooLong = tooLong or utf8.len(text) > COMMENT_TEXT
            end

            if not tooLong then
                for line = index, last do
                    out[#out + 1] = input[line]
                end
            else
                local paragraph = { start.rest }
                for line = index + 1, last do
                    paragraph[#paragraph + 1] = parts[line].text
                end

                -- A tag line keeps its prefix against the tag, as in ---@param
                local texts = fillWords(start.first, splitWords(table.concat(paragraph, " ")), start.hanging)
                for lineIndex, text in ipairs(texts) do
                    local space = " "
                    if lineIndex == 1 and text:match("^@") then
                        space = ""
                    end

                    out[#out + 1] = (part.indent .. part.prefix .. space .. text):gsub("%s+$", "")
                end
            end

            index = last + 1
        end
    end

    return table.concat(out, "\n") .. "\n"
end

local files = listFiles(only)
local before = {}
if check then
    for _, path in ipairs(files) do
        before[path] = read(path)
    end
end

--- Writes a whole file.
---@param path string
---@param source string
local function write(path, source)
    local file = assert(io.open(path, "wb"))
    file:write(source)
    file:close()
end

--- Runs StyLua on a list of files in place.
---@param paths string[]
local function stylua(paths)
    local targets = {}
    for index, path in ipairs(paths) do
        targets[index] = ("%q"):format(path)
    end

    assert(os.execute("stylua " .. table.concat(targets, " ")), "stylua failed; is it installed?")
end

local pending = files
for _ = 1, MAX_PASSES do
    if #pending == 0 then
        break
    end

    stylua(pending)

    local expanded = {}
    for _, path in ipairs(pending) do
        local source, any = expandTables(read(path))
        if any then
            write(path, source)
            expanded[#expanded + 1] = path
        end
    end

    pending = expanded
end

if #pending > 0 then
    stylua(pending)
end

local changed = {}
for _, path in ipairs(files) do
    local source = read(path)
    local done = wrapComments(collapseReturns(source))
    if done ~= source then
        write(path, done)
    end
    if check and read(path) ~= before[path] then
        changed[#changed + 1] = path
        write(path, before[path])
    end
end

if check and #changed > 0 then
    print("Not formatted:\n  " .. table.concat(changed, "\n  "))
    os.exit(1)
end
