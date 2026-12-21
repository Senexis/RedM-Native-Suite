-- Text values: the game's own texts by key, a resource's own texts from its
-- locales folder, and plain strings, all read the same way. A game text ({
-- __nativeGameText = key }) and a translated text ({ __nativeText = key, resource,
-- values }) are tables that cross resources as they are, and are read in the
-- player's language when they show. NativeLib.Format adds format values

local Util <const> = NativeLib.Util
local Translations <const> = NativeLib.Translations

---@class NativeLibText
local Text = {}
NativeLib.Text = Text

--- Creates a game text value: the text the game has under a key, in the player's
--- language.
---@param key string|integer The game's text key, or its hash for texts known only
--- by hash.
---@return table text
function Text.GetGameText(key)
    return { __nativeGameText = key }
end

--- Gets the text key of a game text value.
---@param value any The value to read.
---@return string|integer? key Nil for anything but a game text.
function Text.GetGameTextKey(value)
    if type(value) == "table" and (type(value.__nativeGameText) == "string" or math.type(value.__nativeGameText) == "integer") then
        return value.__nativeGameText
    end
end

--- Gets the game's text for a label key or hash. Returns the fallback when there is
--- no key, or when the game gives back nothing or "NULL".
---@param key string|integer? The label key or its hash.
---@param fallback string? What to return when the game has no text.
---@return string? text The game's text, or the fallback.
function Text.GetGameString(key, fallback)
    if not key or key == 0 then return fallback end

    local text = GetStringFromHashKey(key)
    if type(text) ~= "string" or text == "" or text == "NULL" then return fallback end
    return text
end

--- Fills a game text's numbered placeholders (~1~, ~2~, ...) with values, in order,
--- as the game's own scripts fill them. A placeholder may carry a letter after its
--- number (~1p~).
---@param text string The text.
---@param ... any The values, read as text.
---@return string text
function Text.FillNumbered(text, ...)
    local values = table.pack(...)
    return (text:gsub("~(%d)%a?~", function(index)
        local value = values[tonumber(index)]
        if value == nil then return nil end
        return Text.ToString(value)
    end))
end

--- Creates a translated text value: one of a resource's own texts, read when it
--- shows so it follows the language.
---@param key string The text's key.
---@param values table? The values for the text's {name} placeholders.
---@param resource string? The resource whose text it is; this one when left out.
---@return table text
function Text.GetText(key, values, resource)
    return { __nativeText = key, resource = resource or NativeLib.RESOURCE, values = values }
end

--- Checks whether a value is a translated text value.
---@param value any The value to check.
---@return boolean
function Text.IsTranslatedText(value)
    return type(value) == "table" and type(value.__nativeText) == "string" and type(value.resource) == "string"
end

--- Gets one of this resource's own texts now, with its placeholders filled.
---@param key string The text's key, such as "wheel.title".
---@param values table? The values for the text's {name} placeholders.
---@return string text
function Text.Translate(key, values)
    return Translations.Translate(NativeLib.RESOURCE, key, values, Text.ToString)
end

--- Checks whether a value is a text value: a game text, a translated text or a
--- format value.
---@param value any The value to check.
---@return boolean
function Text.IsTextValue(value)
    return Text.GetGameTextKey(value) ~= nil or Text.IsTranslatedText(value) or (NativeLib.Format ~= nil and NativeLib.Format.IsFormat(value))
end

--- Checks whether a value is text: a string, a number or a text value.
---@param value any The value to check.
---@return boolean
function Text.IsText(value)
    return type(value) == "string" or type(value) == "number" or Text.IsTextValue(value)
end

--- Gets the string a text reads as now, in the player's language (and units, for a
--- format value).
---@param value any The text. Nil reads as "".
---@return string text
function Text.ToString(value)
    local key = Text.GetGameTextKey(value)
    if key then return GetStringFromHashKey(key) end
    if value == nil then return "" end
    if NativeLib.Format and NativeLib.Format.IsFormat(value) then
        return NativeLib.Format.ToString(value)
    end
    if Text.IsTranslatedText(value) then
        return Translations.Translate(value.resource, value.__nativeText, type(value.values) == "table" and value.values or nil, Text.ToString)
    end

    return tostring(value)
end

--- Colors a text red, as texts that say why something can't be done show, unless it
--- starts with a color of its own.
---@param text string The text.
---@return string text
function Text.ToErrorText(text)
    if text:sub(1, 1) == "~" then return text end
    return "~COLOR_RED~" .. text
end

--- Creates a literal var string, for natives that take one (feed notices, prompts).
--- Calls VAR_STRING directly, as the runtime's name for it differs by build.
---@param text any The text, read with Text.ToString.
---@return integer varString
function Text.CreateVarString(text)
    text = type(text) == "string" and text or Text.ToString(text)
    if type(VarString) == "function" then return VarString(10, "LITERAL_STRING", text) end
    if type(CreateVarString) == "function" then
        return CreateVarString(10, "LITERAL_STRING", text)
    end

    return Citizen.InvokeNative(0xFA925AC00EB830B9, 10, "LITERAL_STRING", text, Citizen.ResultAsLong()) -- VAR_STRING
end

--- Creates a var string of a game text label (VAR_STRING with flags 2), as the
--- game's scripts pass a label to a string field. It holds the label's text as it
--- is now, "" while the label isn't loaded.
---@param key string The label's key.
---@return integer varString
function Text.CreateLabelVarString(key)
    if type(VarString) == "function" then return VarString(2, key) end
    if type(CreateVarString) == "function" then return CreateVarString(2, key) end

    return Citizen.InvokeNative(0xFA925AC00EB830B9, 2, key, Citizen.ResultAsLong()) -- VAR_STRING
end

--- Asks the game to load text blocks, the extra text files its scripts load for
--- their own texts ("shop", "satch", "MSMN"). Client only.
---@param blocks string[] The blocks' names.
function Text.RequestBlocks(blocks)
    for _, block in ipairs(blocks) do
        TextBlockRequest(block)
    end
end

--- Checks whether text blocks have loaded. Client only.
---@param blocks string[] The blocks' names.
---@return boolean loaded
function Text.AreBlocksLoaded(blocks)
    for _, block in ipairs(blocks) do
        if not Util.IsTrue(TextBlockIsLoaded(block)) then return false end
    end

    return true
end

--- Asks the game to load text blocks and waits for them. Client only; only a thread
--- can wait.
---@param blocks string[] The blocks' names.
---@param timeoutMs integer How long to wait.
---@return boolean loaded False when they didn't all load in time.
function Text.LoadBlocks(blocks, timeoutMs)
    Text.RequestBlocks(blocks)
    return Util.WaitFor(function()
        return Text.AreBlocksLoaded(blocks)
    end, timeoutMs) == true
end
