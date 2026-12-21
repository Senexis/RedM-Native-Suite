-- The lobby example: /lobby opens the game's pre-match lobby for a team shootout,
-- with you and five sample players on two teams. native-lobby only shows the
-- lobby and tells us what you do in it; everything that happens is this
-- example's:
-- - Ready Up readies you (or not), the sample players ready up one by one, and
--   once everyone is ready the start timer counts down and the lobby closes
-- - the teams lock timer counts down from the open; once it runs out the teams
--   stepper dims and Join Team hides
-- - the teams stepper and the players page's tabs show a team; Join Team moves you
--   onto it while it has room and the teams aren't locked
-- - the game options, preferred position and outfits keep what you pick, and the
--   player options print what you used them on (Mute turns into Unmute)
-- - the side pages keep what you pick: your horse, starting inventory item,
--   weapons (each slot shows the weapon it holds) and nominated mission (on the
--   game's mode tabs with its mode icon; the main page's card shows it while the
--   Nominate row is focused, the tip before you nominate; the row's exclamation
--   mark turns into a tick and the nominate page's footer names it); the
--   purchases spend the example's cash (the Health Tonic shows its effect
--   icons); invites and invited players print, and the invite players page's
--   Crew tab has nobody, so its empty list text shows
-- - the game details page shows the match's picture over its description
-- - Show Stable on the players page prints the horse picked
-- - leaving prints whether you left alone or with your posse
-- Only the public API is used: NativeLobby from @native-lobby/client/api.lua and
-- the library's Text for this resource's own texts

local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Config <const> = ExampleLobby.Config

-- One second, for the ready ups and the countdown
local SECOND_MS <const> = 1000

-- The teams, in the stepper's order, and the color their players' names show in
local TEAMS <const> = { "sheriffs", "outlaws" }
local TEAM_COLORS <const> = { sheriffs = "COLOR_BLUE", outlaws = "COLOR_RED" }

-- The icons at the end of a player's row: their rank shield, or a tick once ready
local RANK_ICON <const> = { "generic_textures_tu", "mp_rank_shield" }
local READY_ICON <const> = { "generic_textures", "tick" }

-- The Nominate row's icon, as the game's: an exclamation mark until you nominate,
-- then the tick
local NOMINATE_ICON <const> = { "menu_textures", "menu_icon_exclamation_mark" }

-- The game options this lobby offers, in the page's order, and the keys of each
-- one's values' texts
local OPTIONS <const> = { "targetScore", "timeLimit", "timeOfDay", "weather" }
local OPTION_VALUES <const> = {
    targetScore = { "ten", "twenty", "thirty" },
    timeLimit = { "five", "ten", "fifteen" },
    timeOfDay = { "morning", "noon", "evening", "night" },
    weather = { "sunny", "cloudy", "rain", "fog" },
}

-- The preferred positions, and the outfits, by their texts' keys
local POSITIONS <const> = { "any", "front", "flank", "back" }
local OUTFITS <const> = { "duster", "poncho", "vest" }

-- The stable's horses: their tab (1 your own, 2 loaned) and panel
local HORSES <const> = {
    {
        id = "arabian",
        tab = 1,
        kind = "riding",
        coat = "white",
        handling = "elite",
        speed = 8,
        acceleration = 7,
    },
    {
        id = "mustang",
        tab = 1,
        kind = "riding",
        coat = "chestnut",
        handling = "race",
        speed = 6,
        acceleration = 6,
    },
    {
        id = "morgan",
        tab = 1,
        kind = "work",
        coat = "bay",
        handling = "standard",
        speed = 4,
        acceleration = 5,
    },
    {
        id = "nokota",
        tab = 2,
        kind = "war",
        coat = "blueRoan",
        handling = "standard",
        speed = 7,
        acceleration = 8,
    },
}

-- The starting inventory's items and their prices in cents; the game shows no
-- panel for Default and charges $5.00 for Gamble
local ITEMS <const> = {
    { id = "default", price = false, info = false },
    { id = "gamble", price = 500 },
    { id = "kit", price = 2500 },
}

