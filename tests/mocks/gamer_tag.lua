-- Mocks of the game's gamer tag natives that NativeLib.GamerTag calls: tags
-- with their name, icons, colour and visibility, and the game dropping one. A
-- test installs it after the mocks of lib.lua:
--   require("mocks.gamer_tag").Install(Mock)

local GamerTag = {}

-- The natives, by hash
local CREATE_FOR_PED <const> = 0x53CB4B502E1C57EA
local CREATE_FOR_PLAYER <const> = 0xD877AF112AD2B41B
local CREATE_ON_ENTITY <const> = 0xE961BF23EAB76B12
local REMOVE <const> = 0x839BFD7D7E49FE09
local IS_ACTIVE <const> = 0x6E1C31E14C7A5F97
local IS_ACTIVE_ON_ENTITY <const> = 0x502E1591A504F843

-- The natives that set one field of a tag, by hash, with the field's name
local SETTERS <const> = {
    [0x93171DDDAB274EB8] = "level",
    [0x25B9C78A25105C35] = "type",
    [0x84BD27DDF9575816] = "colour",
    [0xEA6F4B8D4B4B5B3E] = "name",
    [0x1EA716E0628A6F44] = "posseName",
    [0xA0D7CE5F83259663] = "bigText",
    [0x5F57522BC1EB9D9D] = "topIcon",
    [0x95384C6CE1526EFF] = "secondaryIcon",
    [0xEF7AB1A0E8C86170] = "allowLocalized",
}

-- The natives that set the revive icon, by hash, with the value they set
local REVIVE <const> = {
    [0xFFF6579CF0139FCE] = true,
    [0x1F9A64C2804B3471] = false,
}

-- The state a test reads, on the mock: Mock.gamerTags holds each tag by id ({
-- kind, target, name, level, type, colour, topIcon, secondaryIcon, posseName,
-- bigText, revive, clanTag, allowLocalized }; a removed tag is gone from it),
-- Mock.gamerTagCreates counts the creates, Mock.gamerTagRefusals sets how many
-- creates the game refuses (they give 0), Mock.gamerTagStale sets the fields a new
-- tag starts with, as a reused slot keeps its last look, Mock.gamerTagGone lists
-- the entities that do not exist, Mock.gamerTagDead lists the dead ones, and
-- Mock.dropGamerTag(id) makes the game drop a tag, Mock.gamerTagNextId sets the id
-- the next create gets, and Mock.gamerTagRemoves lists the ids removed. Setting
-- the level or the revive icon clears the secondary icon, as the game does

--- Installs the mocks into the mock's globals.
---@param Mock table The mock, with the mocks of lib.lua installed.
function GamerTag.Install(Mock)
    local globals = Mock.globals
    Mock.gamerTags = {}
    Mock.gamerTagCreates = 0
    Mock.gamerTagRefusals = 0
    Mock.gamerTagStale = {}
    Mock.gamerTagGone = {}
    Mock.gamerTagDead = {}
    Mock.gamerTagNextId = nil
    Mock.gamerTagRemoves = {}
    local lastId = 100

    --- Makes the game drop a tag, as the pause menu does.
    ---@param id integer The tag's id.
    function Mock.dropGamerTag(id)
        Mock.gamerTags[id] = nil
    end

    --- Creates a tag, or refuses it while refusals are set.
    ---@param kind string "ped", "player" or "entity".
    ---@param target integer The ped, player or entity.
    ---@param name string The name line.
    ---@param clanTag string? The clan tag.
    ---@return integer id The tag's id, or 0.
    local function create(kind, target, name, clanTag)
        if Mock.gamerTagRefusals > 0 then
            Mock.gamerTagRefusals = Mock.gamerTagRefusals - 1
            return 0
        end

        lastId = lastId + 1
        if Mock.gamerTagNextId then
            lastId = Mock.gamerTagNextId
            Mock.gamerTagNextId = nil
        end

        Mock.gamerTagCreates = Mock.gamerTagCreates + 1
        local tag = { kind = kind, target = target, name = name, clanTag = clanTag }
        for field, value in pairs(Mock.gamerTagStale) do
            tag[field] = value
        end

        Mock.gamerTags[lastId] = tag
        return lastId
    end

    --- Whether an entity exists.
    ---@param entity integer
    ---@return boolean
    globals.DoesEntityExist = function(entity)
        return not Mock.gamerTagGone[entity]
    end

    --- Whether an entity is dead.
    ---@param entity integer
    ---@return boolean
    globals.IsEntityDead = function(entity)
        return Mock.gamerTagDead[entity] == true
    end

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local arguments = table.pack(...)
        local first = arguments[1]

        if nativeHash == CREATE_FOR_PED then
            return create("ped", first, arguments[2], arguments[5])
        elseif nativeHash == CREATE_FOR_PLAYER then
            return create("player", first, arguments[2], arguments[5])
        elseif nativeHash == CREATE_ON_ENTITY then
            return create("entity", first, arguments[2])
        elseif nativeHash == REMOVE then
            Mock.gamerTagRemoves[#Mock.gamerTagRemoves + 1] = first
            Mock.gamerTags[first] = nil
            return nil
        elseif nativeHash == IS_ACTIVE then
            return Mock.gamerTags[first] ~= nil
        elseif nativeHash == IS_ACTIVE_ON_ENTITY then
            local tag = Mock.gamerTags[first]
            return tag ~= nil and tag.target == arguments[2]
        end

        local field = SETTERS[nativeHash]
        if field then
            local tag = Mock.gamerTags[first]
            if tag then
                tag[field] = arguments[2]
                if field == "level" then
                    tag.secondaryIcon = nil
                end
            end
            return nil
        end

        if REVIVE[nativeHash] ~= nil then
            local tag = Mock.gamerTags[first]
            if tag then
                tag.revive = REVIVE[nativeHash]
                tag.secondaryIcon = nil
            end
            return nil
        end

        return invoke(nativeHash, ...)
    end
end

return GamerTag
