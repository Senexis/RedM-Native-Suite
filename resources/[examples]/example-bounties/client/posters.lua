-- The bounties the example hangs on the board, and what each slot shows. Red Dead
-- Online fills the board's first two slots with bounty posters and its third with
-- a bounty poster or a legendary bounty, which Change Poster turns through. The
-- game's third slot can also show the bounty hunter advert, but no file in the
-- game draws it (it shows a blank sheet), so the example leaves it out. A
-- legendary poster shows only its picture and stars: a server's own pictures carry
-- each legendary bounty's name, as Red Dead Online's do. A poster's reward line
-- counts its difficulty in dollar signs, as the game's does. Taking a bounty takes
-- its poster off the board and hangs the next one in its place. Every key of each
-- poster is set here, the ones only the game's scripts read among them

local Text <const> = NativeLib.Text

-- The bounties, in the order they hang: each one's texts in locales/en.lua, its
-- poster's style (1 to 5), its difficulty (0 to 2) and whether it's dead or alive.
-- The pictures are Red Dead Online's bounty mugshots and gang sketch (ui_roles),
-- each in a texture dictionary of its own name, a different one on each poster.
-- A server streams its own mugshots and names them here
local BOUNTIES <const> = {
    {
        id = "thief",
        style = 1,
        difficulty = 0,
        deadOrAlive = false,
        image = { "bounty_target_03", "bounty_target_03" },
    },
    {
        id = "rustler",
        style = 2,
        difficulty = 1,
        deadOrAlive = false,
        image = { "bounty_target_04", "bounty_target_04" },
    },
    {
        id = "arsonist",
        style = 3,
        difficulty = 2,
        deadOrAlive = true,
        image = { "bounty_target_05", "bounty_target_05" },
    },
    {
        id = "robber",
        style = 4,
        difficulty = 2,
        deadOrAlive = true,
        image = { "bounty_target_set_valentine_0", "bounty_target_set_valentine_0" },
    },
    {
        id = "forger",
        style = 5,
        difficulty = 1,
        deadOrAlive = false,
        image = { "bounty_target_02", "bounty_target_02" },
    },
}

-- The legendary bounties the third slot turns through: each one's name in
-- locales/en.lua, its stars and its poster, Red Dead Online's own (ui_itemviewer),
-- which carries the name
local LEGENDARIES <const> = {
    {
        id = "alcazar",
        legendary = true,
        stars = 3,
        image = { "bounty_l_target_001", "bounty_l_target_001" },
    },
    {
        id = "finley",
        legendary = true,
        stars = 5,
        image = { "document_poster_legend_bounty_801", "document_poster_legend_bounty_801" },
    },
}

-- The reward line for each difficulty
local REWARDS <const> = { [0] = "reward.low", [1] = "reward.medium", [2] = "reward.high" }

-- How many slots the board has, and the slot that turns through the legendary
-- bounties
local SLOT_COUNT <const> = 3
local LAST_SLOT <const> = 3

---@class Posters
---@field slots table<integer, table> What each slot shows: { bounty = index } for
--- a bounty poster, { legendary = index }, or {} for nothing.
---@field taken table<string, boolean> The bounties taken, by id.
---@field hunting table? The bounty the player hunts.
local Posters = {
    slots = {},
    taken = {},
    hunting = nil,
}
ExampleBounties.Posters = Posters

--- Gets one of the example's texts, read when it shows so it follows the
--- language.
---@param key string The text's key in locales/en.lua.
---@param values table? The values for its placeholders.
---@return table text
local function getText(key, values)
    return Text.GetText(key, values)
end

--- Gets a bounty's name, a legendary bounty's too.
---@param bounty table The bounty.
---@return table text
function Posters.GetName(bounty)
    if bounty.legendary then return getText(("legendary.%s"):format(bounty.id)) end
    return getText(("bounty.%s.name"):format(bounty.id))
end

--- Checks whether a bounty hangs on the board now.
---@param index integer The bounty's index.
---@return boolean
local function isHanging(index)
    for slot = 1, SLOT_COUNT do
        if Posters.slots[slot] and Posters.slots[slot].bounty == index then return true end
    end

    return false
end

--- Gets the next bounty that is neither taken nor hanging, after an index.
---@param after integer? The index to count from; nil starts at the first.
---@return integer? index Nil when every bounty is taken or hanging.
local function findBounty(after)
    local count = #BOUNTIES
    local index = after or 0
    for _ = 1, count do
        index = index % count + 1
        if not Posters.taken[BOUNTIES[index].id] and not isHanging(index) then return index end
    end

    return nil
end

