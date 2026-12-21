-- Checks the house rules of docs/notes/code-style.md that StyLua and luacheck
-- can't. Run from the repo root:
--   lua5.4 tools/style.lua                     check every file
--   lua5.4 tools/style.lua a.lua b.lua         check only these files
--   lua5.4 tools/style.lua --rules a,b         check only these rules
--   lua5.4 tools/style.lua --summary           count the findings by rule
--
-- Each finding prints as `path:line: [rule] message`. The rules are listed in
-- RULES below, and the style guide's "Checked by tools/style.lua" section says
-- which rule each one enforces

-- The rules, by id, with the message a finding prints
local RULES = {
    ["native-constant"] = "a native hash in a constant: call the native by name, or pass the hash inline to Citizen.InvokeNative",
    ["invoke-hash"] = "Citizen.InvokeNative takes its hash inline (0x and 16 digits), never a variable or a table field",
    ["invoke-name"] = "Citizen.InvokeNative needs the native's database name in a trailing comment (-- _NAME)",
    ["hash-key"] = "GetHashKey: use `name` for a constant name, joaat(value) otherwise",
    ["buffer"] = "hand-made buffer: use DataView (DataView.ArrayBuffer, Set/Get by byte offset, :Buffer())",
    ["short-name"] = "single-letter or abbreviated name: say what it holds (only _ and x, y, z stay short)",
    ["docblock"] = "a named function without a LuaLS docblock (--- summary, ---@param, ---@return)",
    ["doc-verb"] = "a docblock summary starts with a third-person verb (Gets, Checks whether, Builds)",
    ["docblock-sentences"] = "a docblock summary is at most 2 sentences",
    ["pascal-case"] = "functions on a table are PascalCase, local functions camelCase",
    ["comment-width"] = "at most 80 characters of comment text a line (after the indent and --)",
    ["comment-history"] = "comments state how the code works now: no TODOs, history, PR or test-run references, spec tags or v1 comparisons",
    ["unit-comment"] = "a unit goes in the name (_MS, Ms, _M, _DEG), not in a trailing comment",
    ["table-insert"] = "append with t[#t + 1] = value; table.insert only for a long dotted name",
    ["one-assignment"] = "one assignment per line (a call's several results excepted)",
    ["and-or"] = "more than one `or` in an `a and b or c` chain: use if/elseif, usually in a small named helper",
    ["banner"] = "section banners are `-- ` and 67 `=`, a Title Case name line, and the same rule again",
    ["comment-period"] = "a comment ends in a period (only docblocks keep theirs)",
    ["magic-wait"] = "Wait with a number: wait for a condition (Util.WaitFor), or name the time in a constant or Config",
}

-- Names that are abbreviations, matched whole (single letters are checked apart)
local ABBREVIATIONS = {}
for name in ("args arg btn buf cb cfg cnt conf ctx el elem ent err evt fn func idx len ms msg num obj params ptr res ret str tbl tmp val vec"):gmatch("%S+") do
    ABBREVIATIONS[name] = true
end

-- Single letters that stay short: coordinates, and a vector4's w
local SHORT_ALLOWED = { _ = true, x = true, y = true, z = true, w = true }

-- Lua's metamethods, which keep their names
local METAMETHODS = {}
for name in ("__index __newindex __call __tostring __eq __lt __le __len __concat __unm __add __sub __mul __div __mod __pow __gc __close __mode __name __pairs"):gmatch("%S+") do
    METAMETHODS[name] = true
end

-- The files that may pack bytes by hand: DataView itself, and the mock's
-- stand-in for CfxLua's string.blob that DataView is built on
local BUFFER_FILES = {
    ["resources/native-lib/shared/dataview.lua"] = true,
    ["tests/mocks/blobs.lua"] = true,
}

-- Comment text that tells history or plans instead of how the code works now
local HISTORY_PATTERNS = {
    "%f[%a]TODO%f[%A]",
    "%f[%a]FIXME%f[%A]",
    "%f[%a]XXX%f[%A]",
    "%f[%a]HACK%f[%A]",
    "%f[%a]PR #?%d",
    "%f[%w]#%d%d+%f[%D]",
    "%f[%a][Vv]1%f[%W]",
    "%f[%a]run %d",
    "%f[%a]test run",
    "(%(%u%u?%d+%))",
    "(%(%u%u%u?%d+[,%-] ?%u)",
}

-- A banner rule line
local BANNER <const> = "-- " .. ("="):rep(67)

