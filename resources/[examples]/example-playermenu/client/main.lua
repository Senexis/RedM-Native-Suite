-- The player menu example: /playermenu opens the game's Red Dead Online player
-- menu on its root page with a sample camp, online options and playlists;
-- /playermenu camp opens it on the camp size page, /playermenu join on Quick Join
-- and /playermenu emotes on the emote types. Picking a camp size and a location
-- sets up the camp (its stats, the ticked location and the location page's
-- picture); picking a walk style or a trick ticks it, and an emote is equipped,
-- favored or filtered as its prompts say. Posse lists two posses nearby: picking
-- one opens its options, Join and Form a Posse put you in one, Abandon takes you
-- out, and View Posse on a player opens theirs; Quit to Free Roam asks the posse
-- alert while you ride with others. /playermenu moonshine, playlists, telegrams,
-- sightings and bounties open the mission menus: picking a shack ticks it, a
-- telegram playlist (also under Telegrams on the root page) opens its missions, a
-- telegram mission is marked played and a bounty sets the stars. Picking a
-- playlist on Jobs starts matchmaking: the root page's Quick Join row reads
-- [Matchmaking] and Exit Matchmaking stops it. Stables lists two horses and a
-- wagon with their stats; picking a horse makes it the active one. /playermenu
-- freeroam opens Free Roam Missions with two tabs and a difficulty; launching a
-- mission marks it played. /playermenu mail opens the post office with three
-- letters under the game's Deliveries header; pressing a letter collects it and it
-- leaves the list. /playermenu invites opens the invites under the game's Invites
-- header, with three invites on three tabs: View shows an invite's details, and
-- accepting or declining one takes it off the list. With the menu open on the
-- posse settings, /playermenu positions shows Member Positions (Promote and
-- Demote make a member deputy and back); on the vehicle stables, /playermenu
-- specialty shows the vehicle specialty. /playermenu log opens the
-- single player Log on its Invites tab, with the same invites. /playermenu poker,
-- pokerlanding and pokerjoin open the poker menus; buying in hides the buy-in
-- prompts. Every row picked or stepper turned is printed in the F8 console.
-- native-playermenu only shows the menu, through NativePlayerMenu from
-- @native-playermenu/client/api.lua

local Text <const> = NativeLib.Text
local Config <const> = ExamplePlayermenu.Config

---@class Camp
---@field size string? "small" or "large", once picked.
---@field location string? The location's id, once picked.
local Camp = {
    size = nil,
    location = nil,
}

---@class Choices
---@field walkStyle string The picked walk style's id.
---@field trick string The picked trick's id.
---@field equipped table<string, boolean> The equipped emotes, by id.
---@field favorites table<string, string> Each emote type's favorite emote id.
---@field showingEquipped boolean Whether the emote lists show only equipped ones.
local Choices = {
    walkStyle = Config.walkStyles[1].id,
    trick = Config.tricks[1].id,
    equipped = {},
    favorites = {},
    showingEquipped = false,
}

---@class Posse
---@field list table[] The posses: the config's, and yours once formed.
---@field joined string? The posse you are in.
---@field shown string? The posse the posse pages show.
---@field deputies table<string, boolean> The members promoted to deputy, by id.
local Posse = {
    list = {},
    joined = nil,
    shown = nil,
    deputies = {},
}

for index, posse in ipairs(Config.posses) do
    Posse.list[index] = posse
end

---@class Missions
---@field shack string? The moonshine shack bought.
---@field played table<string, boolean> The telegram and Free Roam missions
--- played, by id.
---@field playlist string The telegram playlist picked.
---@field difficulty integer The bounty replay's stars.
---@field boughtIn boolean Whether you bought in to the poker game.
local Missions = {
    shack = nil,
    played = {},
    playlist = "featured",
    difficulty = 3,
    boughtIn = false,
}

---@class Mail
---@field collected table<string, boolean> The letters collected, by id.
local Mail = {
    collected = {},
}

---@class Invites
---@field answered table<string, boolean> The invites accepted or declined, by id.
local Invites = {
    answered = {},
}

---@class Stable
---@field horse string The active horse.
local Stable = {
    horse = "buck",
}

--- Prints a line in the F8 console.
---@param key string The line's text key under log.
---@param values table? Its placeholders.
local function say(key, values)
    print("[ExamplePlayermenu] " .. Text.ToString(Text.GetText("log." .. key, values)))