--- Shows what a slot holds: its bounty poster or its legendary poster, hiding the
--- other, as the game shows one at a time.
---@param slot integer 1 to 3.
local function apply(slot)
    local shown = Posters.slots[slot] or {}
    local poster = NativeBounties.GetPoster(slot)
    local legendary = NativeBounties.GetLegendaryPoster(slot)

    -- Fill the bounty poster: every key, the ones only the game's scripts read too
    local bounty = shown.bounty and BOUNTIES[shown.bounty]
    if bounty then
        poster:Update({
            style = bounty.style,
            header = getText(bounty.deadOrAlive and "header.deadOrAlive" or "header.wanted"),
            reward = getText(REWARDS[bounty.difficulty]),
            name = Posters.GetName(bounty),
            body = getText(("bounty.%s.body"):format(bounty.id)),
            image = bounty.image,
            difficulty = bounty.difficulty,
            difficultyVisible = true,
        })
    end

    -- Fill the legendary poster: its header too, which only the game's scripts read
    local entry = shown.legendary and LEGENDARIES[shown.legendary]
    if entry then
        legendary:Update({
            header = getText(("legendary.%s"):format(entry.id)),
            image = entry.image,
            stars = entry.stars,
        })
    end

    -- Show the one the slot holds
    poster:SetVisible(bounty ~= nil)
    legendary:SetVisible(entry ~= nil)
end

--- Hangs a bounty in every slot, none where no bounty is left, and forgets the
--- bounties taken.
function Posters.Fill()
    Posters.taken = {}
    Posters.slots = {}
    for slot = 1, SLOT_COUNT do
        local index = findBounty()
        Posters.slots[slot] = index and { bounty = index } or {}
        apply(slot)
    end
end

--- Gets the bounty a slot shows.
---@param slot integer 1 to 3.
---@return table? bounty Nil when the slot shows a legendary poster or nothing.
function Posters.GetBounty(slot)
    local shown = Posters.slots[slot]
    return shown and shown.bounty and BOUNTIES[shown.bounty] or nil
end

--- Turns a slot to its next poster, as Change Poster does: the first two slots
--- through the bounties not hanging, the last through the bounties and the
--- legendary bounties.
---@param slot integer 1 to 3.
---@param direction string "up" or "down".
function Posters.Change(slot, direction)
    local shown = Posters.slots[slot] or {}
    local step = direction == "up" and -1 or 1
    if slot ~= LAST_SLOT then
        local index = findBounty(shown.bounty)
        if index then
            Posters.slots[slot] = { bounty = index }
            apply(slot)
        end

        return
    end

    -- List what the last slot turns through, then move along it
    local choices = {}
    local bountyIndex = shown.bounty or findBounty()
    if bountyIndex then
        choices[#choices + 1] = { bounty = bountyIndex }
    end

    for index in ipairs(LEGENDARIES) do
        choices[#choices + 1] = { legendary = index }
    end

    local current = 1
    for index, choice in ipairs(choices) do
        if choice.bounty == shown.bounty and choice.legendary == shown.legendary then
            current = index
        end
    end

    Posters.slots[slot] = choices[(current - 1 + step) % #choices + 1]
    apply(slot)
end

--- Turns the last slot to the first legendary bounty, as the game's Legendary
--- Bounties prompt brings them up.
function Posters.ShowLegendary()
    Posters.slots[LAST_SLOT] = { legendary = 1 }
    apply(LAST_SLOT)
end

--- Takes a slot's bounty: the player hunts it, its poster comes off the board and
--- the next bounty hangs in its place. A legendary bounty's poster stays up.
---@param slot integer 1 to 3.
---@return table? bounty The bounty taken; nil when the slot shows none.
function Posters.Take(slot)
    local shown = Posters.slots[slot]
    local legendary = shown and shown.legendary and LEGENDARIES[shown.legendary]
    if legendary then
        Posters.hunting = legendary
        return legendary
    end

    local bounty = Posters.GetBounty(slot)
    if not bounty then return nil end

    Posters.taken[bounty.id] = true
    Posters.hunting = bounty
    local index = findBounty(Posters.slots[slot].bounty)
    Posters.slots[slot] = index and { bounty = index } or {}
    apply(slot)
    return bounty
end

--- Gets the rows a poster reads as in the translation overlay: its header, name,
--- reward and text, as the game reads a poster out.
---@param slot integer 1 to 3.
---@return table? rows Nil when the slot shows no bounty poster.
function Posters.GetRows(slot)
    local bounty = Posters.GetBounty(slot)
    if not bounty then return nil end

    local header = getText(bounty.deadOrAlive and "header.deadOrAlive" or "header.wanted")
    return {
        { text = header, style = "header" },
        { text = Posters.GetName(bounty), style = "subHeader", divider = true },
        { text = getText(REWARDS[bounty.difficulty]), style = "center", divider = true },
        getText(("bounty.%s.body"):format(bounty.id)),
    }
end
