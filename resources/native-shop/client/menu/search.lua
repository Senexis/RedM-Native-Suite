-- The search a menu gets with its search key: a core Search row on top that opens
-- the keyboard, never part of the menu's items. Rows that do not match are left
-- out as hidden rows are, unless the menu filters them itself (filter = false).
-- The Filter and Sort rows go under it, and the list is filtered and sorted here
--
-- An automatic search (search = "auto") shows only once the rows overflow the
-- list, and stays while something is searched
--
-- What was searched stays while the menu is in the shop's stack and goes once the
-- player goes back past the menu or the shop closes

local Util <const> = NativeLib.Util
local State <const> = NativeShop.State
local Styles <const> = NativeShop.Styles
local Scenes <const> = NativeShop.Scenes

local Search = {}
NativeShop.Search = Search

-- The id of the Search row; ids of the menu's own items never start with "__"
Search.ROW_ID = "__search"

-- How many letters the keyboard takes by default
local MAX_LENGTH <const> = 40

-- How tall the shop's list is, and its rows, in the UI's pixels: it shows about
-- eight short rows or four tall ones at once, and scrolls past that
local LIST_HEIGHT <const> = 432
local ROW_HEIGHTS <const> = { short = 50, tall = 108 }

local AUTO <const> = { auto = true }

--- Gets a menu's search options: its search table, an empty one for search = true,
--- one with auto for search = "auto", nil when the menu has no search.
---@param menu table The menu.
---@return table? options
function Search.GetOptions(menu)
    local value = menu.values.search
    if value == true then return {} end
    if value == "auto" then return AUTO end
    if type(value) == "table" then return value end
    return nil
end

