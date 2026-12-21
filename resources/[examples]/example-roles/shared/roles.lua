-- This server's role rules, which both sides use: what each rank costs in XP, the
-- rank a player's XP reaches, and finding roles and kit items by id. The server
-- decides with them; the client uses them only to set what native-roles shows

local Config <const> = ExampleRoles.Config

-- The roles from Config.roles, by id
local byId = {}
for _, role in ipairs(Config.roles) do
    byId[role.id] = role
end

--- Gets a role by its id.
---@param id any The role's id.
---@return table? role
function ExampleRoles.Get(id)
    return type(id) == "string" and byId[id] or nil
end

--- Gets a kit item of a role by its id.
---@param role table The role.
---@param id any The item's id.
---@return table? item
function ExampleRoles.GetItem(role, id)
    for _, item in ipairs(role.kit) do
        if item.id == id then return item end
    end
end

--- Gets the XP one rank costs.
---@param role table The role.
---@param rank integer The rank, from 1.
---@return integer xp
function ExampleRoles.GetCost(role, rank)
    return role.xp.base + (role.xp.step or 0) * (rank - 1)
end

--- Gets the XP that completes every rank up to and including one.
---@param role table The role.
---@param rank integer The rank; 0 for none.
---@return integer xp
function ExampleRoles.GetTotal(role, rank)
    local total = 0
    for number = 1, rank do
        total = total + ExampleRoles.GetCost(role, number)
    end

    return total
end

--- Gets the highest rank some XP completes.
---@param role table The role.
---@param xp integer The XP.
---@return integer rank 0 before the first rank is complete.
function ExampleRoles.GetRank(role, xp)
    local rank = 0
    while rank < role.rankCount and xp >= ExampleRoles.GetTotal(role, rank + 1) do
        rank = rank + 1
    end

    return rank
end

--- Checks whether a player has a role: every role that isn't locked, and a locked
--- one once they unlocked it.
---@param role table The role.
---@param state table The player's state in it.
---@return boolean
function ExampleRoles.HasRole(role, state)
    return role.locked ~= true or state.unlocked == true
end
