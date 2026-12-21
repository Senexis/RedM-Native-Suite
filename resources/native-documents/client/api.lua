-- Native Documents API, loaded in any resource with:
--     client_script "@native-documents/client/api.lua"
-- It defines the global NativeDocuments in that resource. Every call goes to the
-- native-documents resource, which keeps the one document on screen

if NativeDocuments and NativeDocuments.__api then return end

-- The core resource we talk to
local CORE <const> = "native-documents"

NativeDocuments = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeDocuments] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeDocuments",
    namespace = NativeDocuments,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex

---@class DocumentHandle
---@field id integer The document's id in the core.
local Document = {}

local DocumentMetatable <const> = { __index = createDynamicIndex(Document) }

--- Opens a document in the player's hands, a journal or a newspaper, or draws one
--- on your own prop, a wanted poster only there (a p_cs_wantedalive01x). One
--- document shows at a time (a second Open is "busy"); every poster prop shares
--- one render target, so all show the open poster and keep its last frame after
--- Close.
---@param document table kind ("journal", "newspaper" or "poster") and that
--- kind's keys. A poster takes poster ("chaingang" verified; "deadoralive",
--- "capture", "lightning", "blueprints", "general" unverified), header,
--- headline and footer (a text or list of texts, each a string, game text or
--- translated text; a string in a Text field is unverified) and suspect (a
--- texture of the screen's own dictionary, "wanted_arthur_morgan" on chaingang;
--- "" clears it).
---@param options table? entity (required for a poster), read, interrupts,
--- onClose (gets { reason, shown }) and onRead (a newspaper's Read prompt; gets
--- { side }).
---@return DocumentHandle|false document The document's handle, or false.
---@return string? reason Why it didn't open: "busy", "bad document",
--- "bad place", "disabled", "stopped", "error" or an interrupt's reason.
function NativeDocuments.Open(document, options)
    if not isRunning() then return false, "stopped" end

    options = type(options) == "table" and options or {}
    local onClose = type(options.onClose) == "function" and options.onClose or nil
    local onRead = type(options.onRead) == "function" and options.onRead or nil
    local result = getCore():Open(document, {
        entity = options.entity,
        read = options.read,
        interrupts = options.interrupts,
    }, onClose, onRead)
    if type(result) ~= "table" then return false, "error" end

    if result.ok ~= true then return false, result.err end
    return setmetatable({ id = result.id }, DocumentMetatable), nil
end

--- Sets one key of the open document, or several with a table, and draws it
--- again. Same as document:Set<Key>(value) and document:Update(table).
---@param key string|table A key the document's kind takes, or a table of them.
---@param value any Its new value; each replaces the document's.
---@return boolean ok False when the document closed or the change can't show.
function Document:Set(key, value)
    if not isRunning() then return false end
    local patch = type(key) == "table" and key or { [key] = value == nil and false or value }
    return getCore():Update(self.id, patch) == true
end

--- Sets several keys at once, as document:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok
function Document:Update(patch)
    return self:Set(type(patch) == "table" and patch or {})
end

--- Gets one key of the document as it was set. Same as document:Get<Key>().
---@param key string kind, side (a held newspaper's side up: "front", "back",
--- or nil while it turns over), or a key of its kind.
---@return any value Nil once the document closed.
function Document:Get(key)
    if not isRunning() then return nil end
    return getCore():Get(self.id, key)
end

--- Gets the prop the document is drawn on: the one the player holds, or yours.
---@return integer? object Nil until the document shows, and once it closed.
function Document:GetObject()
    if not isRunning() then return nil end
    return getCore():GetObject(self.id)
end

--- Closes the document, the player putting it away.
---@return boolean closing False when it already closed.
function Document:Close()
    if not isRunning() then return false end
    return getCore():Close(self.id) == true
end

--- Checks whether this document is still open.
---@return boolean
function Document:IsOpen()
    if not isRunning() then return false end
    return getCore():IsOpen(self.id) == true
end

--- Closes the document this resource opened. Another resource's document stays.
---@return boolean closing False when this resource has no document open.
function NativeDocuments.Close()
    if not isRunning() then return false end
    return getCore():Close(nil) == true
end

--- Checks whether a document is open, whichever resource opened it.
---@return boolean
function NativeDocuments.IsOpen()
    if not isRunning() then return false end
    return getCore():IsOpen(nil) == true
end