-- The weapons each loadout slot offers, the first one held at the start
local WEAPONS <const> = {
    shortArmLeft = { "cattleman", "schofield" },
    shortArmRight = { "volcanic", "mauser" },
    longArm = { "lancaster", "litchfield" },
    longArmBackup = { "springfield", "pump" },
    melee = { "knife", "hatchet" },
    throwables = { "dynamite", "molotov" },
}
local SLOTS <const> = {
    "shortArmLeft",
    "shortArmRight",
    "longArm",
    "longArmBackup",
    "melee",
    "throwables",
}

-- The purchases: their tab (1 ammo, 2 provisions), price in cents, how many a
-- Buy Max takes (nil when they have no Buy Max) and the effect icons the panel
-- shows (nil hides them)
local PURCHASES <const> = {
    { id = "repeaterAmmo", tab = 1, price = 75, max = 6 },
    { id = "pistolAmmo", tab = 1, price = 50, max = 6 },
    { id = "dynamite", tab = 1, price = 400, sale = true },
    {
        id = "tonic",
        tab = 2,
        price = 300,
        effects = { health = 2, healthCore = { level = 1, duration = 3 } },
    },
    { id = "stew", tab = 2, price = 125 },
}

-- The missions you can nominate, by the game's mode tabs (1 Showdown, 2 Race,
-- 3 Takeover)
local MISSIONS <const> = {
    { id = "mostWanted", mode = "showdown" },
    { id = "targetRace", mode = "race" },
    { id = "spoils", mode = "takeover" },
    { id = "smoke", mode = "takeover" },
}
local MODES <const> = { "showdown", "race", "takeover" }

-- The modes' tab labels and pictures: the game's nominate tabs and its
-- mp_nominated_playlist mode icons, on the row and the nominated mission's card
local MODE_TABS <const> = {
    showdown = "MP_LOBBY_NOMINATE_C_SHOWDOWN",
    race = "MP_LOBBY_NOMINATE_C_RACE",
    takeover = "MP_LOBBY_NOMINATE_C_TAKEOVER",
}
local MODE_IMAGES <const> = {
    showdown = { "mp_nominated_playlist", "menu_icon_mp_playlist_shootout" },
    race = { "mp_nominated_playlist", "menu_icon_mp_playlist_races" },
    takeover = { "mp_nominated_playlist", "menu_icon_mp_playlist_takeover" },
}

-- The game details page's picture: a story mission map card the game's own
-- mission intro shows (432 x 242)
local PHOTO <const> = { "map_card_story_clay2_rhodes", "image" }

-- The kinds of invite, and the players you can invite by the invite players
-- page's tabs (1 friends, 2 recent players; tab 3, the crew, has nobody, so the
-- page's empty list text shows there)
local INVITES <const> = { "posse", "race" }
local INVITEES <const> = {
    { id = "arthur", tab = 1, rank = 112 },
    { id = "sadie", tab = 1, rank = 64 },
    { id = "javier", tab = 2, rank = 23 },
}

-- The lobby as this example keeps it: its players, which outfit you wear, which
-- players you muted, whether matchmaking is on, and the countdown
local lobby = nil

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleLobby] " .. text)
end

--- Makes the lobby's players: you and five sample players.
---@return table[] players
local function createPlayers()
    return {
        { id = "you", name = GetPlayerName(PlayerId()), team = "sheriffs", rank = 24 },
        { id = "colter", name = "Colter Hayes", team = "sheriffs", rank = 57 },
        { id = "ada", name = "Ada Whitlock", team = "sheriffs", rank = 12 },
        { id = "rufus", name = "Rufus Crane", team = "outlaws", rank = 88 },
        { id = "maybelle", name = "Maybelle Shaw", team = "outlaws", rank = 33 },
        { id = "jeb", name = "Jeb Calloway", team = "outlaws", rank = 5 },
    }
end

--- Finds one of the lobby's players.
---@param id any
---@return table? player
local function findPlayer(id)
    for _, player in ipairs(lobby.players) do
        if player.id == id then return player end
    end

    return nil
end

--- Counts the players on a team.
---@param team string
---@return integer count
local function countTeam(team)
    local count = 0
    for _, player in ipairs(lobby.players) do
        if player.team == team then
            count = count + 1
        end
    end

    return count
end

--- Counts the players who are ready.
---@return integer count
local function countReady()
    local count = 0
    for _, player in ipairs(lobby.players) do
        if player.ready then
            count = count + 1
        end
    end

    return count
end