--- Checks whether a menu's rows are more than an automatic search waits for: more
--- than its auto number of rows, or taller together than the list, the filter's and
--- the sort's rows included.
---@param menu table The menu.
---@param auto any The search's auto option: true, or a number of rows.
---@param items table[]? The items visible on the tab; read from the menu when not
--- given.
---@return boolean
local function isOverflowing(menu, auto, items)
    -- A lazy list counts all its items, as short rows: they are built only as they
    -- show, and the row stays while its search or filter narrows the list
    if menu.lazy then
        local count = State.GetLazyCount(menu, nil, true)
        if type(auto) == "number" then return count > auto end
        return count * ROW_HEIGHTS.short > LIST_HEIGHT
    end

    if not items then
        items = {}
        local tab = State.GetCurrentTabEntry(menu)
        for _, item in ipairs(menu.items) do
            if item.values.visible ~= false and State.IsOnTab(menu, item, tab) then
                items[#items + 1] = item
            end
        end
    end

    if type(auto) == "number" then return #items > auto end

    -- Add up the rows' heights, starting with the core's own rows that show
    local height = 0
    local coreRow = ROW_HEIGHTS[Styles.Get(State.GetStyle(menu, {
        values = {},
    })).height] or ROW_HEIGHTS.short
    if NativeShop.Filter.IsShown(menu) then
        height = height + coreRow
    end

    if NativeShop.Sort.IsShown(menu) then
        height = height + coreRow
    end

    for _, item in ipairs(items) do
        height = height + (ROW_HEIGHTS[Styles.Get(State.GetStyle(menu, item)).height] or ROW_HEIGHTS.short)
        if height > LIST_HEIGHT then return true end
    end

    return false
end

--- Checks whether a menu shows its search: it has one on a list scene that is not a
--- grid. An automatic search shows once the rows overflow or something is searched.
---@param menu table The menu.
---@param items table[]? The items visible on the tab, when the caller has them.
---@return boolean
function Search.IsShown(menu, items)
    local options = Search.GetOptions(menu)
    if not options then return false end

    if not Scenes.HasPlainList(menu) then return false end
    if not options.auto or menu.searchText ~= nil then return true end
    return isOverflowing(menu, options.auto, items)
end

--- Warns when a menu has a search it cannot show.
---@param menu table The menu.
function Search.Lint(menu)
    if not Search.GetOptions(menu) or Scenes.HasPlainList(menu) then return end

    Util.DebugWarn(menu.owner, ("A search cannot show on scene '%s'. Not showing it."):format(menu.values.scene or "menu"), Util.GetWhere(menu.key, nil, "search"))
end

-- How well a typed word matches a word of a row, from best to worst: the whole
-- word, its start, anywhere in the text, then a word with a typo or two
local SCORES <const> = {
    word = 100,
    prefix = 80,
    inside = 60,
    typo = 40,
}

-- What a match in the label adds over a match in one of the row's search texts
local LABEL_BONUS <const> = 10

-- How many letters a typed word needs before one typo is let through, and two
local ONE_TYPO_LETTERS <const> = 4
local TWO_TYPOS_LETTERS <const> = 8

--- Gets a text as the search compares it: as shown, without color tokens,
--- lowercase.
---@param value any A text.
---@return string text
local function getComparable(value)
    return (Util.GetTextString(value):gsub("~[^~]*~", "")):lower()
end

Search.GetComparable = getComparable

--- Splits a text into its words: runs of anything but spaces and ASCII punctuation.
---@param text string The text, lowercase.
---@return string[] words
local function getWords(text)
    local words = {}
    for word in text:gmatch("[^%s%p]+") do
        words[#words + 1] = word
    end

    return words
end

--- Splits a word into its letters, so letters outside A to Z count as one each.
---@param word string The word.
---@return string[] letters
local function getLetters(word)
    local letters = {}
    local ok = pcall(function()
        for _, code in utf8.codes(word) do
            letters[#letters + 1] = utf8.char(code)
        end
    end)
    if ok then return letters end

    -- Count bytes when the word is not valid UTF-8
    letters = {}
    for index = 1, #word do
        letters[index] = word:sub(index, index)
    end

    return letters
end

--- Counts the letters to add, remove or change to turn one word into another
--- (Levenshtein distance), giving up past a limit.
---@param first string[] The first word's letters.
---@param second string[] The second word's letters.
---@param limit integer The most changes worth counting.
---@return integer distance More than limit when it is past it.
local function getDistance(first, second, limit)
    if math.abs(#first - #second) > limit then return limit + 1 end

    local previous = {}
    for index = 0, #second do
        previous[index] = index
    end

    for firstIndex = 1, #first do
        local current = { [0] = firstIndex }
        local lowest = firstIndex
        for secondIndex = 1, #second do
            local cost = first[firstIndex] == second[secondIndex] and 0 or 1
            current[secondIndex] = math.min(previous[secondIndex] + 1, current[secondIndex - 1] + 1, previous[secondIndex - 1] + cost)
            lowest = math.min(lowest, current[secondIndex])
        end

        if lowest > limit then return limit + 1 end
        previous = current
    end

    return previous[#second]
end

--- Gets how well a typed word matches a text: the best of its words, 0 for no
--- match.
---@param word string The typed word, lowercase.
---@param text string The text, as getComparable gives it.
---@param textWords string[] The text's words.
---@return number score
local function getWordScore(word, text, textWords)
    local best = 0
    for _, textWord in ipairs(textWords) do
        if textWord == word then return SCORES.word end
        if textWord:sub(1, #word) == word then
            best = SCORES.prefix
        end
    end

    if best > 0 then return best end
    if text:find(word, 1, true) then return SCORES.inside end

    -- Let a typo or two through in longer words, against each word or its start
    local letters = getLetters(word)
    if #letters < ONE_TYPO_LETTERS then return 0 end

    local limit = 1
    if #letters >= TWO_TYPOS_LETTERS then
        limit = 2
    end

    for _, textWord in ipairs(textWords) do
        local textLetters = getLetters(textWord)
        local distance = getDistance(letters, textLetters, limit)
        if #textLetters > #letters then
            distance = math.min(
                distance,
                getDistance(letters, {
                    table.unpack(textLetters, 1, #letters),
                }, limit)
            )
        end

        if distance <= limit then
            best = math.max(best, SCORES.typo - (distance - 1) * 10)
        end
    end

    return best
end

--- Reads one of an item's own keys as the search and the sort use it: a number,
--- true or false, or a text. Tables give what they show: a price its cash (else
--- gold), a quantity or slider its value, a description or info its text.
---@param item table The item.
---@param key string The item key, such as "price" or "rightText".
---@return any value Nil when the item has none, or the key holds nothing to
--- compare.
function Search.ReadKey(item, key)
    local value = item.values[key]
    if type(value) ~= "table" or Util.IsTextValue(value) then return value end
    if Util.IsUnset(value) then return nil end

    if value.cash ~= nil or value.gold ~= nil then return value.cash or value.gold end
    if value.value ~= nil then return value.value end
    return value.text
end

--- Gets how well an item matches a search: every typed word must be found in its
--- label, its search texts or the search's keys. The label counts a little more.
---@param item table The item.
---@param words string[] The typed words, lowercase.
---@param keys string[]? The item keys matched besides the label.
---@return number? score Nil when the item does not match.
function Search.GetScore(item, words, keys)
    local values = item.values
    local texts = { values.label }
    if type(values.search) == "table" and not Util.IsTextValue(values.search) then
        for _, value in ipairs(values.search) do
            texts[#texts + 1] = value
        end
    elseif values.search ~= nil then
        texts[#texts + 1] = values.search
    end

    for _, key in ipairs(keys or {}) do
        local value = Search.ReadKey(item, key)
        if type(value) == "number" then
            value = tostring(value)
        end

        if value ~= nil and type(value) ~= "boolean" then
            texts[#texts + 1] = value
        end
    end

    return Search.ScoreTexts(texts, words)
end

--- Gets how well texts match a search's words: every word must be found in one of
--- them, in any order, the first text being the label, which counts a little more.
---@param texts any[] The texts, label first; a gap where the label would be is
--- fine.
---@param words string[] The typed words, lowercase.
---@return number? score Nil when they do not match.
function Search.ScoreTexts(texts, words)
    local compared = {}
    for index, value in pairs(texts) do
        local text = getComparable(value)
        compared[#compared + 1] = { text = text, words = getWords(text), label = index == 1 }
    end

    -- Add up each typed word's best match; one word without a match rules the item out
    local total = 0
    for _, word in ipairs(words) do
        local best = 0
        for _, text in ipairs(compared) do
            local score = getWordScore(word, text.text, text.words)
            if score > 0 and text.label then
                score = score + LABEL_BONUS
            end

            best = math.max(best, score)
        end

        if best == 0 then return nil end
        total = total + best
    end

    return total
end

--- Gets the Search row of a menu, made once and written again with current texts.
---@param menu table The menu.
---@return table item
function Search.GetRow(menu)
    local options = Search.GetOptions(menu) or {}
    local text = menu.searchText
    local name = options.name or NativeShop.Filter.GetName(menu)
    local prompts = { select = options.prompt or Util.GetText("search.label") }
    if text then
        prompts.option = Util.GetText("search.clear")
    end

    local description = options.description
    if description == nil then
        description = text and Util.GetText("search.active", { name = name, search = text }) or Util.GetText("search.description", { name = name })
    end

    menu.searchItem = menu.searchItem or { id = Search.ROW_ID, coreRow = "search" }
    menu.searchItem.values = {
        label = options.label or Util.GetText("search.label"),
        rightText = text,
        description = description,
        tooltip = options.tooltip or Util.GetText("search.tooltip", { name = name }),
        prompts = prompts,
    }

    return menu.searchItem
end

--- Gets the texts the Empty row shows while nothing matches the menu's search or
--- its filter: No Results, or the search's noResults texts. Its description says
--- what to change: the search, the filter or both.
---@param menu table The menu.
---@return table values The row's label, description and tooltip.
function Search.GetNoResultsValues(menu)
    local options = Search.GetOptions(menu) or {}
    local noResults = options.noResults or {}
    local text = Search.IsShown(menu) and menu.searchText or nil
    local choice = NativeShop.Filter.IsShown(menu) and NativeShop.Filter.GetChoice(menu) or nil
    local values = {
        name = options.name or NativeShop.Filter.GetName(menu),
        search = text or "",
        filter = choice and choice.label or "",
    }

    local description = noResults.description
    if description == nil and choice then
        description = Util.GetText(text and "filter.noResults.searchDescription" or "filter.noResults.description", values)
    elseif description == nil then
        description = Util.GetText("search.noResults.description", values)
    end

    return {
        label = noResults.label or Util.GetText("search.noResults.label"),
        description = description,
        tooltip = noResults.tooltip or Util.GetText("search.noResults.tooltip", values),
    }
end

--- Gets how well an item matches a menu's search and filter. Pinned rows always
--- show and stay in their place, for List.Pin to move.
---@param item table The item.
---@param hiding table? The filter choice whose rows alone show.
---@param words string[] The searched words; none when the search doesn't filter
--- the rows.
---@param keys any The search's keys option.
---@return number? score 0 for a row that shows without a score; nil when the row
--- doesn't show.
local function getMatchScore(item, hiding, words, keys)
    local values = item.values
    if values.pin ~= nil then return 0 end
    if hiding and not NativeShop.Filter.Matches(item, hiding) then return nil end
    if words and values.search ~= false and #words > 0 then
        return Search.GetScore(item, words, keys)
    end
    return 0
end

--- Gets the core's rows on top of a menu's list: Search, Filter and Sort, each
--- where it shows.
---@param menu table The menu.
---@param searchShown boolean Whether the search shows.
---@param filterUseful boolean Whether a row can be filtered, or a filter is
--- chosen.
---@param sortUseful boolean Whether there are results to sort.
---@return table[] rows
local function getTopRows(menu, searchShown, filterUseful, sortUseful)
    local top = {}
    if searchShown then
        top[#top + 1] = Search.GetRow(menu)
    end

    if NativeShop.Filter.IsShown(menu) and filterUseful then
        top[#top + 1] = NativeShop.Filter.GetRow(menu)
    end

    if NativeShop.Sort.IsShown(menu) and sortUseful then
        top[#top + 1] = NativeShop.Sort.GetRow(menu)
    end

    return top
end

--- Gets the rows a menu lists: the Search, Filter and Sort rows, then the matching
--- items, best first or as sorted. Pinned rows and rows with search = false or
--- filter = false always show in place and do not count as results.
---@param menu table The menu.
---@param items table[] The items visible on the tab, in order.
---@return table[] rows
---@return integer results How many rows count as results: those without search =
--- false while searched, and without filter = false while filtered.
---@return integer top How many of the rows are the search's, the filter's and the
--- sort's, on top.
---@return boolean narrowed Whether something is searched or filtered, so results
--- count.
function Search.Apply(menu, items)
    local shown = Search.IsShown(menu, items)
    local text = shown and menu.searchText or nil
    local options = Search.GetOptions(menu) or {}
    local filter = text ~= nil and options.filter ~= false
    local words = filter and getWords(text:lower()) or {}
    local choice = NativeShop.Filter.IsShown(menu) and NativeShop.Filter.GetChoice(menu) or nil
    local hiding = NativeShop.Filter.GetHiding(menu)

    -- Keep the items that match, noting where the results that move go and how well
    -- each matched
    local rows = {}
    local slots = {}
    local results = {}
    local count = 0
    local filterable = false
    for position, item in ipairs(items) do
        local values = item.values
        local pinned = values.pin ~= nil
        filterable = filterable or (values.filter ~= false and not pinned)

        local score = getMatchScore(item, hiding, words, options.keys)
        if score then
            rows[#rows + 1] = item
            if not pinned and (text == nil or values.search ~= false) and (choice == nil or values.filter ~= false) then
                count = count + 1
            end

            if not pinned and values.search ~= false and values.sort ~= false then
                slots[#slots + 1] = #rows
                results[#results + 1] = { item = item, score = score, position = position }
            end
        end
    end

    -- Put the best matches first, then sort them as the player chose, keeping ties in
    -- order
    if filter and options.rank ~= false then
        table.sort(results, function(first, second)
            if first.score ~= second.score then return first.score > second.score end
            return first.position < second.position
        end)
    end

    NativeShop.Sort.Order(menu, results)
    for index, slot in ipairs(slots) do
        rows[slot] = results[index].item
    end

    -- Put the Search, Filter and Sort rows on top. Sort shows while there is
    -- something to sort
    local narrowed = text ~= nil or choice ~= nil
    local top = getTopRows(menu, shown, filterable or choice ~= nil, #results > 0 and not (narrowed and count == 0))
    local topCount = #top
    return table.move(rows, 1, #rows, topCount + 1, top), count, topCount, narrowed
end

--- Scores many entries against a search at once, for a lazy list's count and item
--- functions (NativeShop.SearchList): each entry's texts, label first.
---@param text string? The search.
---@param entries any[][] Each entry's texts, label first.
---@return (number|false)[] scores Each entry's score, false when it does not
--- match; every entry matches with 0 when nothing is searched.
function Search.ScoreAll(text, entries)
    local words = type(text) == "string" and getWords(text:lower()) or {}
    local scores = {}
    for index, texts in ipairs(entries) do
        if #words == 0 then
            scores[index] = 0
        else
            scores[index] = type(texts) == "table" and Search.ScoreTexts(texts, words) or false
        end
    end

    return scores
end

--- Gets the rows a lazy list shows above its items: the Search, Filter and Sort
--- rows, and the Empty row when nothing matches. Its own functions do the search.
---@param menu table The lazy menu.
---@param count integer How many items its count gives.
---@return table[] rows
function Search.GetLazyRows(menu, count)
    local rows = {}
    local searched = Search.IsShown(menu) and menu.searchText ~= nil
    if Search.IsShown(menu) then
        rows[#rows + 1] = Search.GetRow(menu)
    end

    local filtered = false
    if NativeShop.Filter.IsShown(menu) then
        rows[#rows + 1] = NativeShop.Filter.GetRow(menu)
        filtered = NativeShop.Filter.GetChoice(menu) ~= nil
    end

    if count > 0 then
        if NativeShop.Sort.IsShown(menu) then
            rows[#rows + 1] = NativeShop.Sort.GetRow(menu)
        end
    elseif searched or filtered then
        rows[#rows + 1] = NativeShop.ListStates.GetEmptyRow(menu, true)
    end

    return rows
end

--- Sets what a menu is searched by, and shows it when the menu is on screen: its
--- items builder runs again, or its list is filtered again. Runs onSearch and emits
--- "search" when it changed.
---@param menu table The menu.
---@param text string? The search; nil or only spaces clears it.
function Search.Set(menu, text)
    if type(text) == "string" then
        text = text:match("^%s*(.-)%s*$")
    end

    if text == "" or type(text) ~= "string" then
        text = nil
    end

    local previous = menu.searchText
    if text == previous then return end

    menu.searchText = text
    NativeShop.Sort.OnSearch(menu, previous)
    NativeShop.Render.OnSearch(menu)
end

--- Forgets what a menu was searched, filtered and sorted by, without telling
--- anyone, as the player leaves it.
---@param key string? The menu's full key.
function Search.Forget(key)
    local menu = State.GetMenu(key)
    if menu then
        menu.searchText = nil
        NativeShop.Filter.Forget(menu)
        NativeShop.Sort.Forget(menu)
    end
end

--- Presses a prompt on one of the search's, the filter's or the sort's rows: Select
--- on Search opens the keyboard, and Clear clears the search; the Filter and Sort
--- rows have their own (Filter.Press, Sort.Press).
---@param menu table The menu.
---@param item table The row.
---@param name string The prompt name.
function Search.Press(menu, item, name)
    if item.coreRow == "sort" then
        NativeShop.Sort.Press(menu, name)
        return
    end

    if item.coreRow == "filter" then
        NativeShop.Filter.Press(menu, name)
        return
    end

    if name == "option" then
        Search.Set(menu, nil)
        return
    end

    if name ~= "select" or item.coreRow ~= "search" then return end

    local options = Search.GetOptions(menu) or {}
    local keyboard = options.keyboard or {}
    local id = NativeShop.Keyboard.Show(menu.owner, {
        title = keyboard.title or options.label or Util.GetText("search.label"),
        description = keyboard.description,
        default = menu.searchText,
        maxLength = keyboard.maxLength or MAX_LENGTH,
        type = keyboard.type,
    })
    if not id then return end

    CreateThread(function()
        local result = NativeShop.Keyboard.Take(id)
        while not result do
            Wait(0)
            result = NativeShop.Keyboard.Take(id)
        end

        -- Search the menu under its key, which may have been defined again meanwhile
        local current = State.GetMenu(menu.key)
        if result.status == "done" and current then
            Search.Set(current, result.text)
        end
    end)
end