end

--- Gets a location by its id.
---@param id any
---@return table? location
local function findLocation(id)
    for _, location in ipairs(Config.locations) do
        if location.id == id then return location end
    end
end

--- Writes the camp location list, ticking the camp's location.
local function writeLocations()
    local rows = {}
    for index, location in ipairs(Config.locations) do
        rows[index] = {
            id = location.id,
            label = Text.GetText("camp.locations." .. location.id),
            checked = location.id == Camp.location,
        }
    end

    NativePlayerMenu.GetPage("campLocation"):Update({
        title = Text.GetText("camp.locations." .. (Camp.location or Config.locations[1].id)),
        locations = rows,
        image = Config.locations[1].image,
        price = Config.locationPrice,
        priceEnabled = true,
    })
end

--- Writes the camp page and its stats, as the camp is.
local function writeCamp()
    local location = findLocation(Camp.location)
    local large = Camp.size == "large"
    NativePlayerMenu.GetPage("camp"):Update({
        hasCamp = location ~= nil,
        flag = {
            values = { Text.GetText("camp.flagRaised"), Text.GetText("camp.flagLowered") },
            index = 1,
            enabled = location ~= nil,
        },
        district = location and Text.GetText("camp.locations." .. location.id) or "",
        size = Text.GetText(large and "camp.large" or "camp.small"),
        dailyFee = large and Config.largeFee or Config.smallFee,
        description = Text.GetText("camp.description"),
        image = location and location.image or NativePlayerMenu.unset,
        statsEnabled = location ~= nil,
    })
end

--- Makes the rows of a list, ticking the picked one.
---@param entries table The config's entries: id and the game's text key.
---@param picked string The picked entry's id.
---@return table rows
local function makeRows(entries, picked)
    local rows = {}
    for index, entry in ipairs(entries) do
        rows[index] = {
            id = entry.id,
            label = Text.GetGameText(entry.label),
            checked = entry.id == picked,
        }
    end

    return rows
end

--- Writes the walk styles and the tricks, ticking the picked ones.
local function writeStyles()
    NativePlayerMenu.GetPage("walkStyles"):SetStyles(makeRows(Config.walkStyles, Choices.walkStyle))
    NativePlayerMenu.GetPage("gunSpinning"):Update({
        tricks = makeRows(Config.tricks, Choices.trick),
        previewEnabled = true,
    })
end

--- Writes each emote type's emotes: equipped, favorite, and only the equipped
--- ones while the list shows those.
local function writeEmotes()
    local patch = { showingEquipped = Choices.showingEquipped }
    for category, emotes in pairs(Config.emotes) do
        local rows = {}
        for _, emote in ipairs(emotes) do
            local equipped = Choices.equipped[emote.id] == true
            if equipped or not Choices.showingEquipped then
                rows[#rows + 1] = {
                    id = emote.id,
                    label = Text.GetGameText(emote.kit),
                    image = { "multiwheel_emotes", emote.image },
                    equipped = equipped,
                    favorite = Choices.favorites[category] == emote.id,
                }
            end
        end

        patch[category] = rows
    end

    NativePlayerMenu.GetPage("emotes"):Update(patch)
end

--- Gets a player's name: yours for "you".
---@param id string
---@return string name
local function getPlayerName(id)
    for _, player in ipairs(Config.players) do
        if player.id == id then return player.name or GetPlayerName(PlayerId()) end
    end

    return tostring(id)
end

--- Gets a posse by its id.
---@param id any
---@return table? posse
local function findPosse(id)
    for _, posse in ipairs(Posse.list) do
        if posse.id == id then return posse end
    end
end