-- The luaunit fixture methods, which keep luaunit's names in test files
local FIXTURES = { setUp = true, tearDown = true }

-- ===================================================================
-- Reading Files
-- ===================================================================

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

--- Lists the files to check: the given paths, or else every tracked Lua file. The
--- fxmanifest files are left out: they are declarative (see exclude_files in
--- .luacheckrc).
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

--- Splits source into lines, each with its code (strings blanked to "") and its
--- line comment. A line inside a long comment or long string has no code and no
--- comment.
---@param source string The file's text.
---@return { text: string, code: string, comment: string? }[] lines One entry a
--- line.
local function scanLines(source)
    local result = {}
    local longEnd = nil
    local longIsComment = false
    for text in (source .. "\n"):gmatch("([^\n]*)\n") do
        local code = {}
        local comment = nil
        local position = 1
        while position <= #text do
            if longEnd then
                local stop = text:find(longEnd, position, true)
                if not stop then
                    position = #text + 1
                else
                    if not longIsComment then
                        code[#code + 1] = '""'
                    end

                    position = stop + #longEnd
                    longEnd = nil
                end
            else
                local character = text:sub(position, position)
                if text:sub(position, position + 1) == "--" then
                    local level = text:match("^%-%-%[(=*)%[", position)
                    if level then
                        longEnd = "]" .. level .. "]"
                        longIsComment = true
                        position = position + 4 + #level
                    else
                        comment = text:sub(position + 2)
                        position = #text + 1
                    end
                elseif character == "[" and text:match("^%[=*%[", position) then
                    local level = text:match("^%[(=*)%[", position)
                    longEnd = "]" .. level .. "]"
                    longIsComment = false
                    position = position + 2 + #level
                elseif character == '"' or character == "'" or character == "`" then
                    local stop = position + 1
                    while stop <= #text and text:sub(stop, stop) ~= character do
                        if text:sub(stop, stop) == "\\" then
                            stop = stop + 1
                        end

                        stop = stop + 1
                    end

                    code[#code + 1] = character == "`" and "`h`" or '""'
                    position = stop + 1
                else
                    code[#code + 1] = character
                    position = position + 1
                end
            end
        end

        result[#result + 1] = { text = text, code = table.concat(code), comment = comment }
    end

    return result
end

-- ===================================================================
-- Rules
-- ===================================================================

--- Checks whether a name is too short or an abbreviation.
---@param name string The name.
---@return boolean short Whether the rule flags it.
local function isShortName(name)
    if SHORT_ALLOWED[name] then return false end
    if #name == 1 then return true end
    return ABBREVIATIONS[name] == true
end

--- Finds the names a line declares: locals, loop variables and function parameters.
---@param code string The line's code.
---@return string[] names The declared names.
local function getDeclaredNames(code)
    local names = {}
    local locals = code:match("^%s*local%s+([%w_,%s]-)%s*=") or code:match("^%s*local%s+([%w_,%s]+)%s*$")
    if locals and not code:match("^%s*local%s+function") then
        for name in locals:gmatch("[%a_][%w_]*") do
            names[#names + 1] = name
        end
    end

    local loop = code:match("^%s*for%s+([%w_,%s]-)%s+in%s") or code:match("^%s*for%s+([%w_]+)%s*=")
    if loop then
        for name in loop:gmatch("[%a_][%w_]*") do
            names[#names + 1] = name
        end
    end

    for parameters in code:gmatch("function%s*[%w_.:]*%s*(%b())") do
        for name in parameters:gmatch("[%a_][%w_]*") do
            names[#names + 1] = name
        end
    end

    return names
end

--- Counts the commas outside brackets in a piece of code.
---@param code string The code.
---@return integer count The top-level commas.
local function countTopLevelCommas(code)
    local depth = 0
    local count = 0
    for character in code:gmatch(".") do
        if character == "(" or character == "{" or character == "[" then
            depth = depth + 1
        elseif character == ")" or character == "}" or character == "]" then
            depth = depth - 1
        elseif character == "," and depth == 0 then
            count = count + 1
        end
    end

    return count
end

--- Checks whether an assignment sets more than one name to more than one plain
--- value.
---@param code string The line's code.
---@return boolean several Whether the rule flags it.
local function isSeveralAssignments(code)
    local targets, values = code:match("^%s*local%s+([%w_,%s]-)%s*=%s*(.+)$")
    if not targets then
        targets, values = code:match("^%s*([%w_.%[%]]+%s*,[%w_.%[%],%s]-)%s*=%s*(.+)$")
    end

    if not targets or not targets:find(",") then return false end
    if countTopLevelCommas(values) == 0 then return false end

    -- A swap (a, b = b, a) is one step
    local first, second = targets:match("^%s*(.-)%s*,%s*(.-)%s*$")
    return values:gsub("%s", "") ~= ("%s,%s"):format(second, first):gsub("%s", "")
end

--- Checks whether a line is an expression with an `and` followed by more than one
--- `or` at the same bracket depth, before a comma ends the expression.
---@param code string The line's code.
---@return boolean chain Whether the rule flags it.
local function isAndOrChain(code)
    if code:match("^%s*if%s") or code:match("^%s*elseif%s") or code:match("^%s*while%s") then
        return false
    end
    if not (code:find("=", 1, true) or code:match("^%s*return%s")) then return false end

    -- Split the code into words and brackets, then follow each `and` to the end of its
    -- expression
    local symbols = {}
    for symbol in code:gsub("[%w_]+", " %0 "):gmatch("%S+") do
        symbols[#symbols + 1] = symbol
    end

    for start, symbol in ipairs(symbols) do
        if symbol == "and" then
            local depth = 0
            local count = 0
            for index = start + 1, #symbols do
                local next = symbols[index]
                for character in next:gmatch("[%(%{%[%)%}%],]") do
                    if character == "(" or character == "{" or character == "[" then
                        depth = depth + 1
                    elseif character == "," and depth == 0 then
                        depth = -1
                    elseif character ~= "," then
                        depth = depth - 1
                    end
                end

                if depth < 0 then
                    break
                end
                if next == "or" and depth == 0 then
                    count = count + 1
                end
            end

            if count >= 2 then return true end
        end
    end

    return false
end

--- Finds the first line of the docblock that ends just above a function.
---@param scanned table[] The file's scanned lines.
---@param functionLine integer The function's line.
---@return integer first The docblock's first line.
local function getDocblockStart(scanned, functionLine)
    local first = functionLine - 1
    while first > 1 and scanned[first - 1].comment and scanned[first - 1].comment:sub(1, 1) == "-" and scanned[first - 1].code:match("^%s*$") do
        first = first - 1
    end

    return first
end

--- Gets the first word of a docblock summary, or nil when the docblock has none.
---@param scanned table[] The file's scanned lines.
---@param functionLine integer The function's line.
---@return string? word The summary's first word.
local function getSummaryWord(scanned, functionLine)
    for index = getDocblockStart(scanned, functionLine), functionLine - 1 do
        local text = scanned[index].comment:sub(2)
        if not text:match("^%s*@") and text:match("%S") then return text:match("^%s*([%a']+)") end
    end

    return nil
end

-- Abbreviations and the ellipsis, whose period ends no sentence, matched at the
-- end of the text up to that period
local SENTENCE_ABBREVIATIONS = {
    "%f[%a]e%.g%.$",
    "%f[%a]i%.e%.$",
    "%f[%a]etc%.$",
    "%f[%a]vs%.$",
    "%.%.%.$",
}

--- Counts the sentences in a docblock summary: the `---` lines before the first
--- `---@`.
---@param scanned table[] The file's scanned lines.
---@param functionLine integer The function's line.
---@return integer count The summary's sentences, 0 when it has none.
local function countSummarySentences(scanned, functionLine)
    local parts = {}
    for index = getDocblockStart(scanned, functionLine), functionLine - 1 do
        local text = scanned[index].comment:sub(2)
        -- A tag or a blank "---" line ends the summary; a paragraph of details
        -- may follow the blank line
        if text:match("^%s*@") or (#parts > 0 and text:match("^%s*$")) then
            break
        end

        parts[#parts + 1] = text
    end

    local summary = table.concat(parts, " "):match("^%s*(.-)%s*$")
    if summary == "" then return 0 end

    -- Every `.`, `!` or `?` followed by a space ends a sentence inside the
    -- summary; the summary's own end closes the last one
    local count = 1
    for position in summary:gmatch("()[%.!?]%s") do
        local before = summary:sub(1, position):lower()
        local isAbbreviation = false
        for _, pattern in ipairs(SENTENCE_ABBREVIATIONS) do
            if before:match(pattern) then
                isAbbreviation = true
                break
            end
        end

        if not isAbbreviation then
            count = count + 1
        end
    end

    return count
end

--- Checks the native and hash rules of one line.
---@param context table The line's check, from checkFile.
local function checkNatives(context)
    local path = context.path
    local isTool = context.isTool
    local report = context.report
    local scanned = context.scanned
    local lineNumber = context.lineNumber
    local code = scanned[lineNumber].code
    local comment = scanned[lineNumber].comment

    if not isTool and code:match("^%s*local%s+[%u%d_]+%s*<const>%s*=%s*0x%x%x%x%x%x%x%x%x%x+%s*$") then
        report(lineNumber, "native-constant")
    end

    local invoke = code:match("InvokeNative%s*%(%s*(.*)$")
    if invoke and not code:match("function") then
        if not isTool and not invoke:match("^0x%x+%f[^%x]") then
            if invoke ~= "" or not scanned[lineNumber + 1].code:match("^%s*0x%x+") then
                report(lineNumber, "invoke-hash")
            end
        end

        -- A call split over lines names the native after the hash on the next line
        local nameComment = comment
        if invoke:match("^%s*$") and scanned[lineNumber + 1] then
            nameComment = scanned[lineNumber + 1].comment
        end

        local named = nameComment and (nameComment:match("^%s*_?[%u%d_]+%s*$") or nameComment:match("^%s*_0x%x+%s*$"))
        if not isTool and not named then
            report(lineNumber, "invoke-name")
        end
    end

    if code:find("GetHashKey", 1, true) then
        report(lineNumber, "hash-key")
    end

    if not BUFFER_FILES[path] and (code:find("string.pack", 1, true) or code:find("string.blob", 1, true) or code:find("blob_unpack", 1, true) or code:find("string.unpack", 1, true)) then
        report(lineNumber, "buffer")
    end
end

--- Checks the names one line declares.
---@param context table The line's check, from checkFile.
local function checkNames(context)
    local report = context.report
    local lineNumber = context.lineNumber
    local code = context.scanned[lineNumber].code

    for _, name in ipairs(getDeclaredNames(code)) do
        if isShortName(name) then
            report(lineNumber, "short-name")
            break
        end
    end
end

--- Checks the function names and docblocks of one line.
---@param context table The line's check, from checkFile.
local function checkFunctions(context)
    local isTool = context.isTool
    local isTest = context.isTest
    local report = context.report
    local scanned = context.scanned
    local lineNumber = context.lineNumber
    local code = scanned[lineNumber].code

    local tableFunction = code:match("^%s*function%s+[%w_]+[.:]([%w_]+)%s*%(")
    local localFunction = code:match("^%s*local%s+function%s+([%w_]+)%s*%(")

    -- A test file's luaunit test cases and fixtures are named by luaunit
    -- and say what they check in their names
    local isTestCase = isTest and tableFunction ~= nil and (tableFunction:match("^test_") ~= nil or FIXTURES[tableFunction] == true)
    if not isTool and not isTestCase and ((tableFunction and not METAMETHODS[tableFunction] and not tableFunction:match("^%u")) or (localFunction and localFunction:match("^%u"))) then
        report(lineNumber, "pascal-case")
    end

    -- Docblocks
    if not isTestCase and (tableFunction or localFunction or code:match("^%s*function%s+[%w_]+%s*%(")) then
        local previous = scanned[lineNumber - 1]
        if not (previous and previous.comment and previous.comment:sub(1, 1) == "-") then
            report(lineNumber, "docblock")
        else
            local word = getSummaryWord(scanned, lineNumber)
            if word and not word:match("s$") then
                report(lineNumber, "doc-verb")
            end

            if countSummarySentences(scanned, lineNumber) > 2 then
                report(lineNumber, "docblock-sentences")
            end
        end
    end
end

--- Checks the appends, assignments, and/or chains and waits of one line.
---@param context table The line's check, from checkFile.
local function checkCode(context)
    local isTool = context.isTool
    local report = context.report
    local lineNumber = context.lineNumber
    local code = context.scanned[lineNumber].code

    -- Only an append (two arguments) has t[#t + 1]; an insert at a position stays
    local inserted = code:match("table%.insert%s*(%b())")
    if inserted and inserted:match("^%(%s*[%w_]+%s*,") and countTopLevelCommas(inserted:sub(2, -2)) == 1 then
        report(lineNumber, "table-insert")
    end

    if isSeveralAssignments(code) then
        report(lineNumber, "one-assignment")
    end

    if isAndOrChain(code) then
        report(lineNumber, "and-or")
    end

    local waited = code:match("%f[%w_.:]Wait%s*%(%s*(%d+)%s*%)")
    if waited and tonumber(waited) > 0 and not isTool then
        report(lineNumber, "magic-wait")
    end
end

--- Checks the comment of one line: its banner, width, period, history and units.
---@param context table The line's check, from checkFile.
local function checkComments(context)
    local report = context.report
    local scanned = context.scanned
    local lineNumber = context.lineNumber
    local line = scanned[lineNumber]
    local code = line.code
    local comment = line.comment

    if comment then
        local text = comment:gsub("^%-?%s?", "")
        local isBannerLine = line.text:match("^%s*%-%- ?=+%s*$")
        if isBannerLine and line.text:match("^%s*(.-)%s*$") ~= BANNER then
            report(lineNumber, "banner")
        end

        if #text > 80 and not isBannerLine and not text:match("https?://") then
            report(lineNumber, "comment-width")
        end

        local nextLine = scanned[lineNumber + 1]
        local continues = nextLine and nextLine.comment and not nextLine.code:match("%S") and nextLine.comment:sub(1, 1) ~= "-"
        if comment:sub(1, 1) ~= "-" and not isBannerLine and text:match("%.%s*$") and not text:match("%.%.%.%s*$") and not continues then
            report(lineNumber, "comment-period")
        end

        for _, pattern in ipairs(HISTORY_PATTERNS) do
            local found = text:match(pattern)
            if found and not found:match("^%(F%d+%)$") then
                report(lineNumber, "comment-history")
                break
            end
        end

        if code:match("%S") and text:lower():match("^%s*in%s+") == nil then
            local unit = text:lower():match("^%s*(%a+)")
            if unit == "ms" or unit == "milliseconds" or unit == "seconds" or unit == "meters" or unit == "degrees" then
                report(lineNumber, "unit-comment")
            end
        end
    end
end

--- Checks one file and adds its findings.
---@param path string The file's path.
---@param findings string[] Where findings go.
local function checkFile(path, findings)
    local scanned = scanLines(read(path))
    -- The mocks follow the tools' rules: they keep the API names tests call
    -- and the hashes of the natives they stand in for
    local isTool = path:match("^tools/") ~= nil or path:match("^tests/mocks/") ~= nil
    local isTest = path:match("^tests/") ~= nil

    --- Adds a finding.
    ---@param lineNumber integer The line.
    ---@param rule string The rule's id.
    local function report(lineNumber, rule)
        findings[#findings + 1] = ("%s:%d: [%s] %s"):format(path, lineNumber, rule, RULES[rule])
    end

    local context = {
        path = path,
        scanned = scanned,
        isTool = isTool,
        isTest = isTest,
        report = report,
    }
    for lineNumber in ipairs(scanned) do
        context.lineNumber = lineNumber
        checkNatives(context)
        checkNames(context)
        checkFunctions(context)
        checkCode(context)
        checkComments(context)
    end
end

-- ===================================================================
-- Main
-- ===================================================================

local only = nil
local summary = false
local paths = {}
local index = 1
while index <= #arg do
    if arg[index] == "--rules" then
        only = {}
        for rule in (arg[index + 1] or ""):gmatch("[^,]+") do
            assert(RULES[rule], ("unknown rule '%s'"):format(rule))
            only[rule] = true
        end

        index = index + 1
    elseif arg[index] == "--summary" then
        summary = true
    else
        paths[#paths + 1] = arg[index]
    end

    index = index + 1
end

local files = listFiles(paths)

local findings = {}
for _, path in ipairs(files) do
    checkFile(path, findings)
end

-- Keep the chosen rules, then print each finding or the count of each rule
local kept = {}
local counts = {}
for _, finding in ipairs(findings) do
    local rule = finding:match(":%d+: %[([%w-]+)%]")
    if not only or only[rule] then
        kept[#kept + 1] = finding
        counts[rule] = (counts[rule] or 0) + 1
    end
end

if summary then
    local rules = {}
    for rule in pairs(counts) do
        rules[#rules + 1] = rule
    end

    -- Equal counts are ordered by name, so every run prints the same summary
    table.sort(rules, function(first, second)
        if counts[first] ~= counts[second] then return counts[first] > counts[second] end

        return first < second
    end)

    for _, rule in ipairs(rules) do
        print(("%6d  %s"):format(counts[rule], rule))
    end
else
    for _, finding in ipairs(kept) do
        print(finding)
    end
end

print(("%d files checked, %d findings"):format(#files, #kept))
if #kept > 0 then
    os.exit(1)
end
