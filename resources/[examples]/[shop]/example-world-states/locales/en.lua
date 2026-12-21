-- The world states menus' texts in English, the language every other file
-- falls back to. The world states' own names and the map pieces' notes are
-- data and stay English

return {
    main = {
        place = {
            label = "Place",
            description = "By the town or district each world state is in",
        },
        type = {
            label = "Type",
            description = "By kind: map pieces of the online world, towns, volumes and more",
        },
        script = {
            label = "Script",
            description = "By the game scripts that change them, online and story apart",
        },
        online = {
            label = "Online Scripts",
            description = "The online scripts, from script_mp_rel_tty, that change the world",
        },
        story = {
            label = "Story Scripts",
            description = "Story mode's scripts, from script_rel, that change the world",
        },
        teleport = "Teleport",
        on = "On",
        off = "Off",
        disable = "Disable",
        enable = "Enable",
        open = "Open",
        selectToApplyIt = "Select to apply it",
        applied = "Applied",
        tooltip = "Switch to use its defaults, for everyone",
        active = "Active",
        switch = {
            label = "Switch",
            confirm = "Switch to {mode}?",
            confirmTooltip = "Every world state goes to its defaults",
        },
        rightText = "Waiting",
        description = "Waiting for the server to send the world states",
        rightText2 = "Applying",
        description2 = "The world matches every world state",
        listBy = {
            label = "List By",
            tooltip = "Only you see it",
            select = "Change",
        },
        leftAlone = "Left Alone",
        setHereOverThe = "Set here, over the world states",
        leftToTheWorld = "Left to the world states",
        worldstates = {
            title = "WORLD STATES",
            subtitle = "The Online World",
            everyWorldStateThe = "Every world state the online world has on, from every place. Switch makes these the defaults",
            storyModeSWorld = "Story mode's world and world states, from every place. Switch makes them start as a new game has them",
            storyModeSWorld2 = "Story mode's world and world states, from every place. Switch makes them start as Endless Summer has them, after the epilogue",
        },
        search = {
            label = "Search",
            description = "Finds world states by name, place, kind, game flag or script",
            tooltip = "Typed on the game's keyboard",
            searchWorldStates = {
                title = "Search World States",
                description = "Part of a name, place, kind, game flag, script or map piece",
            },
        },
        pieces = {
            label = "Map Pieces",
            description = "Every map piece, door, interior set and more the game has, one row each: find them, see them and set them over the world states",
            tooltip = "By kind and place, or near you",
        },
        clashes = {
            label = "Clashes",
            description = "World states that change the same thing in different ways; the later one in the table wins",
            tooltip = "Counts changed world states only",
        },
        inspector = {
            label = "Inspector",
            description = "Shows what the world states did near you that you can't see: volumes, speed zones, path blockers, model hides, guard zones and changes, and the state of every element",
        },
        unlock = {
            label = "Unlock Buildings",
            description = "Opens the closed buildings as the game opens them, for everyone: lockdowns, shops, the doctors and more. Only buildings there now open",
            allOpen = "All Open",
            tooltip = "Reset All closes them again",
            select = "Unlock",
        },
        reset = {
            label = "Reset All",
            tooltip = "Asks first, then resets it for everyone",
            confirm = "Reset Every World State?",
            confirmTooltip = "Resets it for everyone",
            reset = {
                label = "Reset",
            },
        },
        status = {
            label = "Status",
        },
        worldstatesGroup = {
            group = "Group",
        },
        worldstatesScripts = {
            title = "SCRIPTS",
        },
        worldstatesSearch = {
            title = "SEARCH",
            subtitle = "Every World State",
            name = "world states and map pieces",
        },
        moreResults = {
            tooltip = "Try a longer search",
        },
        entryFilter = {
            name = "world states",
            changed = "Changed",
        },
        worldstatesDefaults = {
            subtitle = "Online Defaults",
        },
        worldstatesStory = {
            subtitle = "Story Start",
        },
        worldstatesOptions = {
            apply = "Apply",
        },
        worldstatesClashes = {
            title = "CLASHES",
            subtitle = "Later Ones Win",
        },
        none = {
            label = "No Clashes",
            description = "No world state changed from the default changes something another one changes",
            tooltip = "Changes can bring one about",
            description2 = "No pieces here",
            tooltip2 = "Try another place",
        },
        worldstatesInspector = {
            title = "INSPECTOR",
            subtitle = "Only You See It",
        },
        allLayers = {
            label = "All Layers",
            description = "Shows or hides every layer at once; hiding them also turns the element states off",
            hide = "Hide",
            show = "Show",
        },
        elementStates = {
            label = "Element States",
            tooltip = "Green is on, red is off and gray can't be told",
        },
        worldstatesPieces = {
            title = "MAP PIECES",
            subtitle = "Every Piece of the World",
        },
        nearby = {
            label = "Nearby",
        },
        worldStates = { one = "{count} world state", other = "{count} world states" },
        scripts = { one = "{count} script", other = "{count} scripts" },
        theWorldStatesIn = "The world states in {place}",
        set = "{set} Set",
        closed = "{closed} Closed",
        worldStates2 = { one = "{count} World State", other = "{count} World States" },
        theOnesIn = "The ones in {place}",
        theWorldStatesChanges = "The world states {name} changes",
        scripts2 = { one = "{count} Script", other = "{count} Scripts" },
        more = "{count} More",
        onlyTheFirstMatches = "Only the first {count} matches show",
        overrides = "Overrides {entry}",
        withinMOfYou = "Within {distance} of you",
        everyPieceWithinM = "Every piece within {distance} of you, nearest first",
        theNearest = "The nearest {count}",
        pieces2 = { one = "{count} Piece", other = "{count} Pieces" },
        piecesToOf = "Pieces {first} to {last} of {count}",
        withinM = "Within {distance}",
        page = "{place}, Page {page}",
        everySecond = "Updates every second",
        needsPermission = "Needs the {permission} permission",
        modes = {
            online = {
                list = "Online Defaults",
                subtitle = "The Online World",
                asItHasIt = "As the online world has it",
                reset = "Puts every world state back to how the online world has it, for everyone",
            },
            story = {
                list = "Story Start",
                subtitle = "The Story's Start",
                asItHasIt = "As the story's start has it",
                reset = "Puts every world state back to how the story's start has it, for everyone",
            },
            endless = {
                list = "Endless Summer",
                subtitle = "Endless Summer",
                asItHasIt = "As Endless Summer has it",
                reset = "Puts every world state back to how Endless Summer has it, for everyone",
            },
        },
        list = {
            separator = ", ",
            last = "{first} and {last}",
        },
        kinds = {
            ipls = {
                one = "{count} map piece",
                other = "{count} map pieces",
            },
            navmeshes = {
                one = "{count} navmesh swap",
                other = "{count} navmesh swaps",
            },
            entitySets = {
                one = "{count} interior set",
                other = "{count} interior sets",
            },
            interiorSets = {
                one = "{count} interior set",
                other = "{count} interior sets",
            },
            vegModifiers = {
                one = "{count} vegetation change",
                other = "{count} vegetation changes",
            },
            scenarioGroups = {
                one = "{count} scenario group",
                other = "{count} scenario groups",
            },
            ambientZones = {
                one = "{count} sound zone",
                other = "{count} sound zones",
            },
            ambientZoneLists = {
                one = "{count} sound zone list",
                other = "{count} sound zone lists",
            },
            staticEmitters = {
                one = "{count} sound emitter",
                other = "{count} sound emitters",
            },
            cullboxes = {
                one = "{count} cull box",
                other = "{count} cull boxes",
            },
            proxyLights = {
                one = "{count} interior light",
                other = "{count} interior lights",
            },
            minimapProps = {
                one = "{count} map icon",
                other = "{count} map icons",
            },
            doors = {
                one = "{count} door",
                other = "{count} doors",
            },
            navmeshBlockers = {
                one = "{count} path blocker",
                other = "{count} path blockers",
            },
            navmeshVolumes = {
                one = "{count} path blocking volume",
                other = "{count} path blocking volumes",
            },
            scenarioBlockers = {
                one = "{count} scenario blocker",
                other = "{count} scenario blockers",
            },
            volumes = {
                one = "{count} volume",
                other = "{count} volumes",
            },
            guardZones = {
                one = "{count} guard zone",
                other = "{count} guard zones",
            },
            speedZones = {
                one = "{count} road speed zone",
                other = "{count} road speed zones",
            },
            modelHides = {
                one = "{count} model hide",
                other = "{count} model hides",
            },
            world = {
                one = "{count} world setting",
                other = "{count} world settings",
            },
            natives = {
                one = "{count} script call",
                other = "{count} script calls",
            },
        },
        summary = {
            option = "{option} changes {changes}",
            optionNothing = "{option} changes nothing",
            toggleBoth = "When on, it changes {on}; when off, {off}",
            toggle = "When on, it changes {on}; when off, it puts those back as the game had them",
            toggleOff = "When on, it changes nothing; when off, {off}",
            toggleNothing = "It changes nothing",
        },
        details = {
            kindIn = "{kind} in {place}",
            worldState = "World state",
            options = "{options} options, with {flags} game flags between them",
            flags = "Game flags: {flags}",
            partOfStory = "Part of story mode, with no flag of its own",
            partOfOnline = "Part of the online world, with no flag of its own",
            more = "{count} more",
            changedBy = "Changed by {scripts}",
            canClashWith = "Can clash with {entries}",
            separator = ". ",
        },
        changed = "Changed from the default",
        hidden = "Hidden, as it changes nothing seen",
        overriddenBy = "~COLOR_RED~Overridden by {entry}",
        gameCallsLeft = {
            one = "{count} game call left to make",
            other = "{count} game calls left to make",
        },
        range = "{first} to {last}",
        clashDescription = "Changes {count} of the things {loser} changes, in another way, and wins as it comes later. Reset puts {reset} back to its default",
        prompts = {
            summary = "Summary",
            details = "Details",
        },
        noneCount = "None",
        piecesCount = { one = "{count} piece", other = "{count} pieces" },
    },
    pieces = {
        ipls = {
            label = "Map Pieces",
            description = "Every map piece the game has, loaded or removed",
        },
        doors = {
            label = "Doors",
            description = "Every door the game has, unlocked or locked",
        },
        entitySets = {
            label = "Interior Sets",
            description = "The sets inside the interiors: furniture, dressing and the state of a room",
        },
        navmeshes = {
            label = "Navmesh Swaps",
            description = "The swaps of where people and horses can walk",
        },
        vegModifiers = {
            label = "Vegetation Changes",
            description = "The changes to grass, bushes and trees",
        },
        scenarioGroups = {
            label = "Scenario Groups",
            description = "The groups of scenarios people play out",
        },
        proxyLights = {
            label = "Interior Lights",
            description = "The lights of interiors seen from outside",
        },
        sounds = {
            label = "Sounds",
            description = "The sound zones, sound zone lists and sound emitters",
        },
        cullboxes = {
            label = "Cull Boxes",
            description = "The boxes that hide parts of the map",
        },
        leftAlone = "Left Alone",
        free = "Free",
        locked = "Locked",
        lockedBreakable = "Locked, Breakable",
        unlocked = "Unlocked",
        notLoadedHere = "Not loaded here",
        now = "Now {state}",
        andMore = "{entries} and {count} more",
        changedBy = "Changed by {entries}",
        values = {
            loaded = "Loaded",
            removed = "Removed",
            unlocked = "Unlocked",
            locked = "Locked",
            on = "On",
            off = "Off",
        },
        nouns = {
            ipls = "Map piece",
            doors = "Door",
            entitySets = "Interior set",
            interiorSets = "Interior set",
            navmeshes = "Navmesh swap",
            vegModifiers = "Vegetation change",
            scenarioGroups = "Scenario group",
            proxyLights = "Interior light",
            ambientZones = "Sound zone",
            ambientZoneLists = "Sound zone list",
            staticEmitters = "Sound emitter",
            cullboxes = "Cull box",
        },
        unnamed = {
            ipls = "Unnamed Map Piece {hash}",
            doors = "Unnamed Door {hash}",
            entitySets = "Unnamed Interior Set {hash}",
            interiorSets = "Unnamed Interior Set {hash}",
            navmeshes = "Unnamed Navmesh Swap {hash}",
            vegModifiers = "Unnamed Vegetation Change {hash}",
            scenarioGroups = "Unnamed Scenario Group {hash}",
            proxyLights = "Unnamed Interior Light {hash}",
            ambientZones = "Unnamed Sound Zone {hash}",
            ambientZoneLists = "Unnamed Sound Zone List {hash}",
            staticEmitters = "Unnamed Sound Emitter {hash}",
            cullboxes = "Unnamed Cull Box {hash}",
        },
        nounHash = "{noun} {hash}",
        note = "{what}: {note}",
        at = "At {x}, {y}, {z}",
        separator = ", ",
        sentenceSeparator = ". ",
    },
    inspector = {
        volumes = {
            label = "Volume Outlines",
            description = "Outlines the volumes near you: red keeps ambient people out, yellow blocks players and blue only marks a zone",
        },
        volumeList = {
            label = "Inside List",
            description = "Lists the volumes, speed zones, guard zones, model hides and blockers you stand in at the top of the screen",
        },
        speedZones = {
            label = "Speed Zones",
            description = "Outlines the road speed zones near you in purple, with their arguments",
        },
        blockers = {
            label = "Path Blockers",
            description = "Outlines the path and scenario blockers near you in orange, which keep people and scenarios out",
        },
        modelHides = {
            label = "Model Hides",
            description = "Outlines the model hides near you in white, which hide a map model within a radius",
        },
        guardZones = {
            label = "Guard Zones",
            description = "Marks the guard zones near you in green, with the volumes they use",
        },
        changed = {
            label = "Changed World States",
            description = "Labels the world states near you changed from their defaults in cyan, with their value, over what they change",
        },
        none = {
            label = "None",
            description = "Labels no element states",
        },
        changes = {
            label = "Changes",
            description = "Labels the elements near you this resource changed, with how the game has them now",
        },
        disabled = {
            label = "Disabled",
            description = "Labels the elements near you that are off, unloaded or locked",
        },
        enabled = {
            label = "Enabled",
            description = "Labels the elements near you that are on, loaded or unlocked",
        },
        all = {
            label = "All",
            description = "Labels every element near you: map pieces, doors, entity sets, navmeshes, zones and more",
        },
    },
    categories = {
        online = {
            label = "Online World",
            description = "The map pieces, doors and props the online world sets up for everyone",
        },
        story = {
            label = "Story World",
            description = "The map pieces, doors and props story mode sets up before any mission",
        },
        lockdowns = {
            label = "Lockdowns",
            description = "Town buildings boarded up or with their doors locked",
        },
        doors = {
            label = "Doors",
            description = "Jail cells and fort gates, locked, unlocked or held open",
        },
        towns = {
            label = "Towns",
            description = "Shops, banks, mansions and town dressing",
        },
        volumes = {
            label = "Volumes",
            description = "The zones the location scripts mark out: shops, prompts, ambient restrictions and guard zones",
        },
        homesteads = {
            label = "Homesteads",
            description = "Beecher's Hope and other homes, as they are built or left behind",
        },
        hideouts = {
            label = "Hideouts",
            description = "The gang hideouts of the online world",
        },
        camps = {
            label = "Camps & Events",
            description = "Mission camps, event areas and the scenes strangers leave behind",
        },
        treasure = {
            label = "Treasure Maps",
            description = "The spots treasure maps lead to, by location",
        },
        shows = {
            label = "Shows",
            description = "The theater and magic lantern shows",
        },
        boats = {
            label = "Boats & Docks",
            description = "Boats on the map and the Saint Denis docks",
        },
        other = {
            label = "Other",
            description = "Lighting, Guarma and the rest",
        },
        scripts = {
            label = "Script Changes",
            description = "What other story and online scripts change that no world state script does; each leaves the world alone while off",
        },
    },
    places = {
        everywhere = "Everywhere",
    },

    -- What the server answers a change it refuses
    server = {
        invalid = "That value doesn't fit this world state",
    },
}