--- Gets what a player's row shows.
---@param player table
---@return table row
local function getPlayerRow(player)
    return {
        id = player.id,
        name = player.name,
        team = player.team,
        color = TEAM_COLORS[player.team],
        rank = not player.ready and tostring(player.rank) or false,
        icon = player.ready and READY_ICON or RANK_ICON,
    }
end

--- Gets what every player's row shows.
---@return table[] rows
local function getPlayerRows()
    local rows = {}
    for index, player in ipairs(lobby.players) do
        rows[index] = getPlayerRow(player)
    end

    return rows
end

--- Shows what changed: the players' rows, the teams' counts, the ready up prompt
--- and whether you can join the team shown.
local function refresh()
    NativeLobby.SetPlayers(getPlayerRows())

    for _, team in ipairs(TEAMS) do
        NativeLobby.GetTeam(team):SetCount(Text.Translate("teamCount", {
            count = countTeam(team),
            size = Config.teamSize,
        }))
    end

    local you = findPlayer("you")
    local counts = { ready = countReady(), total = #lobby.players }
    NativeLobby.GetPrompt("readyUp"):SetText(Text.Translate(you.ready and "unready" or "readyUp", counts))

    local shown = NativeLobby.GetShownTeam() or TEAMS[1]
    NativeLobby.GetPrompt("joinTeam"):Update({
        visible = shown ~= you.team and not lobby.teamsLocked,
        enabled = countTeam(shown) < Config.teamSize and not you.ready,
    })
    NativeLobby.GetRow("teams"):SetEnabled(not you.ready and not lobby.teamsLocked)
end

--- Runs the start countdown once everyone is ready, then closes the lobby. Stops
--- when someone is no longer ready or the lobby closed.
local function runCountdown()
    if lobby.countingDown then return end

    lobby.countingDown = true
    local timer = NativeLobby.GetTimer("start")
    timer:Update({ visible = true, enabled = true })
    for seconds = Config.countdownSeconds, 0, -1 do
        if not lobby or countReady() < #lobby.players then
            break
        end

        timer:SetTime(Text.Translate("startsIn", { seconds = seconds }))
        if seconds == 0 then
            say(Text.Translate("started"))
            NativeLobby.Close()
            return
        end

        Wait(SECOND_MS)
    end

    if lobby then
        lobby.countingDown = false
        timer:SetEnabled(false)
    end
end

--- Counts the teams lock timer down from the open, then locks the teams. Stops
--- when the lobby closed.
---@param current table The lobby this thread is for.
local function runTeamsLock(current)
    local timer = NativeLobby.GetTimer("teamsLock")
    for seconds = Config.teamsLockSeconds - 1, 0, -1 do
        Wait(SECOND_MS)
        if lobby ~= current then return end

        timer:SetTime(Format.Timer(seconds))
    end

    -- A dimmed timer hides its time, so the locked timer stays lit to show it
    current.teamsLocked = true
    timer:SetTime(Text.Translate("teamsLocked"))
    refresh()
end

--- Starts the countdown when everyone is ready.
local function checkEveryoneReady()
    if countReady() == #lobby.players then
        CreateThread(runCountdown)
    end
end

--- Readies the sample players one by one while the lobby is open.
---@param current table The lobby this thread is for.
local function readySamplePlayers(current)
    for _, player in ipairs(current.players) do
        if player.id ~= "you" then
            Wait(Config.readyDelayMs)
            if lobby ~= current then return end

            player.ready = true
            refresh()
            checkEveryoneReady()
        end
    end
end

--- Gets the texts of one of the game options' values.
---@param key string
---@return string[] values
local function getOptionValues(key)
    local values = {}
    for index, value in ipairs(OPTION_VALUES[key]) do
        values[index] = Text.Translate(("options.%s.%s"):format(key, value))
    end

    return values
end

--- Formats cents as the game writes money.
---@param cents integer
---@return string
local function formatCash(cents)
    return Format.Money(cents / 100)
end

--- Gets the stable's horses.
---@return table[] horses
local function getHorses()
    local horses = {}
    for index, horse in ipairs(HORSES) do
        horses[index] = {
            id = horse.id,
            name = Text.Translate("horses." .. horse.id),
            tab = horse.tab,
            chosen = horse.id == lobby.horse,
            tooltip = Text.Translate("horseTooltip"),
            type = Text.Translate("horseTypes." .. horse.kind),
            breed = Text.Translate("horses." .. horse.id),
            coat = Text.Translate("coats." .. horse.coat),
            handling = Text.Translate("handling." .. horse.handling),
            gender = Text.Translate("gender"),
            speed = horse.speed,
            acceleration = horse.acceleration,
        }
    end

    return horses
end

--- Finds one of the starting inventory's items.
---@param id any
---@return table item The default item when no item has that id.
local function findItem(id)
    for _, item in ipairs(ITEMS) do
        if item.id == id then return item end
    end

    return ITEMS[1]
end

--- Gets the starting inventory's items.
---@return table[] items
local function getItems()
    -- The item you have gives its price back when you change it
    local budget = lobby.cash + (findItem(lobby.item).price or 0)
    local items = {}
    for index, item in ipairs(ITEMS) do
        local hasInfo = item.info ~= false
        items[index] = {
            id = item.id,
            label = Text.Translate(("items.%s.label"):format(item.id)),
            title = hasInfo and Text.Translate(("items.%s.label"):format(item.id)) or false,
            contents = hasInfo and Text.Translate(("items.%s.contents"):format(item.id)) or "",
            price = item.price,
            affordable = item.price == false or item.price <= budget,
            chosen = item.id == lobby.item,
        }
    end

    return items
end

--- Gets the weapon loadout's weapons, ticking the one each slot holds.
---@return table[] weapons
local function getWeapons()
    local weapons = {}
    for _, slot in ipairs(SLOTS) do
        for _, id in ipairs(WEAPONS[slot]) do
            weapons[#weapons + 1] = {
                id = id,
                slot = slot,
                label = Text.Translate("weapons." .. id),
                chosen = lobby.loadout[slot] == id,
            }
        end
    end

    return weapons
end

--- Gets what each loadout slot shows: the weapon it holds.
---@return table slots
local function getSlots()
    local slots = {}
    for _, slot in ipairs(SLOTS) do
        slots[slot] = { text = Text.Translate("weapons." .. lobby.loadout[slot]) }
    end

    return slots
end

--- Gets the purchases, each affordable while the example's cash covers it.
---@return table[] purchases
local function getPurchases()
    local purchases = {}
    for index, purchase in ipairs(PURCHASES) do
        purchases[index] = {
            id = purchase.id,
            tab = purchase.tab,
            label = Text.Translate(("purchases.%s.label"):format(purchase.id)),
            description = Text.Translate(("purchases.%s.description"):format(purchase.id)),
            price = purchase.price,
            sale = purchase.sale == true,
            effects = purchase.effects or false,
            affordable = purchase.price <= lobby.cash,
            buyMax = purchase.max and Text.Translate("buyMax", {
                price = formatCash(purchase.price * purchase.max),
            }) or false,
        }
    end

    return purchases
end

--- Gets a mode's tab on the nominate page, from 1.
---@param mode string
---@return integer tab
local function getModeTab(mode)
    for index, id in ipairs(MODES) do
        if id == mode then return index end
    end

    return 1
end

--- Gets the nominate page's tabs: the game's label of each mode.
---@return table[] tabs
local function getModeTabs()
    local tabs = {}
    for index, mode in ipairs(MODES) do
        tabs[index] = Text.GetGameText(MODE_TABS[mode])
    end

    return tabs
end

--- Gets a nominated mission's mode.
---@param id string
---@return string mode
local function getMissionMode(id)
    for _, mission in ipairs(MISSIONS) do
        if mission.id == id then return mission.mode end
    end

    return MODES[1]
end

--- Gets the missions you can nominate. Their tooltip is the page's footer, as the
--- game's: no mode nominated yet, or the mission nominated.
---@return table[] missions
local function getMissions()
    local tooltip = Text.Translate("noNomination")
    if lobby.mission then
        tooltip = Text.Translate("nominatedFooter", {
            mission = Text.Translate(("missions.%s"):format(lobby.mission)),
        })
    end

    local missions = {}
    for index, mission in ipairs(MISSIONS) do
        missions[index] = {
            id = mission.id,
            title = Text.Translate(("missions.%s"):format(mission.id)),
            image = MODE_IMAGES[mission.mode],
            tab = getModeTab(mission.mode),
            chosen = mission.id == lobby.mission,
            enabled = mission.id ~= lobby.mission,
            tooltip = tooltip,
        }
    end

    return missions
end

--- Gets the invites you got that you haven't answered.
---@return table[] invites
local function getInvites()
    local invites = {}
    for _, id in ipairs(INVITES) do
        if not lobby.answered[id] then
            invites[#invites + 1] = {
                id = id,
                title = Text.Translate(("invites.%s.title"):format(id)),
                text = Text.Translate(("invites.%s.text"):format(id)),
                profile = true,
            }
        end
    end

    return invites
end

--- Gets the players you can invite, with a tick on those you invited.
---@return table[] invitees
local function getInvitees()
    local invitees = {}
    for index, invitee in ipairs(INVITEES) do
        invitees[index] = {
            id = invitee.id,
            tab = invitee.tab,
            name = Text.Translate("invitees." .. invitee.id),
            rank = not lobby.invited[invitee.id] and tostring(invitee.rank) or false,
            icon = lobby.invited[invitee.id] and READY_ICON or RANK_ICON,
        }
    end

    return invitees
end

--- Shows what the side pages' rows show after something changed on them.
local function refreshPages()
    NativeLobby.SetHorses(getHorses())
    NativeLobby.SetItems(getItems())
    NativeLobby.SetWeapons(getWeapons())
    NativeLobby.SetPurchases(getPurchases())
    NativeLobby.SetMissions(getMissions())
    NativeLobby.SetInvites(getInvites())
    NativeLobby.SetInvitees(getInvitees())
    for slot, keys in pairs(getSlots()) do
        NativeLobby.GetSlot(slot):Update(keys)
    end

    NativeLobby.GetRow("invites"):SetBadge(#getInvites() > 0)
    NativeLobby.SetFooter(Text.Translate("cash", { cash = formatCash(lobby.cash) }))
end

--- Gets the stepper rows of the options, each shown and on its first value.
---@return table options By option key.
local function getOptionRows()
    local options = {}
    for _, key in ipairs(OPTIONS) do
        options[key] = { visible = true, values = getOptionValues(key), index = 1 }
    end

    return options
end

--- Gets the texts of the position stepper.
---@return string[] positions
local function getPositionTexts()
    local positions = {}
    for index, key in ipairs(POSITIONS) do
        positions[index] = Text.Translate("positions." .. key)
    end

    return positions
end

--- Gets the teams, each with its label.
---@return table[] teams
local function getTeamRows()
    local teams = {}
    for index, key in ipairs(TEAMS) do
        teams[index] = { id = key, label = Text.Translate("teams." .. key) }
    end

    return teams
end

--- Gets the outfits, the first one with the ready icon.
---@return table[] outfits
local function getOutfitRows()
    local outfits = {}
    for index, key in ipairs(OUTFITS) do
        outfits[index] = {
            id = key,
            label = Text.Translate("outfits." .. key),
            icon = index == 1 and READY_ICON or false,
        }
    end

    return outfits
end

--- Gets which of the lobby's rows show, with the texts and icons they carry.
---@return table rows
local function getRowDefinitions()
    return {
        teams = { visible = true },
        position = { visible = true, values = getPositionTexts() },
        options = { visible = true },
        outfits = { visible = true },
        backfill = { visible = true, label = Text.Translate("matchmaking.on") },
        inventory = { visible = true },
        stable = { visible = true },
        loadout = { visible = true },
        purchases = { visible = true },
        nominate = {
            visible = true,
            icon = NOMINATE_ICON,
            tooltip = Text.Translate("nominateTooltip"),
        },
        invitePlayers = { visible = true },
        invites = { visible = true, badge = #getInvites() > 0 },
    }
end

--- Gets the tabs and texts of the lobby's pages.
---@return table pages
local function getPageDefinitions()
    return {
        stable = { tabs = { Text.Translate("tabs.myHorses"), Text.Translate("tabs.loaned") } },
        purchases = {
            tabs = { Text.Translate("tabs.ammo"), Text.Translate("tabs.provisions") },
        },
        missions = { tabs = getModeTabs() },
        invitePlayers = {
            tabs = {
                Text.Translate("tabs.friends"),
                Text.Translate("tabs.recent"),
                Text.Translate("tabs.crew"),
            },
            prompt = { text = Text.Translate("invitePrompt") },
            info = Text.Translate("noInvitees"),
        },
    }
end

--- Gets the lobby's definition: its texts, rows, steppers, teams, players and
--- outfits.
---@param exitAlert string "solo" or "posseLeader".
---@return table definition
local function getDefinition(exitAlert)
    return {
        title = Text.Translate("title"),
        subtitle = Text.Translate("subtitle"),
        description = Text.Translate("description"),
        playerCount = Text.Translate("playerCount"),
        photo = PHOTO,
        nominateTip = Text.Translate("nominateTip"),
        shownTeam = findPlayer("you").team,
        exitAlert = exitAlert,
        rows = getRowDefinitions(),
        pages = getPageDefinitions(),
        slots = getSlots(),
        timers = {
            teamsLock = { enabled = true, time = Format.Timer(Config.teamsLockSeconds) },
        },
        prompts = {
            joinTeam = { visible = false },
            showStable = { visible = true },
        },
        options = getOptionRows(),
        teams = getTeamRows(),
        players = getPlayerRows(),
        outfits = getOutfitRows(),
        footer = Text.Translate("cash", { cash = formatCash(lobby.cash) }),
        horses = getHorses(),
        items = getItems(),
        weapons = getWeapons(),
        purchases = getPurchases(),
        missions = getMissions(),
        invites = getInvites(),
        invitees = getInvitees(),
    }
end

NativeLobby.AddEventHandler("ready", function()
    local you = findPlayer("you")
    you.ready = not you.ready
    refresh()
    checkEveryoneReady()
end)

NativeLobby.AddEventHandler("joinTeam", function(event)
    local you = findPlayer("you")
    local team = event.team and event.team.id
    if team == nil or team == you.team or lobby.teamsLocked then return end

    if countTeam(team) >= Config.teamSize then
        say(Text.Translate("teamFull"))
        return
    end

    you.team = team
    refresh()
end)

NativeLobby.AddEventHandler("team", function()
    refresh()
end)

NativeLobby.AddEventHandler("position", function(event)
    say(Text.Translate("option", { option = "position", value = tostring(event.value) }))
end)

NativeLobby.AddEventHandler("option", function(event)
    say(Text.Translate("option", { option = event.option.id, value = tostring(event.value) }))
end)

NativeLobby.AddEventHandler("select", function(event)
    -- Happens when you picked an outfit: the tick moves to it
    if event.outfit then
        lobby.outfit = event.outfit.id
        for _, key in ipairs(OUTFITS) do
            NativeLobby.GetOutfit(key):SetIcon(key == lobby.outfit and READY_ICON or false)
        end

    -- Happens when you picked a player: their options fit them
    elseif event.player then
        local isYou = event.player.id == "you"
        NativeLobby.GetAction("kick"):SetEnabled(not isYou)
        NativeLobby.GetAction("addFriend"):SetVisible(not isYou)
        NativeLobby.GetAction("removeFriend"):SetVisible(false)
        NativeLobby.GetAction("mute"):SetLabel(Text.Translate(lobby.muted[event.player.id] and "unmute" or "mute"))

    -- Happens when you toggled matchmaking
    elseif event.row and event.row.id == "backfill" then
        lobby.matchmaking = not lobby.matchmaking
        NativeLobby.GetRow("backfill"):SetLabel(Text.Translate(lobby.matchmaking and "matchmaking.off" or "matchmaking.on"))

    -- Happens when you picked a horse: the check moves to it
    elseif event.horse then
        lobby.horse = event.horse.id
        refreshPages()

    -- Happens when you picked a starting inventory item: it costs its price while
    -- you keep it, so the one you leave gives its price back
    elseif event.item then
        local item = findItem(event.item.id)
        if item.id == lobby.item then return end

        local refund = findItem(lobby.item).price or 0
        if item.price and item.price > lobby.cash + refund then
            say(Text.Translate("tooPoor"))
            return
        end

        lobby.cash = lobby.cash + refund - (item.price or 0)
        lobby.item = item.id
        refreshPages()

    -- Happens when you picked a weapon for the slot shown: the slot holds it
    elseif event.weapon and event.slot then
        lobby.loadout[event.slot.id] = event.weapon.id
        refreshPages()

    -- Happens when you nominated a mission: the tick and the lobby's mission card
    -- follow
    elseif event.mission then
        lobby.mission = event.mission.id
        NativeLobby.Update({
            nominateTip = false,
            mission = {
                header = Text.Translate("nominated"),
                text = Text.Translate(("missions.%s"):format(lobby.mission)),
                image = MODE_IMAGES[getMissionMode(lobby.mission)],
            },
        })
        NativeLobby.GetRow("nominate"):SetIcon(READY_ICON)
        refreshPages()

    -- Happens when you accepted an invite
    elseif event.invite then
        lobby.answered[event.invite.id] = true
        say(Text.Translate("accepted", {
            invite = Text.Translate(("invites.%s.title"):format(event.invite.id)),
        }))
        refreshPages()

    -- Happens when you invited a player: the tick shows it
    elseif event.invitee then
        lobby.invited[event.invitee.id] = true
        say(Text.Translate("invited", { player = Text.Translate("invitees." .. event.invitee.id) }))
        refreshPages()
    end
end)

NativeLobby.AddEventHandler("buy", function(event)
    local purchase
    for _, candidate in ipairs(PURCHASES) do
        if candidate.id == event.purchase.id then
            purchase = candidate
        end
    end

    if not purchase then return end

    local count = event.max and purchase.max or 1
    local cost = purchase.price * count
    if cost > lobby.cash then
        say(Text.Translate("tooPoor"))
        return
    end

    lobby.cash = lobby.cash - cost
    say(Text.Translate("bought", {
        count = count,
        purchase = Text.Translate(("purchases.%s.label"):format(purchase.id)),
        cost = formatCash(cost),
    }))
    refreshPages()
end)

NativeLobby.AddEventHandler("showStable", function()
    say(Text.Translate("showStable", { horse = Text.Translate("horses." .. lobby.horse) }))
end)

NativeLobby.AddEventHandler("inviteAll", function(event)
    for _, invitee in ipairs(INVITEES) do
        if event.index == nil or invitee.tab == event.index then
            lobby.invited[invitee.id] = true
        end
    end

    say(Text.Translate("invitedAll"))
    refreshPages()
end)

NativeLobby.AddEventHandler("delete", function(event)
    lobby.answered[event.invite.id] = true
    refreshPages()
end)

NativeLobby.AddEventHandler("profile", function(event)
    local name = event.invitee and Text.Translate("invitees." .. event.invitee.id) or Text.Translate(("invites.%s.title"):format(event.invite.id))
    say(Text.Translate("profile", { name = name }))
end)

NativeLobby.AddEventHandler("action", function(event)
    local player = event.player and findPlayer(event.player.id)
    if not player then return end

    if event.action.id == "mute" then
        lobby.muted[player.id] = not lobby.muted[player.id]
        NativeLobby.GetAction("mute"):SetLabel(Text.Translate(lobby.muted[player.id] and "unmute" or "mute"))
    end

    say(Text.Translate("action", { action = event.action.id, player = player.name }))
end)

NativeLobby.AddEventHandler("exit", function(event)
    say(Text.Translate(event.posse and "leftWithPosse" or "left"))
end)

NativeLobby.AddEventHandler("close", function()
    lobby = nil
end)

RegisterCommand("lobby", function(_, arguments)
    local option = arguments[1]
    if option ~= nil and option ~= "solo" and option ~= "posse" then
        say(Text.Translate("usage"))
        return
    end

    CreateThread(function()
        lobby = {
            players = createPlayers(),
            outfit = OUTFITS[1],
            muted = {},
            matchmaking = false,
            countingDown = false,
            cash = Config.startingCash,
            horse = HORSES[1].id,
            item = ITEMS[1].id,
            loadout = {},
            mission = nil,
            teamsLocked = false,
            answered = {},
            invited = {},
        }
        for _, slot in ipairs(SLOTS) do
            lobby.loadout[slot] = WEAPONS[slot][1]
        end

        local current = lobby
        local ok, reason = NativeLobby.Open(getDefinition(option == "posse" and "posseLeader" or "solo"))
        if not ok then
            lobby = nil
            say(("The lobby didn't open: %s"):format(tostring(reason)))
            return
        end

        refresh()
        CreateThread(function()
            runTeamsLock(current)
        end)
        readySamplePlayers(current)
    end)
end, false)
