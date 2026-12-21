-- The game's regions: each region's type and volumes, as the game's region files
-- have them. area is the region's volume, which names the place; town is the
-- built-up part of a town or settlement, which shows the bar on the way in. A
-- volume is one shape, or an aggregate of several. Written by
-- tools/gen_regions.lua from the game's files; don't edit it by hand

ExampleLocation.Regions = {
    REGION_BAY_CRAWDADWILLIES = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2163.78, -1851.421, 68.0427),
                    rotation = vector3(0.0, 0.0, -3.5131),
                    scale = vector3(148.8053, 131.2395, 100.0),
                },
            },
        },
    },
    REGION_BAY_MACOMBS_END = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(1904.51, -752.298, 48.39),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(160.0, 60.0, 130.0),
                },
            },
        },
    },
    REGION_BAY_MERKINSWALLER = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1909.36, -673.4501, 41.65),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(91.0, 50.0, 150.0),
                },
            },
        },
    },
    REGION_BAY_LAGRAS = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2095.261, -573.6667, 45.56),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(107.1553, 193.6965, 100.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(2139.261, -555.0687, 39.8254),
                    rotation = vector3(0.0, 0.0, -72.1012),
                    scale = vector3(174.9092, 172.1124, 100.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(1961.0, -527.0, 41.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2134.086, -603.816, 41.957),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(56.35, 68.701, 19.554),
                },
            },
        },
    },
    REGION_BAY_LAKAY = {
        type = "RT_CAMP",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2263.65, -789.809, 42.51),
                    rotation = vector3(0.0, 0.0, 15.0),
                    scale = vector3(134.0, 88.0, 100.0),
                },
            },
        },
    },
    REGION_BAY_SAINT_DENIS = {
        type = "RT_TOWN",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2400.0, -1150.0, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(225.0, 225.0, 50.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(2855.0, -1210.0, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(140.0, 300.0, 50.0),
                },
                {
                    shape = "box",
                    position = vector3(2550.0, -1350.0, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(650.0, 550.0, 100.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(2230.0, -1465.0, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 50.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(2600.0, -880.0, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(275.0, 330.2243, 50.0),
                },
            },
        },
        town = {
            aggregate = true,
            shapes = {
                {
                    shape = "box",
                    position = vector3(2530.0, -1480.0, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(525.0, 200.0, 100.0),
                },
                {
                    shape = "box",
                    position = vector3(2817.5, -1432.5, 75.0),
                    rotation = vector3(0.0, 0.0, 50.0),
                    scale = vector3(260.0, 150.0, 100.0),
                },
                {
                    shape = "box",
                    position = vector3(2885.0, -1232.5, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 300.0, 100.0),
                },
                {
                    shape = "box",
                    position = vector3(2855.0, -1120.0, 75.0),
                    rotation = vector3(0.0, 0.0, 45.0),
                    scale = vector3(200.0, 100.0, 100.0),
                },
                {
                    shape = "box",
                    position = vector3(2565.0, -1200.0, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(650.0, 375.0, 100.0),
                },
                {
                    shape = "box",
                    position = vector3(2570.0, -1065.0, 75.0),
                    rotation = vector3(0.0, 0.0, 14.0),
                    scale = vector3(350.0, 250.0, 100.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(2240.0, -1460.0, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(90.0, 90.0, 50.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(2402.5, -1005.0, 75.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(20.0, 20.0, 50.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(2785.0, -962.5, 75.0),
                    rotation = vector3(0.0, 0.0, -52.0),
                    scale = vector3(120.0, 100.0, 50.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(2670.0, -922.5, 75.0),
                    rotation = vector3(0.0, 0.0, -52.0),
                    scale = vector3(40.0, 80.0, 50.0),
                },
            },
        },
    },
    REGION_BAY_ORANGE_PLANTATION = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2011.927, -840.7989, 44.706),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(123.8985, 78.281, 100.0),
                },
            },
        },
    },
    REGION_BAY_SERIAL_KILLER = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1706.719, -1005.62, 50.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 80.0),
                },
            },
        },
    },
    REGION_BAY_SERENDIPITY = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(3326.89, -1280.15, 59.7),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 175.0, 100.0),
                },
            },
        },
    },
    REGION_BAY_SHADYBELLE = {
        type = "RT_HIDEOUT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1821.484, -1850.688, 48.16),
                    rotation = vector3(0.0, 0.0, 74.7545),
                    scale = vector3(150.0, 197.2152, 100.0),
                },
            },
        },
    },
    REGION_BAY_SILTWATERSTRAND = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1572.14, -723.404, 44.706),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(52.286, 48.38, 100.016),
                },
            },
        },
    },
    REGION_BGV_APPLESEEDTIMBER = {
        type = "RT_EVENT_AREA",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1404.843, -229.877, 105.22),
                    rotation = vector3(0.0, 0.0, 38.4943),
                    scale = vector3(200.0, 282.3253, 140.0),
                },
            },
        },
    },
    REGION_BGV_BERYLS_DREAM = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2318.238, 89.5908, 221.0669),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 150.0, 144.0),
                },
            },
        },
    },
    REGION_BGV_BLACKBONEFOREST_TRAPPER = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2839.798, 140.074, 189.043),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.1, 35.795),
                },
            },
        },
    },
    REGION_BGV_DAKOTARIVER_TRAPPER = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-983.681, -538.277, 103.301),
                    rotation = vector3(0.0, 0.0, 17.285),
                    scale = vector3(72.037, 78.417, 45.141),
                },
            },
        },
    },
    REGION_BGV_OLD_MAN_JONES = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1251.219, -607.1848, 100.6911),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(51.749, 51.234, 13.37),
                },
            },
        },
    },
    REGION_BGV_FORTRIGGS = {
        type = "RT_EVENT_AREA",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1589.607, -906.7536, 91.3),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(75.0, 75.0, 100.0),
                },
            },
        },
    },
    REGION_BGV_HANGINGDOG = {
        type = "RT_LANDMARK",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2180.468, 695.892, 129.0),
                    rotation = vector3(0.0, 0.0, -0.9566),
                    scale = vector3(200.1829, 200.0, 120.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(-2112.93, 477.087, 117.116),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_BGV_LONEMULESTEAD = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-880.121, -746.0304, 59.4197),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 150.0, 100.0),
                },
            },
        },
    },
    REGION_BGV_MISSING_HUSBAND = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1699.357, -85.888, 73.613),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 140.0),
                },
            },
        },
    },
    REGION_BGV_MONTO_REST = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1543.658, -486.1558, 105.22),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(60.0, 60.0, 100.0),
                },
            },
        },
    },
    REGION_BGV_OWANJILA_DAM = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(-2316.099, -475.8758, 146.8795),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(41.0, 69.0, 110.77),
                },
            },
        },
    },
    REGION_BGV_PAINTEDSKY = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-629.346, -37.063, 90.537),
                    rotation = vector3(0.0, 0.0029, 0.6683),
                    scale = vector3(135.0, 95.0, 100.0),
                },
            },
        },
    },
    REGION_BGV_PRONGHORN = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2561.435, 413.978, 149.41),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(243.0, 287.0, 100.0),
                },
            },
        },
        town = {
            aggregate = true,
            shapes = {
                {
                    shape = "box",
                    position = vector3(-2550.651, 406.305, 116.31),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(87.13, 170.44, 140.77),
                },
                {
                    shape = "cylinder",
                    position = vector3(-2567.167, 440.252, 154.846),
                    rotation = vector3(0.0, 0.0, 20.0),
                    scale = vector3(46.0, 68.46, 40.215),
                },
                {
                    shape = "cylinder",
                    position = vector3(-2567.396, 382.842, 154.846),
                    rotation = vector3(0.0, 0.0, -6.0),
                    scale = vector3(44.0, 67.46, 40.215),
                },
            },
        },
    },
    REGION_BGV_RIGGS_STATION = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1099.149, -582.482, 59.4197),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(50.0, 50.0, 100.0),
                },
            },
        },
    },
    REGION_BGV_SHACK = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2451.61, 834.044, 129.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 184.0),
                },
            },
        },
    },
    REGION_BGV_SHEPHERDS_RISE = {
        type = "RT_LANDMARK",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1580.391, 272.2566, 111.3903),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 150.0, 184.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(-1575.49, 446.458, 103.707),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(119.0, 145.0, 184.0),
                },
            },
        },
    },
    REGION_BGV_STRAWBERRY = {
        type = "RT_TOWN",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(-1794.551, -425.096, 166.31),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(284.13, 368.44, 140.77),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1809.28, -396.9163, 153.0447),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(84.876, 71.0223, 31.9962),
                },
            },
        },
    },
    REGION_BGV_VALLEY_VIEW = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1888.013, 277.2156, 93.25),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(54.0, 62.0, 140.0),
                },
            },
        },
    },
    REGION_BGV_WALLACE_STATION = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(-1281.06, 435.439, 94.577),
                    rotation = vector3(0.0, 0.0, 59.5472),
                    scale = vector3(244.5048, 149.7704, 227.0),
                },
            },
        },
    },
    REGION_BGV_WATSONSCABIN = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1818.515, 654.691, 130.414),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(110.0, 105.0, 140.0),
                },
            },
        },
    },
    REGION_GRZ_WINTERMINING_TOWN = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1899.144, 1334.239, 199.1326),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(175.5393, 153.4156, 258.9826),
                },
            },
        },
    },
    REGION_BLU_CANEBREAK_MANOR = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2495.141, -421.01, 56.684),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(80.0, 80.0, 100.0),
                },
            },
        },
    },
    REGION_BLU_COPPERHEAD = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2886.004, -215.7354, 48.5641),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(165.0, 165.0, 140.0),
                },
            },
        },
    },
    REGION_BLU_SISIKA = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(3267.312, -619.652, 80.27),
                    rotation = vector3(0.0, 0.0, 24.0),
                    scale = vector3(279.0, 400.0, 91.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(3367.795, -661.609, 45.222),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(74.5245, 72.9304, 25.1965),
                },
            },
        },
    },
    REGION_BLU_TRAVELLING_SALESMAN = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2522.768, -155.069, 44.02),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_CHO_ARMADILLO = {
        type = "RT_TOWN",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-3665.01, -2595.081, 1.616),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(300.0, 300.0, 175.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-3669.577, -2598.333, 1.616),
                    rotation = vector3(0.0, 0.0, -28.0),
                    scale = vector3(100.0, 79.0, 175.0),
                },
            },
        },
    },
    REGION_CHO_COOTS_CHAPEL = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-3318.138, -2852.63, 1.616),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(50.0, 50.0, 175.0),
                },
            },
        },
    },
    REGION_CHO_DON_JULIO_HOUSE = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-3400.956, -3305.218, -0.8488),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(50.0, 50.0, 70.0),
                },
            },
        },
    },
    REGION_CHO_RIDGEWOOD_FARM = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-4803.637, -2711.51, -13.6744),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(200.0, 200.0, 70.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-4803.637, -2711.51, -13.674),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(73.0, 65.0, 70.0),
                },
            },
        },
    },
    REGION_CHO_RILEYS_CHARGE = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-3840.434, -3170.201, -13.6744),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 70.0),
                },
            },
        },
    },
    REGION_CHO_TWIN_ROCKS = {
        type = "RT_HIDEOUT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-3962.021, -2137.957, -5.9562),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(140.0, 140.0, 100.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-3962.021, -2137.957, -5.9562),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(65.0, 65.0, 100.0),
                },
            },
        },
    },
    REGION_CHO_TRAPPER = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-4730.243, -2939.088, -30.1029),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_CHO_TRAVELLING_SALESMAN = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-4007.711, -2352.125, -9.069),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 80.0, 40.0),
                },
            },
        },
    },
    REGION_CML_BACCHUSBRIDGE = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(504.5377, 1755.045, 200.9545),
                    rotation = vector3(-0.0065, 0.0109, -31.5436),
                    scale = vector3(120.989, 46.8182, 143.3428),
                },
            },
        },
    },
    REGION_CML_DINO_LADY = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(211.7075, 990.9421, 189.7),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(55.0, 55.0, 75.0),
                },
            },
        },
    },
    REGION_ROA_DOVERHILL = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2513.61, 2287.928, 155.15),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 40.0),
                },
            },
        },
    },
    REGION_CML_OLDFORTWALLACE = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(363.51, 1476.598, 172.958),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 140.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(343.926, 1493.122, 180.458),
                    rotation = vector3(0.0, 0.0, 41.0),
                    scale = vector3(40.0, 40.0, 47.595),
                },
            },
        },
    },
    REGION_CML_SIXPOINTCABIN = {
        type = "RT_HIDEOUT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-35.85, 1230.82, 175.19),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(160.0, 160.0, 140.0),
                },
            },
        },
    },
    REGION_GAP_GAPTOOTH_BREACH = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-6003.9, -3209.021, 0.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(72.0, 97.0, 100.0),
                },
            },
        },
    },
    REGION_GAP_TUMBLEWEED = {
        type = "RT_TOWN",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-5527.01, -2962.081, 0.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 125.0, 100.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-5527.01, -2962.081, 0.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 125.0, 100.0),
                },
            },
        },
    },
    REGION_GAP_RATHSKELLER_FORK = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-5201.661, -2134.268, -13.674),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(116.361, 111.159, 70.0),
                },
            },
        },
    },
    REGION_GRT_BEECHERS = {
        type = "RT_LANDMARK",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1647.176, -1402.617, 90.3328),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(225.0, 200.0, 140.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(-1859.829, -1332.492, 97.368),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(-1620.0, -1385.0, 85.0),
                    rotation = vector3(0.0, 0.0, 150.0),
                    scale = vector3(185.0, 95.0, 100.0),
                },
            },
        },
    },
    REGION_GRT_BLACKWATER = {
        type = "RT_TOWN",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(-807.2634, -1278.656, 53.7908),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(400.0, 500.0, 185.0),
                },
            },
        },
        town = {
            aggregate = true,
            shapes = {
                {
                    shape = "box",
                    position = vector3(-805.8625, -1281.741, 58.8742),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(170.4534, 311.339, 53.4354),
                },
                {
                    shape = "box",
                    position = vector3(-909.315, -1297.697, 58.874),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(117.387, 227.599, 53.435),
                },
                {
                    shape = "cylinder",
                    position = vector3(-955.44, -1202.482, 79.5677),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(102.5511, 74.0729, 41.422),
                },
            },
        },
    },
    REGION_GRT_QUAKERS_COVE = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1196.185, -1913.553, 42.0923),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(200.0, 200.0, 184.0),
                },
            },
        },
    },
    REGION_GRZ_ADLERRANCH = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-558.6, 2684.5, 324.5),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(175.0, 150.0, 140.0),
                },
            },
        },
        town = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-555.8214, 2680.346, 324.5),
                    rotation = vector3(0.0, 0.0, -39.1818),
                    scale = vector3(58.7684, 42.0033, 11.2735),
                },
            },
        },
    },
    REGION_GRZ_DEAD_RIVAL = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-127.963, 1515.282, 137.604),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_GRZ_CALUMETRAVINE = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(712.836, 2319.527, 333.498),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(130.499, 213.164, 183.733),
                },
            },
        },
    },
    REGION_GRE_CIVIL_WAR_BRIDE = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1987.132, 1198.588, 185.1318),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 40.0),
                },
            },
        },
    },
    REGION_GRZ_CHEZPORTER = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-410.9122, 1693.823, 260.093),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(133.1305, 194.3043, 100.0),
                },
            },
        },
    },
    REGION_GRZ_COHUTTA = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(529.94, 2975.42, 417.05),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(72.3, 68.0, 100.0),
                },
            },
        },
    },
    REGION_GRZ_COLTER = {
        type = "RT_CAMP",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1336.415, 2442.417, 307.4014),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(165.0, 165.0, 100.0),
                },
            },
        },
        town = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1336.415, 2442.417, 307.4014),
                    rotation = vector3(0.0, 3.9686, 32.6867),
                    scale = vector3(68.6209, 45.669, 16.2211),
                },
            },
        },
    },
    REGION_GRZ_COTORRA_SPRINGS = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(190.9939, 1885.635, 205.0),
                    rotation = vector3(0.0, 0.0, -21.0),
                    scale = vector3(74.0, 100.0, 8.0),
                },
            },
        },
    },
    REGION_GRZ_FROZEN_EXPLORER = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2109.491, 1845.349, 265.262),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 60.0),
                },
            },
        },
    },
    REGION_GRZ_GUNFIGHT = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1587.787, 2193.727, 323.3805),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(50.0, 50.0, 30.0),
                },
            },
        },
    },
    REGION_GRZ_MILLESANI_CLAIM = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1406.517, 1112.753, 205.3304),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 150.0, 184.0),
                },
            },
        },
    },
    REGION_GRZ_MOUNTAIN_MAN = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1997.143, 2129.272, 307.401),
                    rotation = vector3(0.0, 0.0, 51.0),
                    scale = vector3(105.0, 70.0, 50.0),
                },
            },
        },
    },
    REGION_GRZ_MOUNT_HAGEN_PEAK = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1608.494, 1298.808, 370.0),
                    rotation = vector3(0.0, 0.0, -50.0),
                    scale = vector3(27.0, 30.0, 8.5),
                },
            },
        },
    },
    REGION_GRZ_STARVING_CHILDREN = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-693.0029, 1039.95, 152.2079),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 40.0),
                },
            },
        },
    },
    REGION_GRZ_THELOFT = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1923.098, 1970.394, 262.189),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(125.0, 125.0, 100.0),
                },
            },
        },
    },
    REGION_GRE_VETERAN = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1718.453, 1510.398, 146.6),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(60.1605, 53.0474, 46.6486),
                },
            },
        },
    },
    REGION_GRZ_TEMPEST_RIM = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-487.234, 2105.625, 414.8123),
                    rotation = vector3(0.0, 0.0, 40.0),
                    scale = vector3(199.3, 111.0, 180.0),
                },
            },
        },
    },
    REGION_GRZ_WAPITI = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(463.51, 2183.439, 266.907),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(130.0, 130.0, 140.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(474.314, 2206.099, 229.131),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(82.0, 69.0, 140.0),
                },
            },
        },
    },
    REGION_GRZ_TRAVELLING_SALESMAN = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1387.506, 1317.969, 163.969),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_GUA_AGUASDULCES = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1484.051, -7123.385, 65.0),
                    rotation = vector3(0.0, 0.0, -17.0),
                    scale = vector3(122.25, 106.75, 140.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1481.344, -7120.288, 65.0),
                    rotation = vector3(0.0, 0.0, 27.0),
                    scale = vector3(61.25, 63.75, 140.0),
                },
            },
        },
    },
    REGION_GUA_CAMP = {
        type = "RT_CAMP",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1425.754, -7318.058, 80.2134),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(50.0, 50.0, 116.0),
                },
            },
        },
    },
    REGION_GUA_CINCOTORRES = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1009.287, -6748.676, 65.07),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 140.0),
                },
            },
        },
    },
    REGION_GUA_LACAPILLA = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(1160.148, -7264.151, 71.662),
                    rotation = vector3(0.0, 0.0, -124.691),
                    scale = vector3(100.552, 24.965, 100.0),
                },
            },
        },
    },
    REGION_GUA_MANICATO = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(1310.712, -6876.942, 65.07),
                    rotation = vector3(0.0, 0.0, -33.0),
                    scale = vector3(39.0, 95.0, 140.0),
                },
            },
        },
    },
    REGION_HEN_MACFARLANES_RANCH = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2395.0, -2410.0, 35.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 120.0, 50.0),
                },
            },
        },
    },
    REGION_HEN_THIEVES_LANDING = {
        type = "RT_TOWN",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1387.396, -2321.625, 126.23),
                    rotation = vector3(0.0, 0.0, 25.0),
                    scale = vector3(197.0, 258.0, 140.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1410.874, -2263.906, 126.23),
                    rotation = vector3(0.0, 0.0, -9.0),
                    scale = vector3(65.0, 103.0, 140.0),
                },
            },
        },
    },
    REGION_HEN_TRAVELLING_SALESMAN = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1649.094, -2650.483, 63.499),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_HEN_HARRIET = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2182.08, -2134.76, 62.82),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_HRT_ABANDONED_MILL = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(723.828, -447.906, 48.403),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(50.0, 50.0, 70.0),
                },
            },
        },
    },
    REGION_ROA_ABERDEENPIGFARM = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1814.683, -43.9248, 42.0654),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(233.8421, 208.1155, 150.0),
                },
            },
        },
    },
    REGION_HRT_CARMODYDELL = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(795.12, 895.16, 119.78),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(120.0, 120.0, 140.0),
                },
            },
        },
    },
    REGION_HRT_CORNWALLKEROSENE = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(534.489, 622.33, 120.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(250.0, 240.0, 120.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(533.1948, 634.7332, 111.7214),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(125.8112, 137.9227, 20.3902),
                },
            },
        },
    },
    REGION_HRT_CROP_FARM = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1116.906, 442.022, 77.166),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(129.2861, 121.154, 150.0),
                },
            },
        },
    },
    REGION_HRT_CUMBERLANDFALLS = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1040.395, 427.6541, 54.5319),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(75.0, 75.0, 164.0),
                },
            },
        },
    },
    REGION_HRT_DOWNSRANCH = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-821.4, 361.82, 95.5),
                    rotation = vector3(0.0, 0.0, 19.775),
                    scale = vector3(195.31, 138.49, 44.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-834.0826, 345.0585, 95.5),
                    rotation = vector3(0.0, 0.0, -0.107),
                    scale = vector3(87.2863, 61.9267, 45.7025),
                },
            },
        },
    },
    REGION_HRT_EMERALDRANCH = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1401.95, 318.89, 113.75),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(185.0, 185.0, 140.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(1554.485, 465.094, 113.75),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(85.0, 85.0, 140.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(1246.785, 170.357, 87.12),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1394.946, 324.877, 85.456),
                    rotation = vector3(0.0, 0.0, 38.0),
                    scale = vector3(86.23, 71.135, 33.89),
                },
            },
        },
    },
    REGION_HRT_GRANGERS_HOGGERY = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-62.522, -398.947, -7.604),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(75.0, 75.0, 140.0),
                },
            },
        },
    },
    REGION_HRT_HORSESHOEOVERLOOK = {
        type = "RT_LANDMARK",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-128.322, -27.5129, 96.8134),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(225.0, 225.0, 140.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(-380.148, -19.541, 42.09),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_HRT_LARNEDSOD = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(895.032, 255.553, 127.077),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(120.0, 115.0, 130.0),
                },
            },
        },
    },
    REGION_HRT_LOONY_CULT = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1463.315, 810.9211, 99.8119),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(50.0, 50.0, 93.0),
                },
            },
        },
    },
    REGION_HRT_LUCKYSCABIN = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-621.502, 526.69, 104.789),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 46.0, 124.0),
                },
            },
        },
    },
    REGION_HRT_SWANSONS_STATION = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-337.0264, -358.9087, 88.0646),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(94.2006, 77.5637, 227.0),
                },
            },
        },
    },
    REGION_HRT_VALENTINE = {
        type = "RT_TOWN",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-304.6968, 704.2748, 127.02),
                    rotation = vector3(0.0, 0.0, -21.5756),
                    scale = vector3(300.0547, 356.9604, 160.0),
                },
            },
        },
        town = {
            aggregate = true,
            shapes = {
                {
                    shape = "box",
                    position = vector3(-277.84, 774.103, 125.054),
                    rotation = vector3(0.0, 0.0, 100.858),
                    scale = vector3(410.248, 214.127, 78.072),
                },
                {
                    shape = "cylinder",
                    position = vector3(-394.596, 715.809, 104.789),
                    rotation = vector3(0.0, 0.0, -4.0),
                    scale = vector3(57.0, 108.0, 124.0),
                },
            },
        },
    },
    REGION_RIO_BENEDICT_POINT = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-5220.2, -3472.4, -20.6),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 125.0, 70.0),
                },
            },
        },
    },
    REGION_RIO_FORT_MERCER = {
        type = "RT_HIDEOUT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-4212.5, -3455.0, 35.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(210.0, 210.0, 45.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-4212.5, -3455.0, 35.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 45.0),
                },
            },
        },
    },
    REGION_RIO_PLAIN_VIEW = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-4724.649, -3741.695, -13.674),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(65.0, 61.0, 70.0),
                },
            },
        },
    },
    REGION_RIO_TRAVELLING_SALESMAN = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-4928.229, -3883.531, -0.072),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_ROA_ANNESBURG = {
        type = "RT_TOWN",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(2897.29, 1251.485, 81.2698),
                    rotation = vector3(0.0, 0.0, -0.6632),
                    scale = vector3(352.344, 552.0, 188.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2927.727, 1365.506, 51.5934),
                    rotation = vector3(0.0, 0.0, -29.0466),
                    scale = vector3(145.5361, 145.708, 53.1317),
                },
            },
        },
    },
    REGION_ROA_BEAVERHOLLOW = {
        type = "RT_HIDEOUT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2332.68, 1432.812, 108.745),
                    rotation = vector3(0.0, 0.0, 37.772),
                    scale = vector3(147.069, 226.653, 139.24),
                },
            },
        },
    },
    REGION_ROA_BEECHERS_C = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1752.654, 475.122, 113.4),
                    rotation = vector3(0.0, 0.0, 66.0),
                    scale = vector3(40.0, 67.0, 40.0),
                },
            },
        },
    },
    REGION_ROA_BLACK_BALSAM_RISE = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2772.115, 1715.207, 149.735),
                    rotation = vector3(0.0, 0.0, -0.6283),
                    scale = vector3(200.0, 140.0, 140.0),
                },
            },
        },
    },
    REGION_ROA_BRANDYWINE_DROP = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(2680.706, 2024.222, 140.0497),
                    rotation = vector3(0.0, 0.0, -46.0),
                    scale = vector3(148.344, 149.0, 188.0),
                },
            },
        },
    },
    REGION_ROA_BUTCHERCREEK = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2560.39, 733.2, 79.8),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(185.0, 228.0364, 150.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2589.74, 779.1789, 95.0249),
                    rotation = vector3(0.0, 0.6066, 159.3172),
                    scale = vector3(55.6677, 67.1144, 22.8664),
                },
            },
        },
    },
    REGION_ROA_HAPPY_FAMILY = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1887.617, 304.135, 95.0282),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 40.0),
                },
            },
        },
    },
    REGION_ROA_ISOLATIONIST = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(3022.584, 1765.907, 82.7944),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 40.0),
                },
            },
        },
    },
    REGION_ROA_MACLEANSHOUSE = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2286.184, -80.14, 59.058),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 150.0, 145.0),
                },
            },
        },
    },
    REGION_ROA_MOSSY_FLATS = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2389.171, 281.4333, 59.058),
                    rotation = vector3(0.0, 0.0, -0.384),
                    scale = vector3(150.0, 109.0, 175.0),
                },
            },
        },
    },
    REGION_ROA_ROANOKE_VALLEY = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2539.255, 1897.668, 111.8001),
                    rotation = vector3(0.0, 0.0, -0.6283),
                    scale = vector3(100.0, 100.0, 140.0),
                },
            },
        },
    },
    REGION_ROA_ROCKYSEVEN = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2956.558, 2180.127, 214.972),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(158.981, 174.9167, 140.0),
                },
            },
        },
    },
    REGION_ROA_TRAPPER = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2073.401, 1003.673, 117.788),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 85.0, 40.0),
                },
            },
        },
    },
    REGION_ROA_OLD_MAN_JONES = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2627.164, 1327.605, 117.788),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(51.769, 51.394, 7.442),
                },
            },
        },
    },
    REGION_ROA_VANHORNMANSION = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2807.554, 282.8922, 48.05),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(93.5725, 106.117, 70.0),
                },
            },
        },
    },
    REGION_ROA_VANHORNPOST = {
        type = "RT_TOWN",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2967.531, 641.183, 58.05),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(182.0, 273.0, 160.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2981.541, 517.986, 58.05),
                    rotation = vector3(0.0, -1.033, -44.665),
                    scale = vector3(103.161, 119.192, 27.445),
                },
            },
        },
    },
    REGION_SCM_BRAITHWAITEMANOR = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "box",
                    position = vector3(1017.711, -1797.68, 50.38),
                    rotation = vector3(0.0, 0.0, 0.8304),
                    scale = vector3(300.0593, 707.2303, 145.0),
                },
                {
                    shape = "box",
                    position = vector3(1251.666, -1833.607, 50.38),
                    rotation = vector3(0.0, 0.0, 0.8304),
                    scale = vector3(187.3581, 432.2019, 145.0),
                },
            },
        },
        town = {
            aggregate = true,
            shapes = {
                {
                    shape = "box",
                    position = vector3(1118.44, -1929.96, 60.6816),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(503.7139, 242.7196, 38.9428),
                },
                {
                    shape = "cylinder",
                    position = vector3(875.228, -1914.403, 44.9137),
                    rotation = vector3(0.0, 0.0, -3.8796),
                    scale = vector3(58.0072, 59.8199, 42.8962),
                },
                {
                    shape = "box",
                    position = vector3(1211.347, -1752.262, 60.6816),
                    rotation = vector3(0.0, 0.0, -0.3328),
                    scale = vector3(83.9511, 138.9626, 38.9428),
                },
                {
                    shape = "cylinder",
                    position = vector3(905.6187, -1799.341, 44.9137),
                    rotation = vector3(0.0, 0.0, 25.8896),
                    scale = vector3(58.0072, 37.0093, 42.8962),
                },
                {
                    shape = "cylinder",
                    position = vector3(839.2577, -1453.806, 44.9137),
                    rotation = vector3(0.0, 0.0, 87.6815),
                    scale = vector3(95.919, 170.7732, 42.8962),
                },
                {
                    shape = "cylinder",
                    position = vector3(1115.395, -1525.623, 44.9137),
                    rotation = vector3(0.0, 0.0, 31.3359),
                    scale = vector3(39.1015, 87.344, 42.8962),
                },
                {
                    shape = "box",
                    position = vector3(1165.905, -1602.237, 60.6816),
                    rotation = vector3(0.0, 0.0, -35.1525),
                    scale = vector3(89.0917, 71.4564, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(1051.565, -1457.012, 60.6816),
                    rotation = vector3(0.0, 0.0, -146.6021),
                    scale = vector3(85.0356, 66.3204, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(1263.983, -1687.46, 60.6816),
                    rotation = vector3(0.0, 0.0, -42.7243),
                    scale = vector3(89.0917, 71.4564, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(1291.578, -1790.749, 60.6816),
                    rotation = vector3(0.0, 0.0, 12.0),
                    scale = vector3(102.33, 71.166, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(1050.28, -1713.798, 60.6816),
                    rotation = vector3(0.0, 0.0, -0.3328),
                    scale = vector3(291.5422, 199.7922, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(1283.039, -1732.083, 60.6816),
                    rotation = vector3(0.0, 0.0, 13.6724),
                    scale = vector3(89.0917, 66.456, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(1239.49, -1656.35, 60.6816),
                    rotation = vector3(0.0, 0.0, 1.9005),
                    scale = vector3(89.0917, 71.4564, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(1014.356, -1364.01, 60.6816),
                    rotation = vector3(0.0, 0.0, -1.5947),
                    scale = vector3(35.6914, 71.7311, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(871.9549, -1582.566, 60.6816),
                    rotation = vector3(0.0, 0.0, 41.5926),
                    scale = vector3(90.7194, 222.1905, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(1018.228, -1582.386, 60.6816),
                    rotation = vector3(0.0, 0.0, 91.2491),
                    scale = vector3(102.5437, 276.341, 38.9428),
                },
                {
                    shape = "box",
                    position = vector3(983.6659, -1457.265, 60.6816),
                    rotation = vector3(0.0, 0.0, -1.4558),
                    scale = vector3(175.4791, 158.1519, 38.9428),
                },
                {
                    shape = "cylinder",
                    position = vector3(1223.278, -1631.824, 44.9137),
                    rotation = vector3(0.0, 0.0, 6.25),
                    scale = vector3(58.0072, 37.0093, 42.8962),
                },
                {
                    shape = "cylinder",
                    position = vector3(1038.417, -2041.748, 44.9137),
                    rotation = vector3(0.0, 0.0, -3.8796),
                    scale = vector3(87.7287, 52.5711, 38.739),
                },
                {
                    shape = "cylinder",
                    position = vector3(1107.553, -2053.285, 44.9137),
                    rotation = vector3(0.0, 0.0, 142.329),
                    scale = vector3(87.7287, 54.7164, 38.739),
                },
                {
                    shape = "box",
                    position = vector3(1230.195, -2047.582, 60.6816),
                    rotation = vector3(0.0, 0.0, 10.4121),
                    scale = vector3(116.3155, 22.3644, 34.7857),
                },
            },
        },
    },
    REGION_SCM_BULGERGLADE = {
        type = "RT_LANDMARK",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1480.471, -1775.113, 56.278),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(64.635, 66.376, 129.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(1572.349, -1708.204, 54.0),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_SCM_CALIGAHALL = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1785.616, -1383.884, 59.45),
                    rotation = vector3(0.0, 0.0, 0.8304),
                    scale = vector3(226.3752, 255.532, 120.0),
                },
                {
                    shape = "box",
                    position = vector3(1764.28, -1321.94, 48.39),
                    rotation = vector3(0.0, 0.0, 0.4004),
                    scale = vector3(380.0, 280.0, 130.0),
                },
            },
        },
        town = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1837.247, -1536.188, 67.5017),
                    rotation = vector3(0.0, 0.0, 25.8895),
                    scale = vector3(158.3941, 58.881, 32.9171),
                },
                {
                    shape = "cylinder",
                    position = vector3(1715.398, -1435.14, 67.5017),
                    rotation = vector3(0.0, 0.0, 19.7946),
                    scale = vector3(137.7692, 197.445, 32.9171),
                },
                {
                    shape = "cylinder",
                    position = vector3(1611.188, -1288.079, 67.5017),
                    rotation = vector3(0.0, 0.0, 121.516),
                    scale = vector3(69.0293, 43.439, 32.9171),
                },
                {
                    shape = "cylinder",
                    position = vector3(1632.174, -1342.765, 67.5017),
                    rotation = vector3(0.0, 0.0, 2.5155),
                    scale = vector3(77.7642, 107.526, 32.9171),
                },
                {
                    shape = "cylinder",
                    position = vector3(1942.057, -1447.636, 67.5017),
                    rotation = vector3(0.0, 0.0, 54.9511),
                    scale = vector3(138.7537, 69.6632, 32.9171),
                },
                {
                    shape = "cylinder",
                    position = vector3(1984.11, -1307.159, 67.5017),
                    rotation = vector3(0.0, 0.0, 73.502),
                    scale = vector3(93.754, 69.6632, 32.9171),
                },
                {
                    shape = "cylinder",
                    position = vector3(1999.895, -1247.554, 67.5017),
                    rotation = vector3(0.0, 0.0, -163.3201),
                    scale = vector3(49.9553, 69.6632, 32.9171),
                },
                {
                    shape = "cylinder",
                    position = vector3(1828.693, -1359.309, 67.5017),
                    rotation = vector3(0.0, 0.0, -70.4383),
                    scale = vector3(142.4395, 105.2167, 32.9171),
                },
                {
                    shape = "cylinder",
                    position = vector3(1891.623, -1241.891, 67.5017),
                    rotation = vector3(0.0, 0.0, -109.6547),
                    scale = vector3(142.4395, 83.5202, 32.9171),
                },
            },
        },
    },
    REGION_SCM_CATFISHJACKSONS = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1320.783, -2281.905, 48.417),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(130.0, 130.0, 140.0),
                },
            },
        },
    },
    REGION_SCM_CLEMENSCOVE = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(705.232, -853.066, 48.403),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 150.0, 70.565),
                },
            },
        },
    },
    REGION_SCM_CLEMENSPOINT = {
        type = "RT_CAMP",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(689.495, -1228.077, 87.027),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(175.0, 218.397, 70.565),
                },
            },
        },
    },
    REGION_SCM_COMPSONS_STEAD = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1290.922, -399.405, 61.799),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(75.0, 75.0, 115.0),
                },
            },
        },
    },
    REGION_SCM_DAIRY_FARM = {
        type = "RT_LANDMARK",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1421.831, -876.8515, 44.706),
                    rotation = vector3(0.0, 0.0, -30.4652),
                    scale = vector3(149.5857, 168.8344, 100.0),
                },
                {
                    shape = "box",
                    position = vector3(1514.513, -658.1271, 44.706),
                    rotation = vector3(0.0, 0.0, -48.0),
                    scale = vector3(75.0, 300.0, 200.0),
                },
                {
                    shape = "box",
                    position = vector3(1461.828, -646.0024, 44.706),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(115.0, 300.0, 200.0),
                },
                {
                    shape = "box",
                    position = vector3(1540.381, -1043.756, 44.706),
                    rotation = vector3(0.0, 0.0, 40.),
                    scale = vector3(150.0, 250.0, 200.0),
                },
            },
        },
    },
    REGION_SCM_HORSE_SHOP = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1174.266, -230.888, 111.949),
                    rotation = vector3(0.0, 0.0, 20.354),
                    scale = vector3(205.459, 181.583, 130.0),
                },
            },
        },
    },
    REGION_SCM_LONNIESSHACK = {
        type = "RT_HOMESTEAD",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1618.957, -357.9, 75.855),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(150.0, 150.0, 150.0),
                },
            },
        },
    },
    REGION_SCM_LOVE_TRIANGLE = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1157.444, -980.759, 87.027),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 110.0),
                },
            },
        },
    },
    REGION_SCM_RADLEYS_PASTURE = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1087.871, -1301.301, 72.899),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 40.0),
                },
            },
        },
    },
    REGION_SCM_RHODES = {
        type = "RT_TOWN",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1348.111, -1291.801, 82.624),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(220.0, 261.0, 140.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(1414.465, -1619.99, 55.071),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 40.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(1427.805, -1599.995, 80.4001),
                    rotation = vector3(0.0, 0.0, -25.0),
                    scale = vector3(80.0, 80.0, 80.0),
                },
            },
        },
        town = {
            aggregate = true,
            shapes = {
                {
                    shape = "box",
                    position = vector3(1359.639, -1179.606, 76.8336),
                    rotation = vector3(0.0, 0.0, -50.207),
                    scale = vector3(84.106, 192.987, 63.3936),
                },
                {
                    shape = "cylinder",
                    position = vector3(1334.055, -1306.291, 87.0268),
                    rotation = vector3(0.0, 0.0, -25.0),
                    scale = vector3(168.0, 93.0, 26.5648),
                },
            },
        },
    },
    REGION_SCM_SLAVE_PEN = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(1392.026, -2084.13, 56.278),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(40.0, 40.0, 40.0),
                },
            },
        },
    },
    REGION_TAL_AURORA_BASIN = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2568.273, -1382.366, 126.23),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(50.0, 50.0, 50.0),
                },
            },
        },
    },
    REGION_TAL_DEAD_SETTLER = {
        type = "RT_SHACK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2056.148, -1905.632, 143.6377),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(50.0, 50.0, 50.0),
                },
            },
        },
    },
    REGION_TAL_COCHINAY = {
        type = "RT_LANDMARK",
        area = {
            aggregate = true,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2460.756, -1007.691, 176.992),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(30.0, 30.0, 6.0),
                },
                {
                    shape = "cylinder",
                    position = vector3(-2417.039, -978.067, 183.6598),
                    rotation = vector3(-0.0223, 0.0, 0.0),
                    scale = vector3(107.861, 118.94, 137.9),
                },
                {
                    shape = "box",
                    position = vector3(-2406.085, -899.162, 177.58),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(233.753, 297.271, 168.29),
                },
            },
        },
    },
    REGION_TAL_MANZANITAPOST = {
        type = "RT_SETTLEMENT",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1968.68, -1622.77, 126.23),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(125.0, 150.0, 140.0),
                },
            },
        },
        town = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1974.5, -1610.1, 127.2),
                    rotation = vector3(0.0, 0.0, 11.3),
                    scale = vector3(52.7, 79.3, 18.6),
                },
            },
        },
    },
    REGION_TAL_PACIFICUNIONRR = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-1698.269, -2086.957, 71.453),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 140.0),
                },
            },
        },
    },
    REGION_TAL_TANNERSREACH = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "box",
                    position = vector3(-2379.62, -1595.61, 154.07),
                    rotation = vector3(0.0, 0.0, 26.1),
                    scale = vector3(90.0, 60.0, 50.0),
                },
            },
        },
    },
    REGION_TAL_TRAPPER = {
        type = "RT_LANDMARK",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(-2255.094, -1916.785, 112.878),
                    rotation = vector3(0.0, 0.0, 0.0),
                    scale = vector3(100.0, 100.0, 40.0),
                },
            },
        },
    },
    REGION_CENTRALUNIONRR = {
        type = "RT_EVENT_AREA",
        area = {
            aggregate = false,
            shapes = {
                {
                    shape = "cylinder",
                    position = vector3(2185.991, 666.069, 94.008),
                    rotation = vector3(0.0, 0.0, 11.073),
                    scale = vector3(171.745, 270.0, 150.0),
                },
            },
        },
    },
}
