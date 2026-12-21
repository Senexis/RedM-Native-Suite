-- The game's towns, districts and states as the map's script knows them, by the
-- zone hashes the map's events carry. A town has the game's own card (its title,
-- district, description and picture) and its name for the footer; a district has
-- its name and its state's

local Enum <const> = NativeLib.Enum

-- The eleven towns the game's map script has cards for
local Towns = Enum.New({
    "ANNESBURG",
    "ARMADILLO",
    "BLACKWATER",
    "EMERALD",
    "LAGRAS",
    "RHODES",
    "STDENIS",
    "STRAWBERRY",
    "TUMBLEWEED",
    "VALENTINE",
    "VANHORN",
})
NativeMap.Towns = Towns

-- The town's name, the text key its card title and the footer use
Towns:AddAttribute("Key", {
    ANNESBURG = "ANN",
    ARMADILLO = "AMD",
    BLACKWATER = "BLA",
    EMERALD = "EMR",
    LAGRAS = "LAG",
    RHODES = "RHO",
    STDENIS = "NBX",
    STRAWBERRY = "STR",
    TUMBLEWEED = "TBL",
    VALENTINE = "VAL",
    VANHORN = "VHT",
})

-- The district the town is in, the text key of its card's subtitle
Towns:AddAttribute("District", {
    ANNESBURG = "ROA",
    ARMADILLO = "CHO",
    BLACKWATER = "GRT",
    EMERALD = "HRT",
    LAGRAS = "BAY",
    RHODES = "SCM",
    STDENIS = "BAY",
    STRAWBERRY = "BGV",
    TUMBLEWEED = "GAP",
    VALENTINE = "HRT",
    VANHORN = "ROA",
})

-- The town's picture: a texture dictionary with one texture of the same name
Towns:AddAttribute("Picture", {
    ANNESBURG = "ZONE_ANNESBURG",
    ARMADILLO = "ZONE_ARMADILLO",
    BLACKWATER = "ZONE_BLACKWATER",
    EMERALD = "ZONE_EMERALD_RANCH",
    LAGRAS = "ZONE_LAGRAS",
    RHODES = "ZONE_RHODES",
    STDENIS = "ZONE_SAINT_DENIS",
    STRAWBERRY = "ZONE_STRAWBERRY",
    TUMBLEWEED = "ZONE_TUMBLEWEED",
    VALENTINE = "ZONE_VALENTINE",
    VANHORN = "ZONE_VAN_HORN_TRADING_POST",
})

-- The game's districts
local Districts = Enum.New({
    "BAYOUNWA",
    "BIGVALLEY",
    "BLUEWATERMARSH",
    "CUMBERLAND",
    "GREATPLAINS",
    "GRIZZLIESEAST",
    "GRIZZLIESWEST",
    "GUARMAD",
    "HEARTLANDS",
    "ROANOKE",
    "SCARLETTMEADOWS",
    "TALLTREES",
    "GAPTOOTHRIDGE",
    "RIOBRAVO",
    "CHOLLASPRINGS",
    "HENNIGANSSTEAD",
})
NativeMap.Districts = Districts

-- The district's name, as a text key
Districts:AddAttribute("Key", {
    BAYOUNWA = "BAY",
    BIGVALLEY = "BGV",
    BLUEWATERMARSH = "BLU",
    CUMBERLAND = "CML",
    GREATPLAINS = "GRT",
    GRIZZLIESEAST = "GRE",
    GRIZZLIESWEST = "GRW",
    GUARMAD = "GUA",
    HEARTLANDS = "HRT",
    ROANOKE = "ROA",
    SCARLETTMEADOWS = "SCM",
    TALLTREES = "TAL",
    GAPTOOTHRIDGE = "GAP",
    RIOBRAVO = "RIO",
    CHOLLASPRINGS = "CHO",
    HENNIGANSSTEAD = "HEN",
})

-- The name of the state the district is in, as a text key
Districts:AddAttribute("State", {
    BAYOUNWA = "LEMOYNE",
    BIGVALLEY = "WEST_ELIZ",
    BLUEWATERMARSH = "LEMOYNE",
    CUMBERLAND = "NEW_HANOV",
    GREATPLAINS = "WEST_ELIZ",
    GRIZZLIESEAST = "AMBARINO",
    GRIZZLIESWEST = "AMBARINO",
    GUARMAD = "GUARMA",
    HEARTLANDS = "NEW_HANOV",
    ROANOKE = "NEW_HANOV",
    SCARLETTMEADOWS = "LEMOYNE",
    TALLTREES = "WEST_ELIZ",
    GAPTOOTHRIDGE = "NEW_AUST",
    RIOBRAVO = "NEW_AUST",
    CHOLLASPRINGS = "NEW_AUST",
    HENNIGANSSTEAD = "NEW_AUST",
})