--- Gets a posse's members: its own, and you once you joined it.
---@param posse table
---@return string[] members
local function getMembers(posse)
    local members = {}
    for index, member in ipairs(posse.members) do
        members[index] = member
    end

    -- A posse you formed already lists you
    if Posse.joined == posse.id and posse.id ~= "mine" then
        members[#members + 1] = "you"
    end

    return members
end

--- Gets the posse a player is in.
---@param id string
---@return table? posse
local function findPlayerPosse(id)
    for _, posse in ipairs(Posse.list) do
        for _, member in ipairs(getMembers(posse)) do
            if member == id then return posse end
        end
    end
end

--- Gets a posse's description panel: its leader (its first member), reputation,
--- type and hostility.
---@param posse table
---@return table panel
local function getPanel(posse)
    return {
        leader = getPlayerName(getMembers(posse)[1]),
        reputation = Text.GetText("posse.reputation"),
        type = Text.GetText("posse.persistent"),
        hostility = Text.GetText("posse.hostility"),
        hostilityColor = "COLOR_GREEN",
    }
end

--- Gets the texts of a stepper's values from their text keys under posse.
---@param ... string
---@return table values
local function getValues(...)
    local values = {}
    for index, key in ipairs({ ... }) do
        values[index] = Text.GetText("posse." .. key)
    end

    return values
end

--- Writes the posse list: each posse with its members, yours ticked.
local function writePosses()
    local rows = {}
    for index, posse in ipairs(Posse.list) do
        local members = getMembers(posse)
        rows[index] = {
            id = posse.id,
            name = Text.GetText("posse.names." .. posse.id),
            members = Text.GetText("posse.count", { count = #members, seats = posse.seats }),
            icon = members[1] == "you" and "leader" or nil,
            checked = Posse.joined == posse.id,
            details = getPanel(posse),
        }
    end

    NativePlayerMenu.GetPage("posses"):Update({
        landing = Posse.joined and "options" or NativePlayerMenu.unset,
        title = Text.GetText("posse.nearby"),
        posses = rows,
        createEnabled = Posse.joined == nil,
        emptyText = Text.GetText("posse.empty"),
    })
end

--- Writes the posse pages for one posse: its options, members and settings, as
--- you are in it or not.
---@param id any The posse's id.
local function showPosse(id)
    local posse = findPosse(id)
    if not posse then return end

    Posse.shown = id
    local members = getMembers(posse)
    local joined = Posse.joined == id
    local rows = {}
    local positions = {}
    for index, member in ipairs(members) do
        local position = index == 1 and "leader" or (Posse.deputies[member] and "deputy" or "member")
        positions[index] = {
            id = member,
            name = getPlayerName(member),
            position = Text.GetText("posse." .. position),
        }
        rows[index] = {
            id = member,
            name = getPlayerName(member),
            position = Text.GetText(index == 1 and "posse.leader" or "posse.member"),
            reputation = Text.GetText("posse.reputation"),
            hostility = Text.GetText("posse.hostility"),
            hostilityColor = "COLOR_GREEN",
        }
    end

    NativePlayerMenu.GetPage("posse"):Update({
        title = Text.GetText("posse.names." .. id),
        details = getPanel(posse),
        memberCount = Text.GetText("posse.count", { count = #members, seats = posse.seats }),
        members = rows,
        membersTitle = Text.GetText("posse.members"),
        modes = {
            {
                id = "infighting",
                label = Text.GetText("posse.infighting"),
                enabled = joined,
                infighting = true,
            },
        },
        positions = positions,
        promoteEnabled = joined and members[1] == "you",
        demoteEnabled = joined and members[1] == "you",
        joinVisible = not joined and Posse.joined == nil,
        versusEnabled = joined,
        settingsEnabled = joined,
        inviteEnabled = joined,
        abandonVisible = joined,
    })
    NativePlayerMenu.GetPage("posseSettings"):Update({
        name = Text.GetText("posse.names." .. id),
        type = Text.GetText("posse.persistent"),
        privacy = { values = getValues("closed", "open") },
        outfit = { values = getValues("outfitNone", "outfitCity", "outfitRugged") },
        friendlyFire = { values = getValues("friendlyFireOff", "friendlyFireOn") },
        disbandVisible = joined and members[1] == "you",
        abandonVisible = joined and members[1] ~= "you",
    })
end

--- Writes Quit to Free Roam's alert: the posse one while you are in a posse with
--- others or led by another, as the game asks; else the solo one. The root
--- sub header's icon shows the leader's while you lead the posse.
local function writeQuit()
    local posse = findPosse(Posse.joined)
    local members = posse and getMembers(posse) or {}
    local alone = #members == 1 and members[1] == "you"
    NativePlayerMenu.GetPage("main"):Update({
        quitVisible = true,
        quitAlert = (posse and not alone) and "posseMember" or "solo",
        status = members[1] == "you" and "leader" or "normal",
    })
end

--- Writes the players list and the player options page: you first, under your
--- own name.
local function writePlayers()
    local rows = {}
    for index, player in ipairs(Config.players) do
        local posse = findPlayerPosse(player.id)
        rows[index] = {
            id = player.id,
            name = player.name or GetPlayerName(PlayerId()),
            rank = tostring(player.rank),
            color = player.color,
            icon = { "generic_textures_tu", "mp_rank_shield" },
            posse = posse and getPanel(posse) or nil,
        }
    end

    NativePlayerMenu.GetPage("players"):Update({
        filter = Text.GetText("players.filter"),
        players = rows,
        filterPrompt = Text.GetText("players.filterPrompt"),
        filterPromptEnabled = true,
        filterPromptVisible = true,
    })
    NativePlayerMenu.GetPage("playerOptions"):Update({
        voiceChat = Text.GetText("players.voiceChat"),
        muteText = Text.GetText("players.mute"),
        muteEnabled = true,
        muteVisible = true,
    })
end

--- Answers a row the player picked on the emote, walk style and gun spinning
--- pages.
---@param event table The select event.
local function pickStyle(event)
    if event.page == "walkStyles" then
        Choices.walkStyle = event.id
        writeStyles()
    elseif event.page == "gunSpinning" and event.item == "trick" then
        Choices.trick = event.id
        writeStyles()
    elseif event.page == "emotes" and event.id ~= nil then
        if event.item == "favorite" then
            local favorite = Choices.favorites[event.category] ~= event.id
            Choices.favorites[event.category] = favorite and event.id or nil
        elseif event.item == "filter" then
            Choices.showingEquipped = not Choices.showingEquipped
        else
            Choices.equipped[event.id] = not Choices.equipped[event.id]
        end

        writeEmotes()
    end
end

--- Writes Form a Posse: the steppers, your camp and the fee.
local function writePosseCreate()
    local location = findLocation(Camp.location)
    NativePlayerMenu.GetPage("posseCreate"):Update({
        type = { values = getValues("persistent", "temporary") },
        privacy = { values = getValues("open", "closed") },
        friendlyFire = { values = getValues("friendlyFireOn", "friendlyFireOff") },
        camp = location and Text.GetText("camp.locations." .. location.id) or "",
        name = Text.GetText("posse.names.mine"),
        submitEnabled = Posse.joined == nil,
        fee = Config.posseFee,
    })
end

--- Answers a row the player picked on the posse pages: a posse opens its
--- options, Join and Form a Posse put you in one, Abandon takes you out.
---@param event table The select event.
local function pickPosse(event)
    if event.page == "posses" and event.item == "posse" then
        showPosse(event.id)
    elseif event.page == "playerOptions" and event.item == "openPosse" then
        local posse = findPlayerPosse(event.player)
        if posse then
            showPosse(posse.id)
        end
    elseif event.page == "posse" and event.item == "join" then
        Posse.joined = Posse.shown
    elseif event.page == "posseCreate" and event.item == "submit" and Posse.joined == nil then
        Posse.list[#Posse.list + 1] = { id = "mine", members = { "you" }, seats = 7 }
        Posse.joined = "mine"
        Posse.shown = "mine"
    elseif (event.page == "posse" or event.page == "posseSettings") and (event.item == "abandon" or event.item == "disband") then
        Posse.joined = nil
    elseif event.page == "posse" and (event.item == "promote" or event.item == "demote") and event.id ~= nil then
        Posse.deputies[event.id] = event.item == "promote" or nil
    else
        return
    end

    writePosses()
    writePosseCreate()
    writePlayers()
    writeQuit()
    showPosse(Posse.shown or Posse.joined)
end

--- Writes the stable: two horses and a wagon, the active horse ticked.
local function writeStable()
    local horses = {}
    for index, id in ipairs({ "buck", "dusty" }) do
        horses[index] = {
            id = id,
            name = Text.GetText("stable." .. id),
            subtitle = Text.GetText("stable.level", { level = index + 2 }),
            checked = Stable.horse == id,
            stats = {
                speed = 7 - index,
                acceleration = 4 + index,
                handling = Text.GetText("stable.standard"),
                type = Text.GetText("stable.race"),
                breed = Text.GetText("stable.morgan"),
                coat = Text.GetText("stable.bay"),
                gender = Text.GetText("stable.male"),
                health = { value = 0.8, max = 7, core = 15 },
                stamina = { value = 0.6, max = 6, core = 12 },
                bonding = index + 1,
            },
        }
    end

    local access = {
        Text.GetText("stable.owner"),
        Text.GetText("stable.posse"),
        Text.GetText("stable.everyone"),
    }
    NativePlayerMenu.GetPage("horses"):Update({
        access = { values = access },
        cargoAccess = { values = access },
        leading = { values = { Text.GetText("stable.no"), Text.GetText("stable.yes") } },
        horses = horses,
        filter = Text.GetText("stable.owned"),
        name = Text.GetText("stable." .. Stable.horse),
        summary = Text.GetText("stable.summary"),
    })
    NativePlayerMenu.GetPage("vehicles"):Update({
        access = { values = access },
        vehicles = {
            {
                id = "wagon",
                name = Text.GetText("stable.wagon"),
                checked = true,
                stats = {
                    maxSpeed = Text.GetText("stable.slow"),
                    acceleration = Text.GetText("stable.fair"),
                    steering = Text.GetText("stable.heavy"),
                    description = Text.GetText("stable.wagonText"),
                },
            },
        },
        filter = Text.GetText("stable.wagons"),
        name = Text.GetText("stable.wagon"),
    })
end

--- Answers a horse the player picked: it becomes the active one.
---@param event table The select event.
local function pickHorse(event)
    if event.page ~= "horses" or event.item ~= "horse" then return end

    Stable.horse = event.id
    writeStable()
end

--- Writes the moonshine page, the shacks with the bought one ticked.
local function writeMoonshine()
    local shacks = {}
    for index, id in ipairs({ "lemoyne", "newHanover" }) do
        shacks[index] = {
            id = id,
            label = Text.GetText("missions.shacks." .. id),
            checked = Missions.shack == id,
        }
    end

    NativePlayerMenu.GetPage("moonshine"):Update({
        title = Text.GetText("missions.moonshine"),
        locations = shacks,
        image = Config.locations[1].image,
        price = { cash = Config.shackPrice },
    })
end

--- Writes the telegram playlists page and the missions page of the playlist
--- picked: the story playlist has only its first mission.
local function writeTelegrams()
    NativePlayerMenu.GetPage("telegrams"):Set("playlists", {
        {
            id = "featured",
            title = Text.GetText("missions.playlists.featured"),
            description = Text.GetText("missions.playlists.featuredText"),
        },
        {
            id = "story",
            title = Text.GetText("missions.playlists.story"),
            description = Text.GetText("missions.playlists.storyText"),
        },
    })

    local missions = {
        {
            id = "jake",
            title = Text.GetText("missions.jake"),
            subtitle = Text.GetText("missions.easy"),
            image = { "inventory_items_mp", "folder_letters_cloud" },
            done = Missions.played.jake == true,
            details = {
                title = Text.GetText("missions.jake"),
                image = Config.locations[1].image,
                text = Text.GetText("missions.jakeText"),
            },
        },
        {
            id = "abe",
            title = Text.GetText("missions.abe"),
            subtitle = Text.GetText("missions.hard"),
            image = { "inventory_items_mp", "folder_letters_cloud" },
            done = Missions.played.abe == true,
            timed = true,
        },
    }
    if Missions.playlist == "story" then
        missions[2] = nil
    end

    NativePlayerMenu.GetPage("cloudDrop"):Update({
        title = Text.GetText("missions.playlists." .. Missions.playlist),
        missions = missions,
        description = Text.GetText("missions.telegramText"),
    })
end

--- Writes the animal sightings page.
local function writeSightings()
    NativePlayerMenu.GetPage("animalSightings"):Update({
        sightings = {
            {
                id = "bear",
                title = Text.GetText("missions.bear"),
                subtitle = Text.GetText("missions.roanoke"),
                image = { "toasts_mp_generic", "TOAST_MP_ANIMAL" },
                location = "ROANOKE_RIDGE",
            },
            {
                id = "elk",
                title = Text.GetText("missions.elk"),
                subtitle = Text.GetText("missions.bigValley"),
                image = { "toasts_mp_generic", "TOAST_MP_ANIMAL" },
                location = "BIG_VALLEY",
            },
        },
        hideoutEnabled = true,
    })
end

--- Writes the bounty replay page.
local function writeBounties()
    NativePlayerMenu.GetPage("bountyReplay"):Update({
        title = Text.GetText("missions.bounties"),
        bounties = {
            { id = "red", title = Text.GetText("missions.red") },
            { id = "yukon", title = Text.GetText("missions.yukon") },
        },
        difficulty = Missions.difficulty,
        description = Text.GetText("missions.bountyText"),
    })
end

--- Writes the free roam missions page, with its tabs and costs.
local function writeFreeRoam()
    NativePlayerMenu.GetPage("gfhMissions"):Update({
        tabs = { Text.GetText("freeRoam.tabMissions"), Text.GetText("freeRoam.tabLegendary") },
        missions = {
            {
                id = "duel",
                title = Text.GetText("freeRoam.duel"),
                subtitle = Text.GetText("freeRoam.subtitle"),
                image = { "menu_textures", "mp_gun_for_hire_menu" },
                done = Missions.played.duel == true,
                description = Text.GetText("freeRoam.duelText"),
            },
            {
                id = "etta",
                tab = 2,
                title = Text.GetText("freeRoam.etta"),
                subtitle = Text.GetText("freeRoam.legendary"),
                image = { "menu_textures", "mp_gun_for_hire_menu" },
                done = Missions.played.etta == true,
                description = Text.GetText("freeRoam.ettaText"),
                cost = Config.legendaryCost,
            },
        },
        difficulty = {
            values = {
                Text.GetText("freeRoam.standard"),
                Text.GetText("freeRoam.hardcore"),
                Text.GetText("freeRoam.ruthless"),
            },
        },
        costText = Text.GetText("freeRoam.cost"),
    })
end

--- Writes the poker page, with its buy-in while the player has not bought in.
local function writePoker()
    NativePlayerMenu.GetPage("minigame"):Update({
        title = Text.GetText("poker.title"),
        image = { "map_card_poker_valentine", "image" },
        description = Text.GetText("poker.details"),
        buyIn = Text.GetText("poker.buyIn", { price = Config.pokerBuyIn }),
        buyInVisible = not Missions.boughtIn,
        publicBuyIn = Text.GetText("poker.buyIn", { price = Config.pokerBuyIn }),
        publicBuyInVisible = not Missions.boughtIn,
        publicBuyInEnabled = true,
        privateEnabled = true,
    })
end

--- Writes the post office page: the letters not collected yet.
local function writeMail()
    local letters = {}
    for _, letter in ipairs(Config.letters) do
        if not Mail.collected[letter.id] then
            letters[#letters + 1] = {
                id = letter.id,
                title = Text.GetText("mail." .. letter.id),
                subtitle = Text.GetText("mail." .. letter.id .. "From"),
                image = letter.image,
                prompt = Text.GetText("mail.collect"),
            }
        end
    end

    NativePlayerMenu.GetPage("postOffice"):Set("letters", letters)
end

--- Gets an invite of the config by its id.
---@param id any
---@return table? invite
local function findInvite(id)
    for _, invite in ipairs(Config.invites) do
        if invite.id == id then return invite end
    end
end

--- Writes the invites page: the invites not answered yet, on the game's three
--- tabs, and the root page's Invites row with its badge while there are any.
local function writeInvites()
    local invites = {}
    for _, invite in ipairs(Config.invites) do
        if not Invites.answered[invite.id] then
            local key = "invites." .. invite.id
            local details = nil
            if invite.details then
                details = {
                    image = invite.details,
                    description = Text.GetText(key .. "Text"),
                    players = Text.GetText(key .. "Players"),
                    from = invite.from and Text.GetText("invites.senders." .. invite.from) or nil,
                }
            end

            invites[#invites + 1] = {
                id = invite.id,
                title = Text.GetText(key),
                subtitle = Text.GetText(key .. "Subtitle"),
                image = invite.image,
                tab = invite.tab,
                profile = invite.from ~= nil,
                details = details,
            }
        end
    end

    NativePlayerMenu.GetPage("invites"):Update({
        tabs = {
            Text.GetText("invites.tabs.all"),
            Text.GetText("invites.tabs.game"),
            Text.GetText("invites.tabs.posse"),
        },
        invites = invites,
    })
    NativePlayerMenu.GetPage("main"):Update({
        invitesEnabled = true,
        invitesBadge = #invites > 0,
    })
end

--- Writes the mission pages: the moonshine shacks (the bought one ticked), the
--- telegram missions, the animal sightings, the bounty replays, the free roam
--- missions and the poker game.
local function writeMissions()
    writeMoonshine()
    writeTelegrams()
    writeSightings()
    writeBounties()
    writeFreeRoam()
    writePoker()
end

--- Answers a row the player picked on the mission pages: a shack is bought, a
--- mission is marked played, a bounty sets the stars and a buy-in hides its
--- prompts.
---@param event table The select event.
local function pickMission(event)
    if event.page == "moonshine" and event.item == "location" then
        Missions.shack = event.id
    elseif event.page == "telegrams" and event.item == "playlist" then
        Missions.playlist = event.id
    elseif event.page == "cloudDrop" and event.item == "mission" then
        Missions.played[event.id] = true
    elseif event.page == "bountyReplay" and event.item == "bounty" then
        Missions.difficulty = event.id == "red" and 2 or 4
    elseif event.page == "gfhMissions" and event.item == "mission" then
        Missions.played[event.id] = true
    elseif event.page == "minigame" and (event.item == "buyIn" or event.item == "publicBuyIn") then
        Missions.boughtIn = true
    else
        return
    end

    writeMissions()
end

--- Answers a letter whose press completed: it is collected and leaves the list.
---@param event table The select event.
local function collectLetter(event)
    if event.page ~= "postOffice" or event.item ~= "letter" then return end

    Mail.collected[event.id] = true
    writeMail()
end

--- Answers the invites' prompts: Accept on the details screen (or Select on an
--- invite without details) and Decline or Delete take the invite off the list;
--- the profile prompt prints whose profile it is.
---@param event table The select event.
local function answerInvite(event)
    local invite = event.page == "invites" and findInvite(event.id)
    if not invite then return end

    local title = Text.GetText("invites." .. invite.id)
    if event.item == "accept" or event.item == "invite" then
        say("inviteAccepted", { invite = Text.ToString(title) })
    elseif event.item == "delete" then
        say("inviteDeclined", { invite = Text.ToString(title) })
    elseif event.item == "profile" and invite.from then
        say("inviteProfile", {
            player = Text.ToString(Text.GetText("invites.senders." .. invite.from)),
        })
        return
    else
        return
    end

    Invites.answered[invite.id] = true
    writeInvites()
end

--- Answers the focused animal sighting: the map shows its district.
---@param event table The focus event.
local function focusSighting(event)
    if event.page ~= "animalSightings" or event.id == nil then return end

    NativePlayerMenu.GetPage("animalSightings"):SetLocation(event.id == "bear" and "ROANOKE_RIDGE" or "BIG_VALLEY")
end

--- Sets every page the example fills.
local function setPages()
    NativePlayerMenu.GetPage("main"):Update({
        header = Text.GetText("header"),
        footer = Text.GetText("footer"),
        playersEnabled = true,
        telegramsEnabled = true,
        rank = Config.players[1].rank,
    })

    NativePlayerMenu.GetPage("log"):Set("tab", "invites")

    NativePlayerMenu.GetPage("campSize"):Update({
        description = Text.GetText("camp.smallText"),
        dailyFee = Config.smallFee,
    })

    local playlists = {}
    for _, playlist in ipairs(Config.playlists) do
        playlists[playlist .. "Visible"] = true
        playlists[playlist .. "Enabled"] = not Config.disabledPlaylists[playlist]
    end

    NativePlayerMenu.GetPage("jobs"):Update(playlists)
    NativePlayerMenu.GetPage("options"):Update({
        voice = {
            values = {
                Text.GetText("options.voiceEveryone"),
                Text.GetText("options.voicePosse"),
                Text.GetText("options.voiceOff"),
            },
        },
        session = {
            values = {
                Text.GetText("options.sessionPublic"),
                Text.GetText("options.sessionFriends"),
            },
        },
        passive = {
            values = {
                Text.GetText("options.passiveDefensive"),
                Text.GetText("options.passiveOffensive"),
            },
            index = 1,
        },
        hostility = Text.GetText("options.hostility"),
        hostilityColor = "COLOR_GREEN",
        text = Text.GetText("options.text"),
        emotesEnabled = true,
        walkStylesEnabled = true,
        gunSpinningEnabled = true,
    })

    writeCamp()
    writeLocations()
    writeStyles()
    writeEmotes()
    writePlayers()
    writePosses()
    writePosseCreate()
    writeQuit()
    showPosse(Posse.list[1].id)
    writeMissions()
    writeMail()
    writeInvites()
    writeStable()
end

--- Shows a camp size's description and daily fee, as the page does for the
--- focused or picked size.
---@param size string "small" or "large".
local function showCampSize(size)
    local large = size == "large"
    NativePlayerMenu.GetPage("campSize"):Update({
        description = Text.GetText(large and "camp.largeText" or "camp.smallText"),
        dailyFee = large and Config.largeFee or Config.smallFee,
    })
end

-- The playlists Jobs shows, as a set
local PLAYLISTS <const> = {}
for _, playlist in ipairs(Config.playlists) do
    PLAYLISTS[playlist] = true
end

--- Answers a playlist picked on Jobs and Exit Matchmaking: matchmaking starts
--- with the game's two lines, the series and the players matched, or stops.
---@param event table The select event.
local function pickMatchmaking(event)
    local page = NativePlayerMenu.GetPage("matchmaking")
    if event.page == "jobs" and PLAYLISTS[event.item] then
        page:Update({
            active = true,
            lines = {
                Text.GetText("matchmaking.series." .. event.item),
                Text.GetText("matchmaking.players", { count = 3 }),
            },
        })
    elseif (event.page == "main" and event.item == "cancelMatchmaking") or (event.page == "matchmaking" and event.item == "cancel") then
        page:Update({ active = false, lines = NativePlayerMenu.unset })
    end
end

--- Answers a row the player picked on the camp pages.
---@param event table The select event.
local function pickCamp(event)
    if event.page == "campSize" then
        Camp.size = event.item
        showCampSize(event.item)
    elseif event.page == "campLocation" and findLocation(event.id) then
        Camp.location = event.id
        writeLocations()
    end

    writeCamp()
end

NativePlayerMenu.AddEventHandler("focus", function(event)
    if event.page == "campLocation" then
        local location = findLocation(event.id)
        NativePlayerMenu.GetPage("campLocation"):SetImage(location and location.image or Config.locations[1].image)
        return
    end

    if event.page == "campSize" then
        showCampSize(event.item)
    end

    focusSighting(event)
    say("focus", { page = tostring(event.page), item = tostring(event.id or event.item) })
end)

NativePlayerMenu.AddEventHandler("select", function(event)
    if event.player ~= nil then
        say("selectFor", {
            page = event.page,
            item = tostring(event.item),
            player = tostring(event.player),
        })
    else
        say("select", { page = tostring(event.page), item = tostring(event.id or event.item) })
    end
    pickCamp(event)
    pickMatchmaking(event)
    pickStyle(event)
    pickPosse(event)
    pickMission(event)
    collectLetter(event)
    answerInvite(event)
    pickHorse(event)
end)

NativePlayerMenu.AddEventHandler("change", function(event)
    say("change", { page = event.page, key = event.key, value = Text.ToString(event.value) })
end)

NativePlayerMenu.AddEventHandler("closed", function(event)
    say("closed", { reason = tostring(event.reason) })
end)

-- The page each /playermenu argument opens on
local PAGES <const> = {
    camp = "campSize",
    join = "matchmaking",
    emotes = "emotes",
    moonshine = "moonshine",
    playlists = "telegrams",
    telegrams = "cloudDrop",
    sightings = "animalSightings",
    bounties = "bountyReplay",
    freeroam = "gfhMissions",
    mail = "postOffice",
    invites = "invites",
    log = "log",
    poker = "minigame",
    pokerlanding = "minigameLanding",
    pokerjoin = "minigameJoin",
}

-- The screens each /playermenu argument moves the open menu to: Member
-- Positions from the posse settings, the vehicle specialty from the vehicle
-- stables
local SCREENS <const> = {
    positions = "positions",
    specialty = "vehicleSpecialty",
}

RegisterCommand("playermenu", function(_, arguments)
    if arguments[1] == "close" then
        if not NativePlayerMenu.Close() then
            say("notOpen")
        end
        return
    end

    local screen = SCREENS[arguments[1]]
    if screen then
        local ok, reason = NativePlayerMenu.Show(screen)
        if not ok then
            say("notShown", { reason = tostring(reason) })
        end
        return
    end

    local page = arguments[1] == nil and "main" or PAGES[arguments[1]]
    if not page then
        say("usage")
        return
    end

    CreateThread(function()
        local ok, reason = NativePlayerMenu.Open({ page = page })
        if not ok then
            say("refused", { reason = tostring(reason) })
        end
    end)
end, false)

setPages()
