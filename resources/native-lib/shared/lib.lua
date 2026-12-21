-- The library's root table, NativeLib, and the names it takes from the resource
-- that loaded it. Every module adds itself to NativeLib; nothing else becomes a
-- global. Names follow the resource's name, which NativeLib.Configure gives
-- (else the resource's folder name): native-emotes logs as [NativeEmotes] and
-- reads native_emotes_debug, unless NativeLib.Configure says otherwise

---@class NativeLib
---@field VERSION string The library's version, as its manifest gives it.
---@field RESOURCE string The resource that loaded this copy of the library, as
--- the server runs it: for exports, resource events and files.
---@field NAME string The resource's own fixed name, which NativeLib.Configure
--- gives, else RESOURCE: for logs, convars, text keys and the library's events.
---@field IS_SERVER boolean Whether this copy runs on the server.
---@field names table The names this copy uses: logName, convarPrefix and
--- labelPrefix.
NativeLib = {
    RESOURCE = GetCurrentResourceName(),
    IS_SERVER = IsDuplicityVersion(),
}

NativeLib.NAME = NativeLib.RESOURCE

NativeLib.VERSION = GetResourceMetadata("native-lib", "version", 0) or "0.0.0"

--- Turns a resource name into its log name: native-emotes becomes NativeEmotes.
---@param resource string The resource's name.
---@return string name
local function getLogName(resource)
    return (resource:gsub("^%l", string.upper):gsub("[-_](%w)", string.upper))
end

--- Builds the names a resource name gives: the log prefix, the start of the
--- convar names, and the start of the text keys NativeLib.Bind makes, so two
--- resources' keys never meet in the game's text table (NATIVE_EMOTES_00001).
---@param resource string The resource's name.
---@return table names { logName, convarPrefix, labelPrefix }
local function getNames(resource)
    local convarPrefix = resource:gsub("%-", "_")
    return {
        logName = getLogName(resource),
        convarPrefix = convarPrefix,
        labelPrefix = convarPrefix:upper(),
    }
end

NativeLib.names = getNames(NativeLib.NAME)

--- Gives the library the resource's names. The library's own settings have a
--- method each instead, such as NativeLib.SetInterrupt (see defaults.lua).
---@param options table { name, logName, convarPrefix, labelPrefix } (see guide).
function NativeLib.Configure(options)
    if type(options) ~= "table" then return end

    if type(options.name) == "string" then
        NativeLib.NAME = options.name
        NativeLib.names = getNames(options.name)
    end

    if type(options.logName) == "string" then
        NativeLib.names.logName = options.logName
    end

    if type(options.convarPrefix) == "string" then
        NativeLib.names.convarPrefix = options.convarPrefix
    end

    if type(options.labelPrefix) == "string" then
        NativeLib.names.labelPrefix = options.labelPrefix
    end
end

--- Gets a convar's full name for this resource: "debug" becomes
--- native_emotes_debug.
---@param name string The convar's own name.
---@return string name
function NativeLib.GetConvarName(name)
    return NativeLib.names.convarPrefix .. "_" .. name
end

--- Splits a version into its three numbers.
---@param version string Such as "1.2.0".
---@return integer major
---@return integer minor
---@return integer patch
local function parseVersion(version)
    local major, minor, patch = tostring(version):match("^(%d+)%.(%d+)%.(%d+)")
    return tonumber(major) or 0, tonumber(minor) or 0, tonumber(patch) or 0
end

--- Checks that the installed library is at least a version, printing one error when
--- it is older.
---@param minimum string The lowest version this resource works with, such as
--- "1.2.0".
---@return boolean met
function NativeLib.Require(minimum)
    local major, minor, patch = parseVersion(NativeLib.VERSION)
    local wantMajor, wantMinor, wantPatch = parseVersion(minimum)
    local met = major > wantMajor or (major == wantMajor and (minor > wantMinor or (minor == wantMinor and patch >= wantPatch)))
    if not met then
        print(("[%s] Error: This resource needs native-lib %s or newer, but %s is installed. Update native-lib."):format(NativeLib.names.logName, minimum, NativeLib.VERSION))
    end

    return met
end
