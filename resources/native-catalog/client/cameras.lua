-- The counter's cameras on a weapon, as the game's counter shop picks them
-- (SHOP_CATALOG_GET_CAMERA_DATA_FOR_ITEM in shop_general). Each is an offset from
-- the book, a rotation and a field of view ({ x, y, z, rx, ry, rz, fov })
--
-- A weapon on its own gets its default. While it is customized, the camera follows
-- the focused attachment: by the item database slot the attachment fits, the item
-- database shop layout page the menu shows (`cameraPage`), and the weapon

local Util <const> = NativeLib.Util
local DataView <const> = NativeLib.DataView
local TagTypes <const> = NativeLib.Enums.TagTypes

local WeaponCameras = {}
NativeCatalog.WeaponCameras = WeaponCameras

local toSigned = Util.ToSigned
local isTrue = Util.IsTrue

-- The default cameras by weapon, and the one-handed and two-handed ones for the
-- rest
local KNIFE_CAMERA <const> = { 0.0733, -0.0235, 0.3337, -51.7011, 0.0, -6.7993, 44.0 }
local TWO_HANDED_CAMERA <const> = { -0.2511, -0.2469, 0.738, -53.3193, 0.0, -15.1085, 42.9575 }
local DEFAULTS <const> = {}
for _, entry in ipairs({
    { { "WEAPON_MELEE_KNIFE_TRADER", "WEAPON_MELEE_KNIFE" }, KNIFE_CAMERA },
    {
        {
            "WEAPON_PISTOL_MAUSER",
            "WEAPON_PISTOL_VOLCANIC",
            "WEAPON_REVOLVER_DOUBLEACTION",
            "WEAPON_REVOLVER_CATTLEMAN",
            "WEAPON_REVOLVER_LEMAT",
            "WEAPON_REVOLVER_SCHOFIELD",
        },
        { -0.038, -0.0561, 0.398, -51.8548, 0.0, -10.3125, 44.0 },
    },
    { { "WEAPON_PISTOL_SEMIAUTO" }, { -0.0112, 0.0191, 0.4142, -56.9333, 0.0, -17.672, 44.0 } },
    {
        {
            "WEAPON_SHOTGUN_DOUBLEBARREL_EXOTIC",
            "WEAPON_SHOTGUN_PUMP",
            "WEAPON_SHOTGUN_REPEATING",
            "WEAPON_SHOTGUN_SEMIAUTO",
        },
        { -0.3331, -0.3073, 0.8458, -53.3192, 0.0, -21.4863, 42.9575 },
    },
    { { "WEAPON_SHOTGUN_SAWEDOFF" }, { -0.1337, -0.1056, 0.4964, -51.0933, 0.0, -16.7141, 44.0 } },
    {
        { "WEAPON_SHOTGUN_DOUBLEBARREL" },
        { -0.3931, -0.3254, 0.902, -53.3192, 0.0, -25.0912, 42.9575 },
    },
    {
        {
            "WEAPON_REPEATER_HENRY",
            "WEAPON_REPEATER_WINCHESTER",
            "WEAPON_REPEATER_CARBINE",
            "WEAPON_REPEATER_EVANS",
        },
        { -0.3956, -0.3022, 0.8738, -52.6748, 0.0, -22.3677, 42.9575 },
    },
    {
        {
            "WEAPON_RIFLE_VARMINT",
            "WEAPON_SNIPERRIFLE_ROLLINGBLOCK",
            "WEAPON_SNIPERRIFLE_CARCANO",
            "WEAPON_RIFLE_SPRINGFIELD",
            "WEAPON_RIFLE_BOLTACTION",
        },
        { -0.4608, -0.3398, 0.9582, -53.3193, 0.0, -22.0317, 42.9575 },
    },
    {
        { "WEAPON_REVOLVER_NAVY", "WEAPON_REVOLVER_NAVY_CROSSOVER" },
        { -0.0419, -0.0555, 0.398, -53.4202, 0.0, -7.2158, 45.3652 },
    },
    { { "WEAPON_RIFLE_ELEPHANT" }, { -0.504, -0.375, 1.021, -55.107, 0.0, -22.995, 42.958 } },
    { { "WEAPON_BOW_IMPROVED" }, { -0.502, -0.446, 0.885, -38.462, 0.0, -19.869, 44.366 } },
}) do
    for _, name in ipairs(entry[1]) do
        DEFAULTS[toSigned(joaat(name))] = entry[2]
    end
end

-- The item database shop layout pages the game gives cameras of their own
-- Their names are not known, so a menu names its page by its item database key

-- The page that always shows the weapon's default camera
local WEAPON_PAGE <const> = toSigned(0xD5DA5DAB)

-- The grip pages
local GRIP_PAGES <const> = { [toSigned(0x1229A109)] = true, [toSigned(0x74EAE383)] = true }

-- The detail pages, where Zoom zooms in rather than out
local DETAIL_PAGES <const> = {
    [toSigned(0x44D1A0DD)] = true,
    [toSigned(0x50A4C20D)] = true,
}

-- The other pages and slots, by their hash
local H_0105818A <const> = toSigned(0x0105818A)
local H_0117CE34 <const> = toSigned(0x0117CE34)
local H_0FACF8DA <const> = toSigned(0x0FACF8DA)
local H_1142F1AB <const> = toSigned(0x1142F1AB)
local H_1783A2AF <const> = toSigned(0x1783A2AF)
local H_1855EFB6 <const> = toSigned(0x1855EFB6)
local H_1A4FCFE9 <const> = toSigned(0x1A4FCFE9)
local H_234CC183 <const> = toSigned(0x234CC183)
local H_3805B66E <const> = toSigned(0x3805B66E)
local H_3AD94B06 <const> = toSigned(0x3AD94B06)
local H_3D4CF7C7 <const> = toSigned(0x3D4CF7C7)
local H_45603FFC <const> = toSigned(0x45603FFC)
local H_465A466B <const> = toSigned(0x465A466B)
local H_509B8E3E <const> = toSigned(0x509B8E3E)
local H_5FD71269 <const> = toSigned(0x5FD71269)
local H_60F1B556 <const> = toSigned(0x60F1B556)
local H_63970B6B <const> = toSigned(0x63970B6B)
local H_6455934C <const> = toSigned(0x6455934C)
local H_719B0FA5 <const> = toSigned(0x719B0FA5)
local H_8B383633 <const> = toSigned(0x8B383633)
local H_8BBACBEC <const> = toSigned(0x8BBACBEC)
local H_9B106A9A <const> = toSigned(0x9B106A9A)
local H_BB6F75F4 <const> = toSigned(0xBB6F75F4)
local H_BF5FE844 <const> = toSigned(0xBF5FE844)
local H_C12DE162 <const> = toSigned(0xC12DE162)
local H_C2E995DB <const> = toSigned(0xC2E995DB)
local H_CCFF07AD <const> = toSigned(0xCCFF07AD)
local H_CE6B19ED <const> = toSigned(0xCE6B19ED)
local H_D0C86784 <const> = toSigned(0xD0C86784)
local H_E0EC0914 <const> = toSigned(0xE0EC0914)
local H_E3A9824B <const> = toSigned(0xE3A9824B)
local H_FC47FF5C <const> = toSigned(0xFC47FF5C)

-- The tags that make an attachment a wrap
local WRAP_TAGS <const> = {
    Util.ToUnsigned(`CI_TAG_WEAPON_WRAP_CLOTH`),
    Util.ToUnsigned(`CI_TAG_WEAPON_WRAP_LEATHER`),
}

-- The size of the item info the item database fills out: category, item type, a
-- hash, the model and the award, each in 8 bytes
local ITEM_INFO_SIZE <const> = 5 * 8

--- Gets the default camera on a weapon.
---@param weapon integer The weapon's hash.
---@return table camera { x, y, z, rx, ry, rz, fov }
function WeaponCameras.GetDefault(weapon)
    weapon = toSigned(weapon)
    local camera = DEFAULTS[weapon]
    if camera then return camera end
    return isTrue(IsWeaponTwoHanded(weapon)) and TWO_HANDED_CAMERA or KNIFE_CAMERA
end

--- Gets the first item database slot an attachment fits, as the game reads it.
---@param component integer The attachment's hash.
---@return integer slot The slot's hash; 0 when it fits none.
function WeaponCameras.GetSlot(component)
    if not component or component == 0 or not isTrue(ItemdatabaseIsKeyValid(component, 0)) then
        return 0
    end

    -- Read the attachment's item type from its item info
    local info = DataView.ArrayBuffer(ITEM_INFO_SIZE)
    local filled = Citizen.InvokeNative(0xFE90ABBCBFDC13B2, component, info:Buffer()) -- ITEMDATABASE_FILLOUT_ITEM_INFO
    if not isTrue(filled) then return 0 end

    local itemType = info:GetInt32(8)
    if not itemType or itemType == 0 then return 0 end

    local count = Citizen.InvokeNative(0x2970D1D6BFCF9B46, itemType, Citizen.ResultAsInteger()) or 0 -- _ITEMDATABASE_GET_FITS_SLOT_COUNT
    for index = 0, count - 1 do
        local found, slot = Citizen.InvokeNative(0x77210C146CED5261, itemType, index, Citizen.PointerValueInt(), Citizen.ReturnResultAnyway()) -- _ITEMDATABASE_GET_FITS_SLOT_INFO
        if isTrue(found) and slot and slot ~= 0 then return toSigned(slot) end
    end

    return 0
end

--- Checks whether an attachment is a wrap: COMPONENT_WRAP_NONE, or tagged as cloth
--- or leather.
---@param component integer The attachment's hash, 0 for none.
---@return boolean
local function isWrap(component)
    if component == `COMPONENT_WRAP_NONE` then return true end
    if component == 0 then return false end

    for _, tag in ipairs(WRAP_TAGS) do
        if isTrue(ItemdatabaseDoesItemHaveTag(component, tag, TagTypes.TAG_ITEM_PROPERTY)) then
            return true
        end
    end

    return false
end

--- Makes a table of cameras by weapon hash from one by weapon name.
---@param byName table<string, table> The cameras by weapon name, with `default`
--- for the other weapons.
---@return table cameras The cameras by weapon hash, with `default`.
local function newCameras(byName)
    local cameras = {}
    for name, camera in pairs(byName) do
        if name == "default" then
            cameras.default = camera
        else
            cameras[toSigned(joaat(name))] = camera
        end
    end

    return cameras
end

--- Picks the camera a weapon gets from a table of cameras by weapon.
---@param cameras table The cameras by weapon, with `default` for the other
--- weapons.
---@param weapon integer The weapon's hash.
---@param fallback table? The camera for a weapon the table does not list and has
--- no default for.
---@return table? camera
local function pickCamera(cameras, weapon, fallback)
    return cameras[weapon] or cameras.default or fallback
end

-- The cameras the game gives a weapon on one of the item database shop layout
-- pages or slots, by weapon; `default` is the camera of a weapon that is not
-- listed
local LONG_ARM_DETAIL_CAMERAS <const> = newCameras({
    WEAPON_SHOTGUN_SEMIAUTO = { -0.2268, 0.0456, 0.3738, -46.1825, 0.0, -38.6935, 42.9575 },
    WEAPON_SHOTGUN_DOUBLEBARREL = { -0.1251, 0.0598, 0.5431, -60.2598, 0.0, -34.5797, 42.9575 },
    WEAPON_SHOTGUN_SAWEDOFF = { -0.0254, 0.1526, 0.4641, -70.0751, 0.0, -36.4286, 44.0 },
    WEAPON_REPEATER_EVANS = { -0.0396, 0.0598, 0.2616, -42.2944, 0.0, -29.3871, 42.9575 },
    WEAPON_RIFLE_SPRINGFIELD = { -0.3344, 0.0724, 0.5429, -61.4271, 0.0, -32.173, 45.0 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = { -0.4482, 0.0848, 0.7717, -65.7315, 0.0, -35.3273, 42.9575 },
    WEAPON_SNIPERRIFLE_CARCANO = { -0.382, 0.1336, 0.6889, -69.6623, 0.0, -30.7054, 42.9575 },
})

local LONG_ARM_PAGE_8B383633_CAMERAS <const> = newCameras({
    WEAPON_REPEATER_CARBINE = { 0.2354, -0.0063, 0.5571, -63.0646, -6.354, 42.772, 38.0983 },
    WEAPON_REPEATER_HENRY = { 0.2347, -0.0357, 0.4062, -52.5792, -6.354, 23.169, 38.0983 },
    WEAPON_REPEATER_WINCHESTER = { 0.2881, 0.0208, 0.4312, -56.5144, -6.354, 37.426, 38.0983 },
    WEAPON_REPEATER_EVANS = { -0.1082, 0.1339, 0.3125, -47.0767, -6.354, -48.2522, 38.0983 },
    WEAPON_RIFLE_BOLTACTION = { 0.3231, -0.1543, 0.5137, -47.7076, -6.354, 42.772, 38.0983 },
    WEAPON_RIFLE_SPRINGFIELD = { 0.2518, -0.1568, 0.4674, -46.1832, -6.354, 37.426, 38.0983 },
    WEAPON_RIFLE_VARMINT = { 0.3671, -0.0839, 0.2381, -26.5615, -6.354, 46.337, 38.0983 },
    WEAPON_SNIPERRIFLE_CARCANO = { 0.1853, -0.231, 0.6336, -50.1236, -6.354, 37.426, 38.0983 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = {
        0.4533,
        -0.3291,
        0.5475,
        -39.9596,
        -6.354,
        46.337,
        38.0983,
    },
    default = { 0.3837, -0.0186, 0.2293, -21.8309, -6.354, 54.3358, 38.0983 },
})

local LONG_ARM_PAGE_1A4FCFE9_CAMERAS <const> = newCameras({
    WEAPON_REPEATER_CARBINE = { -0.34, 0.0591, 0.5348, -58.6063, 0.8547, -29.1491, 38.0995 },
    WEAPON_REPEATER_HENRY = { -0.4004, 0.0076, 0.6416, -58.5591, 0.8549, -35.0769, 38.0983 },
    WEAPON_REPEATER_EVANS = { -0.3738, 0.1337, 0.4094, -54.5928, 0.0, -46.0182, 42.96 },
    WEAPON_REPEATER_WINCHESTER = { -0.4211, 0.0114, 0.5005, -53.7457, -6.354, -40.2387, 38.0983 },
    WEAPON_RIFLE_BOLTACTION = { -0.4867, 0.0437, 0.5288, -54.469, 0.8549, -35.7865, 38.0983 },
    WEAPON_RIFLE_SPRINGFIELD = { -0.4578, 0.0694, 0.4797, -53.3028, 0.0, -44.596, 42.9575 },
    WEAPON_RIFLE_VARMINT = { -0.5236, -0.0119, 0.6531, -54.1086, 0.8549, -37.7257, 38.0983 },
    WEAPON_SHOTGUN_DOUBLEBARREL = { -0.4438, -0.0071, 0.7456, -58.4956, 0.8549, -35.162, 38.0985 },
    WEAPON_SHOTGUN_PUMP = { -0.3708, 0.0863, 0.4629, -56.7135, 0.8549, -39.1649, 41.8889 },
    WEAPON_SHOTGUN_SEMIAUTO = { -0.4007, 0.0483, 0.5177, -56.6093, 0.8549, -33.6628, 38.0983 },
    WEAPON_SHOTGUN_REPEATING = { -0.3708, 0.0802, 0.4544, -52.9482, 0.8549, -37.0306, 45.0 },
    WEAPON_SHOTGUN_SAWEDOFF = { -0.2662, 0.4686, 0.1418, -19.3525, 0.8549, -113.0737, 38.0983 },
    WEAPON_SNIPERRIFLE_CARCANO = { -0.5385, 0.0653, 0.4193, -51.2367, 0.8548, -28.9365, 38.0989 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = {
        -0.631,
        0.0072,
        0.6813,
        -54.4023,
        -6.354,
        -45.6426,
        38.0983,
    },
    WEAPON_RIFLE_ELEPHANT = { 0.0954, -0.2626, 0.6592, -52.2146, 0.0, 37.6975, 42.9575 },
    default = { 0.3837, -0.0186, 0.2293, -21.8309, -6.354, 54.3358, 38.0983 },
})

local LONG_ARM_PAGE_CE6B19ED_CAMERAS <const> = newCameras({
    WEAPON_REPEATER_CARBINE = { 0.0421, 0.2095, 0.2756, -64.1019, 0.8549, -45.1827, 38.0983 },
    WEAPON_REPEATER_HENRY = { -0.099, 0.06, 0.3759, -51.8877, 0.8549, -32.4437, 38.0983 },
    WEAPON_REPEATER_EVANS = { -0.0418, 0.2087, 0.2207, -60.7217, 0.8549, -39.7303, 38.0983 },
    WEAPON_REPEATER_WINCHESTER = { -0.4721, 0.3877, 0.1115, -17.7421, 0.8549, -108.0517, 38.0983 },
    WEAPON_RIFLE_BOLTACTION = { -0.2807, 0.1323, 0.3494, -52.8864, 0.8549, -44.6044, 38.0983 },
    WEAPON_RIFLE_SPRINGFIELD = { -0.0287, 0.2101, 0.2533, -68.6229, 0.0, -32.8033, 42.9575 },
    WEAPON_RIFLE_VARMINT = { -0.1419, 0.083, 0.4623, -60.907, 0.8549, -30.0441, 38.0983 },
    WEAPON_SHOTGUN_DOUBLEBARREL = { -0.1053, 0.4788, 0.1874, -27.1603, 0.8549, -120.5878, 38.0983 },
    WEAPON_SHOTGUN_PUMP = { -0.2527, 0.1443, 0.4537, -67.2756, 0.8549, -23.9115, 41.8889 },
    WEAPON_SHOTGUN_SEMIAUTO = { -0.0828, 0.1736, 0.279, -56.0557, 0.8549, -36.3639, 38.0983 },
    WEAPON_SHOTGUN_REPEATING = { -0.3833, 0.5084, 0.1965, -23.8808, 0.8549, -117.4378, 45.0 },
    WEAPON_SHOTGUN_SAWEDOFF = { -0.2662, 0.4686, 0.1418, -19.3525, 0.8549, -113.0737, 38.0983 },
    WEAPON_SNIPERRIFLE_CARCANO = { -0.5385, 0.0653, 0.4193, -51.2367, 0.8548, -28.9365, 38.0989 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = {
        -0.6278,
        0.0542,
        0.2318,
        -34.2205,
        0.8549,
        -40.5957,
        38.0983,
    },
    WEAPON_RIFLE_ELEPHANT = { 0.0954, -0.2626, 0.6592, -52.2146, 0.0, 37.6975, 42.9575 },
    default = { 0.3837, -0.0186, 0.2293, -21.8309, -6.354, 54.3358, 38.0983 },
})

local LONG_ARM_PAGE_8BBACBEC_CAMERAS <const> = newCameras({
    WEAPON_REPEATER_CARBINE = { -0.1175, 0.0312, 0.4676, -58.405, 0.8548, -24.0052, 43.2664 },
    WEAPON_REPEATER_EVANS = { -0.1545, 0.0547, 0.342, -51.367, 0.8549, -26.4523, 43.2665 },
    WEAPON_REPEATER_HENRY = { 0.2414, 0.0257, 0.3699, -58.8594, 0.8549, -22.3114, 43.2665 },
    WEAPON_REPEATER_WINCHESTER = { -0.2727, 0.0474, 0.4046, -56.678, 0.8549, -22.9235, 43.2665 },
    WEAPON_RIFLE_BOLTACTION = { -0.3187, -0.0085, 0.5234, -56.0213, 0.8549, -25.5432, 43.2665 },
    WEAPON_RIFLE_SPRINGFIELD = { -0.2586, -0.1552, 0.5759, -48.249, 0.8549, -28.9161, 43.2665 },
    WEAPON_RIFLE_VARMINT = { 0.1749, 0.0193, 0.3664, -53.4193, 0.8548, -33.7061, 43.2665 },
    WEAPON_SNIPERRIFLE_CARCANO = { -0.4132, 0.0389, 0.6274, -60.2867, 0.854, -24.6065, 43.2662 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = {
        -0.2141,
        0.0336,
        0.4167,
        -52.2811,
        0.8533,
        -29.52,
        43.2659,
    },
    WEAPON_SHOTGUN_DOUBLEBARREL = { 0.3441, -0.0043, 0.4213, -60.6849, 0.8549, -27.4051, 43.2665 },
    WEAPON_SHOTGUN_PUMP = { 0.2963, 0.0847, 0.3691, -65.0645, 0.8549, -27.4051, 43.2665 },
    WEAPON_SHOTGUN_REPEATING = { -0.2626, -0.1539, 0.4487, -39.2541, 0.8549, -34.6344, 43.2665 },
    WEAPON_SHOTGUN_SEMIAUTO = { 0.2547, 0.0302, 0.3846, -56.2488, 0.8549, -25.485, 43.2665 },
    WEAPON_SHOTGUN_SAWEDOFF = { -0.1656, 0.0868, 0.2934, -47.98, 0.0, -35.6832, 44.0 },
    WEAPON_RIFLE_ELEPHANT = { 0.0086, -0.1213, 0.514, -46.977, 0.0, -44.1536, 33.515 },
})

local LONG_ARM_PAGE_60F1B556_CAMERAS <const> = newCameras({
    WEAPON_SHOTGUN_DOUBLEBARREL = { 0.12, 0.0474, 0.341, -57.3081, 0.8549, -11.7865, 43.2665 },
    WEAPON_SHOTGUN_PUMP = { 0.0627, 0.0473, 0.3577, -59.5259, 0.855, -3.6306, 43.2665 },
    WEAPON_SHOTGUN_REPEATING = { 0.1244, -0.0112, 0.4202, -57.8078, 0.8549, -7.8354, 43.2665 },
    WEAPON_SHOTGUN_SAWEDOFF = { 0.1741, 0.103, 0.324, -67.6521, -6.8586, 8.911, 36.2643 },
    WEAPON_SHOTGUN_SEMIAUTO = { 0.1335, 0.0111, 0.392, -54.7887, 0.8549, -11.1796, 43.2665 },
    WEAPON_REPEATER_CARBINE = { -0.0152, -0.0404, 0.3627, -47.3876, 0.8549, -15.2808, 43.2665 },
    WEAPON_REPEATER_HENRY = { 0.1318, 0.0184, 0.3832, -58.0061, 0.8549, -9.2122, 43.2665 },
    WEAPON_REPEATER_WINCHESTER = { -0.0822, 0.0517, 0.4562, -57.3536, 0.8549, -31.7922, 43.2665 },
    WEAPON_REPEATER_EVANS = { 0.0092, 0.0414, 0.4108, -53.8556, 0.8549, -36.2739, 43.2665 },
    WEAPON_RIFLE_BOLTACTION = { -0.5001, -0.0049, 0.6016, -52.8442, 0.8549, -35.4357, 43.2665 },
    WEAPON_RIFLE_SPRINGFIELD = { 0.0144, -0.0223, 0.4093, -54.6115, 0.8549, -14.2198, 43.2665 },
    WEAPON_RIFLE_VARMINT = { -0.0388, 0.066, 0.327, -47.8447, 0.8549, -40.6766, 43.2665 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = {
        0.1266,
        0.0442,
        0.3498,
        -55.3405,
        0.8549,
        -25.1099,
        43.2665,
    },
    WEAPON_RIFLE_ELEPHANT = { -0.0207, -0.0073, 0.2695, -42.7883, 0.8549, -20.2966, 43.2665 },
    default = { 0.0547, -0.0227, 0.459, -54.7887, 0.8549, 4.4017, 43.2665 },
})

local LONG_ARM_ZOOMED_0105818A_CAMERAS <const> = newCameras({
    WEAPON_SHOTGUN_DOUBLEBARREL = { 0.12, 0.0474, 0.341, -57.3081, 0.8549, -11.7865, 43.2665 },
    WEAPON_SHOTGUN_PUMP = { 0.0627, 0.0473, 0.3577, -59.5259, 0.855, -3.6306, 43.2665 },
    WEAPON_SHOTGUN_REPEATING = { 0.1244, -0.0112, 0.4202, -57.8078, 0.8549, -7.8354, 43.2665 },
    WEAPON_SHOTGUN_SAWEDOFF = { 0.2478, 0.0201, 0.2072, -44.5273, -6.8586, 24.951, 36.2643 },
    WEAPON_SHOTGUN_SEMIAUTO = { 0.1335, 0.0111, 0.392, -54.7887, 0.8549, -11.1796, 43.2665 },
    WEAPON_REPEATER_CARBINE = { 0.0421, 0.2095, 0.2756, -64.1019, 0.8549, -45.1827, 38.0983 },
    WEAPON_REPEATER_HENRY = { 0.1318, 0.0184, 0.3832, -58.0061, 0.8549, -9.2122, 43.2665 },
    WEAPON_REPEATER_WINCHESTER = { 0.0928, 0.0789, 0.2826, -56.5318, 0.8549, -13.276, 43.2665 },
    WEAPON_REPEATER_EVANS = { 0.0956, 0.0916, 0.24, -48.9854, 0.8549, -25.4279, 43.2648 },
    WEAPON_RIFLE_BOLTACTION = { 0.0229, 0.0956, 0.3167, -50.8058, 0.0114, -35.5812, 42.9616 },
    WEAPON_RIFLE_SPRINGFIELD = { -0.2912, 0.1094, 0.4818, -63.9505, 0.8549, -24.9108, 43.2665 },
    WEAPON_RIFLE_VARMINT = { -0.0073, -0.0261, 0.2462, -39.8474, 0.8549, -24.677, 43.2665 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = {
        0.1266,
        0.0442,
        0.3498,
        -55.3405,
        0.8549,
        -25.1099,
        43.2665,
    },
    WEAPON_SNIPERRIFLE_CARCANO = { 0.0277, 0.0296, 0.1062, -19.4725, 0.8549, -14.4512, 43.2665 },
    default = { 0.0547, -0.0227, 0.459, -54.7887, 0.8549, 4.4017, 43.2665 },
})

local LONG_ARM_PAGE_234CC183_CAMERAS <const> = newCameras({
    WEAPON_SHOTGUN_DOUBLEBARREL = { 0.1918, 0.0894, 0.2689, -59.037, 9.8956, -13.0622, 37.4364 },
    WEAPON_SHOTGUN_SAWEDOFF = { 0.1931, 0.1024, 0.2452, -58.2515, 9.8956, -6.1576, 37.4364 },
    WEAPON_SHOTGUN_PUMP = { 0.1231, 0.0674, 0.2331, -48.9705, 9.8956, -20.2671, 37.4364 },
    WEAPON_SHOTGUN_REPEATING = { 0.1906, -0.0605, 0.2859, -43.3641, 9.8956, 0.2073, 37.4364 },
    WEAPON_REPEATER_CARBINE = { 0.1918, 0.0894, 0.2689, -61.6757, 9.8956, -2.2847, 37.4364 },
    WEAPON_REPEATER_HENRY = { 0.1795, 0.0492, 0.3426, -60.3774, 9.8956, -4.8466, 37.4364 },
    WEAPON_REPEATER_EVANS = { 0.1031, 0.1214, 0.2305, -52.6994, 0.0, -32.6948, 42.9575 },
    WEAPON_REPEATER_WINCHESTER = { 0.1973, 0.0759, 0.2864, -59.8549, 9.8953, -13.4601, 37.4365 },
    WEAPON_RIFLE_SPRINGFIELD = { 0.1923, 0.1013, 0.2489, -59.6288, 9.8956, -3.9486, 37.4364 },
    WEAPON_RIFLE_VARMINT = { 0.1896, 0.1047, 0.241, -61.0254, 9.8955, 8.5131, 37.4365 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = {
        0.2097,
        0.0858,
        0.2643,
        -57.3053,
        9.8956,
        -9.2645,
        37.4364,
    },
    WEAPON_RIFLE_ELEPHANT = { 0.1758, 0.0605, 0.3315, -60.446, 9.8956, -16.4856, 28.5975 },
    default = { 0.1918, 0.0894, 0.2689, -55.1995, 9.8956, -2.2849, 37.4364 },
})

local LONG_ARM_PAGE_BF5FE844_CAMERAS <const> = newCameras({
    WEAPON_SHOTGUN_DOUBLEBARREL = { 0.1828, 0.0602, 0.3069, -57.7072, 0.0, -27.189, 42.9575 },
    WEAPON_SHOTGUN_SAWEDOFF = { 0.1931, 0.1024, 0.2452, -58.2515, 9.8956, -6.1576, 37.4364 },
    WEAPON_RIFLE_ELEPHANT = { 0.1758, 0.0605, 0.3315, -60.446, 9.8956, -16.4856, 28.5975 },
})

local LONG_ARM_PAGE_3AD94B06_CAMERAS <const> = newCameras({
    WEAPON_SHOTGUN_DOUBLEBARREL = { 0.1103, -0.0716, 0.1843, -27.7192, 0.0, -28.1559, 32.9021 },
    WEAPON_SHOTGUN_SAWEDOFF = { 0.0423, 0.0277, 0.1433, -25.494, -0.0092, -33.0092, 29.7256 },
})

local LONG_ARM_PAGE_1855EFB6_CAMERAS <const> = newCameras({
    WEAPON_RIFLE_SPRINGFIELD = { -0.092, 0.384, 0.195, -31.59, 0.0, -111.3733, 29.3019 },
    WEAPON_RIFLE_BOLTACTION = { -0.0143, 0.1753, 0.3303, -69.1861, 0.0114, -27.5148, 42.9616 },
})

local LONG_ARM_PAGE_E3A9824B_CAMERAS <const> = newCameras({
    WEAPON_RIFLE_SPRINGFIELD = { 0.0052, 0.413, 0.1552, -32.2717, 0.0, -124.7887, 28.0774 },
    WEAPON_RIFLE_BOLTACTION = { -0.0143, 0.1753, 0.3303, -69.1861, 0.0114, -27.5148, 42.9616 },
})

local LONG_ARM_PAGE_C12DE162_CAMERAS <const> = newCameras({
    WEAPON_SHOTGUN_PUMP = { 0.2152, 0.0048, 0.0964, -18.7867, 0.0, 21.386, 42.9575 },
    WEAPON_SHOTGUN_SEMIAUTO = { -0.2371, 0.0683, 0.3639, -42.7479, 0.0, -42.7075, 34.0898 },
    WEAPON_RIFLE_BOLTACTION = { 0.3683, 0.1412, 0.2375, -52.8658, 0.0, 48.119, 42.9575 },
    WEAPON_RIFLE_VARMINT = { 0.125, 0.267, 0.2783, -83.5445, 0.8538, -34.5303, 43.249 },
    WEAPON_SNIPERRIFLE_CARCANO = { 0.3549, 0.1553, 0.2474, -45.7499, 0.0, 60.594, 42.9575 },
})

local LONG_ARM_PAGE_0117CE34_CAMERAS <const> = newCameras({
    WEAPON_RIFLE_VARMINT = { -0.0669, 0.3992, 0.1918, -37.3305, 0.0, -114.4108, 30.1575 },
})

local LONG_ARM_PAGE_3805B66E_CAMERAS <const> = newCameras({
    WEAPON_REPEATER_CARBINE = { 0.1413, 0.0623, 0.2639, -55.2499, 0.0, -11.0066, 42.9575 },
    WEAPON_REPEATER_HENRY = { 0.1538, 0.0136, 0.2859, -52.2328, 0.0, -10.0306, 42.9575 },
    WEAPON_REPEATER_EVANS = { 0.1031, 0.1214, 0.2305, -52.6994, 0.0, -32.6948, 42.9575 },
    WEAPON_REPEATER_WINCHESTER = { 0.1897, 0.0628, 0.2753, -59.1267, 0.0, -13.3297, 42.9575 },
    WEAPON_SHOTGUN_REPEATING = { 0.1052, 0.0059, 0.3531, -54.6103, 0.0, -19.2907, 42.9575 },
    WEAPON_RIFLE_ELEPHANT = { 0.425, 0.177, 0.292, -44.721, 41.845, 66.948, 34.562 },
})

local LONG_ARM_PAGE_1783A2AF_CAMERAS <const> = newCameras({
    WEAPON_REPEATER_CARBINE = { -0.0148, 0.028, 0.141, -21.938, 0.0, -38.188, 30.5735 },
    WEAPON_REPEATER_HENRY = { 0.0162, -0.0949, 0.1317, -18.5184, 0.0, -37.6219, 23.8441 },
    WEAPON_REPEATER_EVANS = { 0.0743, -0.0465, 0.166, -24.3015, 0.0, -29.3194, 21.9584 },
    WEAPON_REPEATER_WINCHESTER = { 0.0346, -0.0253, 0.0766, -12.2111, 0.0, -48.1116, 21.8631 },
    WEAPON_SHOTGUN_REPEATING = { 0.2226, -0.1059, 0.1057, -19.4947, 0.0, -6.7647, 28.7173 },
})

local LONG_ARM_PAGE_0FACF8DA_CAMERAS <const> = newCameras({
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = { 0.3683, 0.1412, 0.2375, -52.8658, 0.0, 48.119, 42.9575 },
})

local LONG_ARM_PAGE_5FD71269_CAMERAS <const> = newCameras({
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = { 0.4263, 0.4154, 0.162, -31.6013, 0.0, 141.0, 28.7173 },
})

local LONG_ARM_PAGE_C2E995DB_CAMERAS <const> = newCameras({
    WEAPON_SHOTGUN_DOUBLEBARREL = { 0.3614, -0.023, 0.3651, -56.4904, 0.8549, -32.3108, 38.0983 },
    WEAPON_SHOTGUN_PUMP = { 0.3474, 0.0708, 0.3209, -62.6781, 0.8549, -27.4033, 38.0983 },
    WEAPON_SHOTGUN_REPEATING = { 0.3144, -0.0766, 0.4836, -55.1987, 0.0, -22.0243, 30.689 },
    WEAPON_SHOTGUN_SAWEDOFF = { 0.2465, 0.0958, 0.3037, -74.3174, 0.0, 16.04, 42.0591 },
    WEAPON_SHOTGUN_SEMIAUTO = { 0.3409, 0.0834, 0.3511, -61.8607, 0.8549, -26.3156, 38.0983 },
    WEAPON_REPEATER_CARBINE = { 0.3445, 0.1256, 0.3985, -73.7814, 0.8549, -27.2878, 38.0983 },
    WEAPON_REPEATER_HENRY = { 0.3512, 0.0913, 0.3533, -70.7703, 0.8549, -31.7621, 38.0983 },
    WEAPON_REPEATER_EVANS = { 0.3807, 0.1389, 0.2723, -69.0745, 0.8549, -33.2129, 38.0983 },
    WEAPON_REPEATER_WINCHESTER = { 0.3805, 0.0441, 0.4107, -66.1137, 0.8549, -31.8234, 32.6413 },
    WEAPON_RIFLE_BOLTACTION = { 0.341, 0.0348, 0.3311, -55.1886, 0.8549, -27.1677, 38.0984 },
    WEAPON_RIFLE_SPRINGFIELD = { 0.327, 0.0752, 0.3223, -61.9213, 0.8548, -33.9066, 38.0988 },
    WEAPON_RIFLE_VARMINT = { 0.373, 0.0385, 0.2658, -56.9846, 0.8549, -24.0533, 38.0984 },
    WEAPON_SNIPERRIFLE_CARCANO = { 0.3263, 0.1348, 0.3218, -65.9641, 0.8549, -30.8058, 38.0984 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = {
        0.4341,
        0.0416,
        0.3099,
        -61.9247,
        0.8549,
        -27.7396,
        38.0983,
    },
    WEAPON_RIFLE_ELEPHANT = { 0.0086, -0.1213, 0.514, -46.977, 0.0, -44.1536, 33.515 },
})

local LONG_ARM_PAGE_465A466B_CAMERAS <const> = newCameras({
    WEAPON_SHOTGUN_DOUBLEBARREL = { 0.4249, 0.177, 0.2915, -48.5745, 41.8448, 69.505, 34.5617 },
    WEAPON_SHOTGUN_PUMP = { 0.3932, 0.1952, 0.2541, -49.6996, 41.8375, 74.852, 34.5632 },
    WEAPON_SHOTGUN_REPEATING = { 0.4536, 0.2233, 0.2458, -42.1127, 41.8448, 90.891, 34.5617 },
    WEAPON_SHOTGUN_SAWEDOFF = { 0.3197, 0.1481, 0.233, -52.9858, 28.2729, 57.03, 36.2788 },
    WEAPON_REPEATER_CARBINE = { 0.4249, 0.177, 0.2915, -50.437, 41.8448, 69.505, 34.5617 },
    WEAPON_REPEATER_HENRY = { 0.4249, 0.177, 0.2915, -52.2543, 41.8448, 74.852, 34.5617 },
    WEAPON_REPEATER_WINCHESTER = { 0.4475, 0.1603, 0.3338, -52.7278, 41.8448, 74.852, 34.5617 },
    WEAPON_RIFLE_BOLTACTION = { 0.4596, 0.2276, 0.2342, -43.8121, 41.8448, 83.763, 34.5617 },
    WEAPON_RIFLE_SPRINGFIELD = { 0.4252, 0.1773, 0.2856, -48.1032, 41.8445, 78.416, 34.5618 },
    WEAPON_RIFLE_VARMINT = { 0.4249, 0.177, 0.2915, -48.9657, 41.8448, 74.851, 34.5617 },
    WEAPON_SNIPERRIFLE_ROLLINGBLOCK = { 0.4249, 0.177, 0.2915, -53.6054, 41.8448, 76.634, 34.5617 },
    default = { 0.4249, 0.177, 0.2915, -44.7213, 41.8448, 66.9479, 34.5617 },
})

local LONG_ARM_PAGE_509B8E3E_CAMERAS <const> = newCameras({
    WEAPON_REPEATER_EVANS = { -0.1546, 0.0909, 0.2661, -41.7094, 0.0, -42.7146, 36.8743 },
})

local SHORT_ARM_PAGE_1A4FCFE9_CE6B19ED_CAMERAS <const> = newCameras({
    WEAPON_PISTOL_MAUSER = { -0.0117, 0.1609, 0.2337, -60.535, 0.0, -31.7767, 42.0591 },
    WEAPON_PISTOL_SEMIAUTO = { -0.0124, 0.1723, 0.2492, -63.7422, 0.0, -29.5088, 42.2054 },
    WEAPON_PISTOL_VOLCANIC = { -0.0755, 0.1517, 0.2784, -65.3083, 0.0, -19.8369, 42.0591 },
    WEAPON_REVOLVER_CATTLEMAN = { -0.0192, 0.1773, 0.2003, -54.2047, 0.0, -35.4321, 43.9918 },
    WEAPON_REVOLVER_DOUBLEACTION = { 0.0081, 0.179, 0.2421, -63.2347, 0.0, -33.2255, 43.9918 },
    WEAPON_REVOLVER_SCHOFIELD = { -0.0186, 0.1555, 0.2536, -62.6896, 0.0, -27.3927, 43.9918 },
    WEAPON_REVOLVER_LEMAT = { -0.0186, 0.1555, 0.2536, -62.6896, 0.0, -27.3927, 43.9918 },
    WEAPON_REVOLVER_NAVY = { -0.0793, 0.1443, 0.2973, -64.0861, 0.0, -17.2895, 42.0591 },
})

local SHORT_ARM_PAGE_C2E995DB_CAMERAS <const> = newCameras({
    WEAPON_PISTOL_MAUSER = { 0.2026, 0.1551, 0.2084, -81.1703, 0.0, -10.7329, 42.0591 },
    WEAPON_PISTOL_SEMIAUTO = { 0.2011, 0.1649, 0.2314, -81.1595, 0.0, -7.647, 42.0591 },
    WEAPON_PISTOL_VOLCANIC = { 0.2097, 0.1433, 0.2329, -77.0685, 0.0, -11.3452, 42.0591 },
    WEAPON_REVOLVER_NAVY = { 0.2097, 0.1433, 0.2329, -77.0685, 0.0, -11.3452, 42.0591 },
    WEAPON_REVOLVER_CATTLEMAN = { 0.2217, 0.1532, 0.1958, -78.5381, 0.0, -9.0568, 42.0591 },
    WEAPON_REVOLVER_DOUBLEACTION = { 0.2194, 0.1254, 0.1906, -68.9191, 0.0, -10.0842, 42.0591 },
    WEAPON_REVOLVER_SCHOFIELD = { 0.2179, 0.1313, 0.1913, -70.3121, 0.0, -11.1253, 42.0591 },
    WEAPON_REVOLVER_LEMAT = { 0.2179, 0.1313, 0.1913, -70.3121, 0.0, -11.1253, 42.0591 },
})

local SHORT_ARM_PAGE_BF5FE844_CAMERAS <const> = newCameras({
    WEAPON_REVOLVER_NAVY = { 0.2501, 0.1661, 0.2487, -61.3961, 62.7346, 56.9899, 36.2665 },
})

local SHORT_ARM_PAGE_C12DE162_0117CE34_CAMERAS <const> = newCameras({
    WEAPON_PISTOL_SEMIAUTO = { 0.1515, 0.4423, 0.1308, -27.8806, 0.0, -141.3346, 44.0 },
    WEAPON_PISTOL_MAUSER = { 0.0935, 0.1217, 0.2445, -57.9498, 0.0, -29.1084, 44.0 },
    default = { 0.1515, 0.4423, 0.1308, -27.8806, 0.0, -141.3346, 44.0 },
})

local SHORT_ARM_PAGE_3805B66E_CAMERAS <const> = newCameras({
    WEAPON_PISTOL_VOLCANIC = { 0.0951, 0.0498, 0.2391, -55.6272, 0.0, -14.7752, 44.0 },
})

local SHORT_ARM_PAGE_1783A2AF_CAMERAS <const> = newCameras({
    WEAPON_PISTOL_VOLCANIC = { 0.0992, 0.0088, 0.1341, -31.9989, 0.0, -10.7288, 32.2273 },
})

local SHORT_ARM_ZOOMED_60F1B556_0105818A_CAMERAS <const> = newCameras({
    WEAPON_REVOLVER_DOUBLEACTION = { 0.1034, 0.0432, 0.2657, -54.9591, -6.8521, -13.7986, 36.2643 },
    WEAPON_PISTOL_SEMIAUTO = { 0.0902, 0.1286, 0.2972, -59.6474, -6.8586, -37.0534, 36.2643 },
    WEAPON_REVOLVER_NAVY = { -0.0353, -0.0167, 0.3499, -53.7569, -6.8586, -11.942, 36.2643 },
    default = { 0.1034, 0.0432, 0.2657, -53.7569, -6.8586, -8.0168, 36.2643 },
})

local SHORT_ARM_PAGE_3D4CF7C7_45603FFC_CAMERAS <const> = newCameras({
    WEAPON_REVOLVER_NAVY = { 0.1771, 0.1561, 0.2565, -71.6659, 13.4819, 17.9557, 36.2643 },
    default = { 0.2816, 0.1119, 0.2029, -49.4804, 13.4819, 45.7833, 36.2643 },
})

local SHORT_ARM_PAGE_234CC183_CAMERAS <const> = newCameras({
    WEAPON_PISTOL_SEMIAUTO = { 0.2229, 0.1085, 0.2828, -62.7308, 13.4819, 32.079, 36.2788 },
    default = { 0.2403, 0.1026, 0.1968, -57.0545, 13.4819, 35.0749, 36.2788 },
})

--- Picks the camera on a bow: its own on two pages, else the default.
---@param weapon integer The weapon's hash.
---@param page integer The menu's item database shop layout page key.
---@return table camera { x, y, z, rx, ry, rz, fov }
---@return boolean canZoomOut Whether the camera is the attachment's own.
local function pickBowCamera(weapon, page)
    if page == H_6455934C or page == H_1142F1AB then
        return { -0.149, 0.0, 0.327, -38.462, 0.0, -26.733, 44.366 }, true
    end

    return WeaponCameras.GetDefault(weapon), false
end

--- Picks the camera on a long arm: a rifle, a repeater or a shotgun.
---@param context table The customization the camera follows: weapon, page,
--- component, slot, wrapped, gripPage, detailPage and zoomHeld, as
--- WeaponCameras.Pick reads them.
---@return table camera { x, y, z, rx, ry, rz, fov }
---@return boolean canZoomOut Whether the camera is the attachment's own.
local function pickLongArmCamera(context)
    local weapon = context.weapon
    local page = context.page
    local component = context.component
    local slot = context.slot
    local wrapped = context.wrapped
    local gripPage = context.gripPage
    local detailPage = context.detailPage
    local zoomHeld = context.zoomHeld
    local camera = WeaponCameras.GetDefault(weapon)
    local canZoomOut = true

    if detailPage and not zoomHeld then
        camera = pickCamera(LONG_ARM_DETAIL_CAMERAS, weapon, WeaponCameras.GetDefault(weapon))
    elseif slot == `SLOTID_WEAPON_SHOTGUN_DOUBLEBARREL_GRIP` or (gripPage and weapon == `WEAPON_SHOTGUN_DOUBLEBARREL`) then
        camera = { 0.058, -0.0438, 0.4518, -45.1475, 0.8549, -42.9574, 38.0983 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_PUMP_GRIP` or (gripPage and weapon == `WEAPON_SHOTGUN_PUMP`) then
        camera = { 0.0722, -0.0177, 0.3627, -46.339, 0.8549, -38.6408, 38.0983 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_SAWEDOFF_GRIP` or (gripPage and weapon == `WEAPON_SHOTGUN_SAWEDOFF`) then
        camera = { 0.0092, 0.1017, 0.3478, -59.1247, 0.0, -34.4166, 44.0 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_SEMIAUTO_GRIP` or (gripPage and weapon == `WEAPON_SHOTGUN_SEMIAUTO`) then
        camera = { 0.0261, -0.0595, 0.4256, -44.2279, 0.8549, -32.3631, 38.0983 }
    elseif slot == `SLOTID_WEAPON_REPEATER_CARBINE_GRIP` or (gripPage and weapon == `WEAPON_REPEATER_CARBINE`) then
        camera = { -0.0169, 0.0495, 0.3742, -46.0909, 0.8549, -47.6072, 38.0983 }
    elseif slot == `SLOTID_WEAPON_REPEATER_HENRY_GRIP` or (gripPage and weapon == `WEAPON_REPEATER_HENRY`) then
        camera = { 0.0324, 0.0116, 0.3668, -42.2449, 0.8549, -45.1625, 38.0983 }
    elseif slot == `SLOTID_WEAPON_REPEATER_EVANS_GRIP` or (gripPage and weapon == `WEAPON_REPEATER_EVANS`) then
        camera = { 0.0424, 0.0095, 0.3613, -48.0651, 0.8549, -39.4458, 38.0983 }
    elseif slot == `SLOTID_WEAPON_REPEATER_WINCHESTER_GRIP` or (gripPage and weapon == `WEAPON_REPEATER_WINCHESTER`) then
        camera = { -0.0928, -0.0452, 0.5139, -47.4636, 0.8549, -41.6564, 38.0983 }
    elseif slot == `SLOTID_WEAPON_RIFLE_BOLTACTION_GRIP` or (gripPage and weapon == `WEAPON_RIFLE_BOLTACTION`) then
        camera = { -0.4432, -0.2962, 0.8951, -53.3193, 0.0, -22.0317, 42.9575 }
    elseif slot == `SLOTID_WEAPON_RIFLE_SPRINGFIELD_GRIP` or (gripPage and weapon == `WEAPON_RIFLE_SPRINGFIELD`) then
        camera = { -0.4549, -0.1568, 0.7607, -52.0955, 0.8549, -37.0314, 38.0983 }
    elseif slot == `SLOTID_WEAPON_RIFLE_VARMINT_GRIP` or (gripPage and weapon == `WEAPON_RIFLE_VARMINT`) then
        camera = { -0.086, -0.0855, 0.505, -45.6209, 0.8549, -34.8095, 38.0983 }
    elseif slot == `SLOTID_WEAPON_SNIPERRIFLE_ROLLINGBLOCK_GRIP` or (gripPage and weapon == `WEAPON_SNIPERRIFLE_ROLLINGBLOCK`) then
        camera = { -0.2265, -0.112, 0.6424, -49.6991, 0.8545, -40.4384, 38.1004 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_REPEATING_GRIP` or (gripPage and weapon == `WEAPON_SHOTGUN_REPEATING`) then
        camera = { -0.4509, -0.0979, 0.8798, -55.5167, 0.8549, -40.7704, 38.0983 }
    elseif slot == H_D0C86784 or (gripPage and weapon == `WEAPON_SNIPERRIFLE_CARCANO`) then
        camera = { -0.5477, -0.1009, 0.8228, -52.3067, 0.8549, -38.0757, 38.0983 }
    elseif slot == `SLOTID_WEAPON_RIFLE_ELEPHANT_GRIP` or (gripPage and weapon == `WEAPON_RIFLE_ELEPHANT`) then
        camera = { -0.1904, -0.1711, 0.636, -49.4186, 0.0, -32.4413, 42.9575 }
    elseif gripPage then
        camera = { 0.0324, 0.0116, 0.3668, -43.3338, 0.8549, -38.6408, 38.0983 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_DOUBLEBARREL_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_SHOTGUN_DOUBLEBARREL`) then
        camera = { 0.3495, 0.2125, 0.2534, -53.3307, 7.129, 74.852, 38.0983 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_PUMPACTION_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_SHOTGUN_PUMP`) then
        camera = { 0.1896, 0.147, 0.2688, -53.6418, 0.0, 57.03, 29.1718 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_SAWED_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_SHOTGUN_SAWEDOFF`) then
        camera = { -0.0047, 0.2323, 0.2271, -46.5476, 0.0, -66.8568, 34.198 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_SEMIAUTO_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_SHOTGUN_SEMIAUTO`) then
        camera = { 0.2554, 0.19, 0.2515, -56.858, 0.0, 65.941, 29.4557 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_REPEATING_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_SHOTGUN_REPEATING`) then
        camera = { 0.1934, 0.1587, 0.2637, -56.2651, 0.0, 42.7217, 38.0984 }
    elseif slot == `SLOTID_WEAPON_REPEATER_CARBINE_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_REPEATER_CARBINE`) then
        camera = { -0.111, 0.1547, 0.2573, -40.6643, 0.0, -57.1681, 30.9631 }
    elseif slot == `SLOTID_WEAPON_REPEATER_HENRY_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_REPEATER_HENRY`) then
        camera = { 0.1706, 0.0971, 0.3067, -60.4666, 0.0, 23.169, 38.0983 }
    elseif slot == `SLOTID_WEAPON_REPEATER_EVANS_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_REPEATER_EVANS`) then
        camera = { -0.1473, 0.1565, 0.2826, -42.1557, 0.0, -58.7327, 25.7948 }
    elseif slot == `SLOTID_WEAPON_REPEATER_WINCHESTER_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_REPEATER_WINCHESTER`) then
        camera = { -0.0736, 0.1767, 0.2163, -44.0806, 0.0, -54.797, 38.0983 }
    elseif slot == `SLOTID_WEAPON_RIFLE_BOLTACTION_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_RIFLE_BOLTACTION`) then
        camera = { 0.0968, 0.0952, 0.4843, -71.4816, 1.782, 32.079, 38.0983 }
    elseif slot == `SLOTID_WEAPON_RIFLE_SPRINGFIELD_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_RIFLE_SPRINGFIELD`) then
        camera = { 0.1021, 0.099, 0.2755, -57.6183, 0.0, 24.951, 29.3458 }
    elseif slot == `SLOTID_WEAPON_REPEATER_PUMPACTION_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_RIFLE_VARMINT`) then
        camera = { 0.0913, 0.1574, 0.3157, -69.8026, 0.0, 24.951, 32.9619 }
    elseif slot == `SLOTID_WEAPON_RIFLE_CARCANO_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_SNIPERRIFLE_CARCANO`) then
        camera = { 0.2121, -0.1116, 0.6256, -51.4191, 0.0, 40.99, 38.0983 }
    elseif slot == `SLOTID_WEAPON_RIFLE_ROLLINGBLOCK_SIGHT` or (page == H_E0EC0914 and weapon == `WEAPON_SNIPERRIFLE_ROLLINGBLOCK`) then
        camera = { 0.1656, 0.0198, 0.4174, -54.4691, 0.0, 32.079, 38.0983 }
    elseif slot == `SLOTID_WEAPON_RIFLE_ELEPHANT_SIGHT` then
        camera = { 0.0413, 0.1986, 0.259, -60.2888, 0.0, -45.0953, 33.9775 }
    elseif slot == H_8B383633 or component == `COMPONENT_SCOPE_NONE` then
        camera = pickCamera(LONG_ARM_PAGE_8B383633_CAMERAS, weapon, camera)
    elseif page == H_E0EC0914 and weapon == `WEAPON_RIFLE_ELEPHANT` then
        camera = { 0.0846, 0.2443, 0.3376, -81.0901, 0.0, -29.7429, 38.0983 }
    elseif page == H_1A4FCFE9 then
        camera = pickCamera(LONG_ARM_PAGE_1A4FCFE9_CAMERAS, weapon, camera)
    elseif page == H_CE6B19ED then
        camera = pickCamera(LONG_ARM_PAGE_CE6B19ED_CAMERAS, weapon, camera)
    elseif page == H_CCFF07AD and weapon == `WEAPON_RIFLE_ELEPHANT` then
        camera = { 0.0954, -0.2626, 0.6592, -52.2146, 0.0, 37.6975, 42.9575 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_DOUBLEBARREL_BARREL` or (slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_SHOTGUN_DOUBLEBARREL`) then
        camera = { -0.6349, 0.0963, 0.1526, -19.0414, 0.8549, -57.0653, 38.0983 }
    elseif slot == H_63970B6B or (slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_SHOTGUN_PUMP`) then
        camera = { -0.5146, 0.1169, 0.1473, -19.2991, 0.8549, -57.4369, 41.8889 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_SEMIAUTO_BARREL` or (slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_SHOTGUN_SEMIAUTO`) then
        camera = { -0.561, 0.1158, 0.1292, -18.3934, 0.8549, -55.6858, 38.0983 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_REPEATING_BARREL` or (slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_SHOTGUN_REPEATING`) then
        camera = { -0.5296, 0.1308, 0.1152, -18.0893, 0.8549, -52.762, 45.0 }
    elseif slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_RIFLE_ELEPHANT` then
        camera = { -0.804, 0.0733, 0.1229, -18.9526, 0.854, -51.1605, 26.3617 }
    elseif slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_REPEATER_CARBINE` then
        camera = { -0.6056, 0.095, 0.178, -20.9046, 0.8549, -60.7546, 25.8619 }
    elseif slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_REPEATER_HENRY` then
        camera = { -0.648, 0.088, 0.1563, -20.1531, 0.8549, -53.137, 38.0983 }
    elseif slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_REPEATER_EVANS` then
        camera = { -0.5498, 0.0792, 0.1799, -19.7703, 0.0, -54.0088, 37.8051 }
    elseif slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_REPEATER_WINCHESTER` then
        camera = { -0.5495, 0.1174, 0.1228, -20.5747, 0.8549, -52.8937, 38.0983 }
    elseif slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_RIFLE_SPRINGFIELD` then
        camera = { -0.5235, 0.158, 0.1596, -30.851, 0.0, -58.9791, 35.9324 }
    elseif slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` and weapon == `WEAPON_SNIPERRIFLE_ROLLINGBLOCK` then
        camera = { -0.6875, 0.1292, 0.1253, -20.6064, 0.8549, -58.3842, 38.0983 }
    elseif slot == `SLOTID_WEAPON_LONGARM_BARREL_RIFLING` then
        camera = { -0.6588, 0.1318, 0.1517, -21.6577, 0.8549, -53.6105, 38.0983 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_DOUBLEBARREL_WRAP1` or (wrapped and weapon == `WEAPON_SHOTGUN_DOUBLEBARREL`) then
        camera = { 0.3441, -0.0043, 0.4213, -60.6849, 0.8549, -27.4051, 43.2665 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_PUMP_WRAP1` or (wrapped and weapon == `WEAPON_SHOTGUN_PUMP`) then
        camera = { 0.2963, 0.0847, 0.3691, -65.0645, 0.8549, -27.4051, 43.2665 }
    elseif slot == H_BB6F75F4 or (wrapped and weapon == `WEAPON_SHOTGUN_REPEATING`) then
        camera = { -0.2626, -0.1539, 0.4487, -39.2541, 0.8549, -34.6344, 43.2665 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_SAWEDOFF_WRAP1` or (wrapped and weapon == `WEAPON_SHOTGUN_SAWEDOFF`) then
        camera = { -0.1656, 0.0868, 0.2934, -47.98, 0.0, -35.6832, 44.0 }
    elseif slot == `SLOTID_WEAPON_SHOTGUN_SEMIAUTO_WRAP1` or (wrapped and weapon == `WEAPON_SHOTGUN_SEMIAUTO`) then
        camera = { 0.2547, 0.0302, 0.3846, -56.2488, 0.8549, -25.485, 43.2665 }
    elseif slot == `SLOTID_WEAPON_REPEATER_CARBINE_WRAP1` or (wrapped and weapon == `WEAPON_REPEATER_CARBINE`) then
        camera = { -0.0744, -0.0081, 0.5488, -53.4449, 0.8549, -30.6403, 43.2665 }
    elseif slot == `SLOTID_WEAPON_REPEATER_HENRY_WRAP1` or (wrapped and weapon == `WEAPON_REPEATER_HENRY`) then
        camera = { 0.2414, 0.0257, 0.3699, -58.8594, 0.8549, -22.3114, 43.2665 }
    elseif slot == `SLOTID_WEAPON_REPEATER_EVANS_WRAP` or (wrapped and weapon == `WEAPON_REPEATER_EVANS`) then
        camera = { -0.1056, -0.012, 0.3754, -42.5962, 0.8549, -38.2912, 43.2665 }
    elseif slot == `SLOTID_WEAPON_REPEATER_WINCHESTER_WRAP1` or (wrapped and weapon == `WEAPON_REPEATER_WINCHESTER`) then
        camera = { -0.2164, -0.0466, 0.3478, -35.5525, 0.8549, -45.3142, 43.2665 }
    elseif slot == H_FC47FF5C or (wrapped and weapon == `WEAPON_RIFLE_BOLTACTION`) then
        camera = { -0.1501, -0.0625, 0.4963, -48.1602, 0.8549, -35.396, 43.2665 }
    elseif slot == `SLOTID_WEAPON_RIFLE_SPRINGFIELD_WRAP1` or (wrapped and weapon == `WEAPON_RIFLE_SPRINGFIELD`) then
        camera = { -0.1332, -0.0282, 0.3992, -44.1601, 0.8549, -38.0894, 43.2665 }
    elseif slot == `SLOTID_WEAPON_RIFLE_VARMINT_WRAP1` or (wrapped and weapon == `WEAPON_RIFLE_VARMINT`) then
        camera = { 0.1749, 0.0193, 0.3664, -53.4193, 0.8548, -33.7061, 43.2665 }
    elseif slot == H_9B106A9A or (wrapped and weapon == `WEAPON_SNIPERRIFLE_ROLLINGBLOCK`) then
        camera = { -0.1099, -0.0487, 0.4491, -46.5883, 0.8548, -40.8771, 43.2665 }
    elseif (slot == H_719B0FA5 or component == `COMPONENT_RIFLE_BOLTACTION_WRAP`) or (wrapped and weapon == `WEAPON_SNIPERRIFLE_CARCANO`) then
        camera = { -0.4132, 0.0389, 0.6274, -60.2867, 0.854, -24.6065, 43.2662 }
    elseif slot == `SLOTID_WEAPON_RIFLE_ELEPHANT_WRAP1` or (wrapped and weapon == `WEAPON_RIFLE_ELEPHANT`) then
        camera = { 0.0086, -0.1213, 0.514, -46.977, 0.0, -44.1536, 33.515 }
    elseif page == H_8BBACBEC then
        camera = pickCamera(LONG_ARM_PAGE_8BBACBEC_CAMERAS, weapon, camera)
    elseif page == H_60F1B556 then
        camera = pickCamera(LONG_ARM_PAGE_60F1B556_CAMERAS, weapon, camera)
    elseif page == H_0105818A or (detailPage and zoomHeld) then
        camera = pickCamera(LONG_ARM_ZOOMED_0105818A_CAMERAS, weapon, camera)
    elseif page == H_234CC183 then
        camera = pickCamera(LONG_ARM_PAGE_234CC183_CAMERAS, weapon, camera)
    elseif page == H_BF5FE844 then
        camera = pickCamera(LONG_ARM_PAGE_BF5FE844_CAMERAS, weapon, camera)
    elseif page == H_3AD94B06 then
        camera = pickCamera(LONG_ARM_PAGE_3AD94B06_CAMERAS, weapon, camera)
    elseif page == H_1855EFB6 then
        camera = pickCamera(LONG_ARM_PAGE_1855EFB6_CAMERAS, weapon, camera)
    elseif page == H_E3A9824B then
        camera = pickCamera(LONG_ARM_PAGE_E3A9824B_CAMERAS, weapon, camera)
    elseif page == H_C12DE162 then
        camera = pickCamera(LONG_ARM_PAGE_C12DE162_CAMERAS, weapon, camera)
    elseif page == H_0117CE34 then
        camera = pickCamera(LONG_ARM_PAGE_0117CE34_CAMERAS, weapon, camera)
    elseif page == H_3805B66E then
        camera = pickCamera(LONG_ARM_PAGE_3805B66E_CAMERAS, weapon, camera)
    elseif page == H_1783A2AF then
        camera = pickCamera(LONG_ARM_PAGE_1783A2AF_CAMERAS, weapon, camera)
    elseif page == H_0FACF8DA then
        camera = pickCamera(LONG_ARM_PAGE_0FACF8DA_CAMERAS, weapon, camera)
    elseif page == H_5FD71269 then
        camera = pickCamera(LONG_ARM_PAGE_5FD71269_CAMERAS, weapon, camera)
    elseif page == H_C2E995DB then
        camera = pickCamera(LONG_ARM_PAGE_C2E995DB_CAMERAS, weapon, camera)
    elseif page == H_465A466B then
        camera = pickCamera(LONG_ARM_PAGE_465A466B_CAMERAS, weapon, camera)
    elseif page == H_509B8E3E then
        camera = pickCamera(LONG_ARM_PAGE_509B8E3E_CAMERAS, weapon, camera)
    else
        camera = WeaponCameras.GetDefault(weapon)
        canZoomOut = false
    end

    return camera, canZoomOut
end

--- Picks the camera on a short arm or a knife.
---@param context table The customization the camera follows: weapon, page,
--- component, slot, wrapped, gripPage, detailPage and zoomHeld, as
--- WeaponCameras.Pick reads them.
---@return table camera { x, y, z, rx, ry, rz, fov }
---@return boolean canZoomOut Whether the camera is the attachment's own.
local function pickShortArmCamera(context)
    local weapon = context.weapon
    local page = context.page
    local slot = context.slot
    local gripPage = context.gripPage
    local detailPage = context.detailPage
    local zoomHeld = context.zoomHeld
    local camera = WeaponCameras.GetDefault(weapon)
    local canZoomOut = true

    if detailPage and not zoomHeld then
        camera = WeaponCameras.GetDefault(weapon)
    elseif page == H_1A4FCFE9 or page == H_CE6B19ED then
        camera = pickCamera(SHORT_ARM_PAGE_1A4FCFE9_CE6B19ED_CAMERAS, weapon, camera)
    elseif slot == `SLOTID_WEAPON_PISTOL_MAUSER_BARREL` or (slot == `SLOTID_WEAPON_SHORTARM_BARREL_RIFLING` and weapon == `WEAPON_PISTOL_MAUSER`) then
        camera = { -0.1309, 0.1141, 0.1482, -32.8166, 0.0, -37.4492, 42.0591 }
    elseif slot == `SLOTID_WEAPON_PISTOL_SEMIAUTO_BARREL` or (slot == `SLOTID_WEAPON_SHORTARM_BARREL_RIFLING` and weapon == `WEAPON_PISTOL_SEMIAUTO`) then
        camera = { -0.2432, 0.1508, 0.1563, -22.4741, 0.0, -65.5743, 26.1565 }
    elseif slot == `SLOTID_WEAPON_PISTOL_VOLCANIC_BARREL` or (slot == `SLOTID_WEAPON_SHORTARM_BARREL_RIFLING` and weapon == `WEAPON_PISTOL_VOLCANIC`) then
        camera = { -0.2665, 0.1278, 0.1474, -27.0483, 0.0, -55.436, 42.0591 }
    elseif slot == `SLOTID_WEAPON_REVOLVER_NAVY_BARREL` or (slot == `SLOTID_WEAPON_SHORTARM_BARREL_RIFLING` and weapon == `WEAPON_REVOLVER_NAVY`) then
        camera = { -0.2665, 0.1278, 0.1474, -27.0483, 0.0, -55.436, 42.0591 }
    elseif slot == `SLOTID_WEAPON_REVOLVER_CATTLEMAN_BARREL` or (slot == `SLOTID_WEAPON_SHORTARM_BARREL_RIFLING` and weapon == `WEAPON_REVOLVER_CATTLEMAN`) then
        camera = { -0.2102, 0.1404, 0.1218, -23.0238, 0.0, -54.2791, 43.9918 }
    elseif slot == `SLOTID_WEAPON_REVOLVER_DOUBLEACTION_BARREL` or (slot == `SLOTID_WEAPON_SHORTARM_BARREL_RIFLING` and weapon == `WEAPON_REVOLVER_DOUBLEACTION`) then
        camera = { -0.1519, 0.1534, 0.0986, -19.6162, 0.0, -52.0583, 43.9918 }
    elseif slot == `SLOTID_WEAPON_REVOLVER_SCHOFIELD_BARREL` or (slot == `SLOTID_WEAPON_SHORTARM_BARREL_RIFLING` and weapon == `WEAPON_REVOLVER_SCHOFIELD`) then
        camera = { -0.1953, 0.1284, 0.1196, -21.1529, 0.0, -57.7269, 29.6817 }
    elseif slot == `SLOTID_WEAPON_REVOLVER_LEMAT_BARREL` or slot == `SLOTID_WEAPON_SHORTARM_BARREL_RIFLING` then
        camera = { -0.2102, 0.1404, 0.1218, -23.0238, 0.0, -54.2791, 43.9918 }
    elseif slot == `SLOTID_WEAPON_PISTOL_MAUSER_GRIP` or (gripPage and weapon == `WEAPON_PISTOL_MAUSER`) then
        camera = { 0.1413, 0.0152, 0.223, -48.7769, 0.0, -10.6247, 42.0591 }
    elseif gripPage and (weapon == `WEAPON_MELEE_KNIFE` or weapon == `WEAPON_MELEE_KNIFE_TRADER`) then
        camera = { 0.2597, 0.1672, 0.1918, -67.9896, 0.0, -2.1193, 42.0591 }
    elseif page == H_C2E995DB then
        camera = pickCamera(SHORT_ARM_PAGE_C2E995DB_CAMERAS, weapon, camera)
    elseif ((((((slot == `SLOTID_WEAPON_REVOLVER_CATTLEMAN_GRIP` or slot == `SLOTID_WEAPON_REVOLVER_DOUBLEACTION_GRIP`) or slot == `SLOTID_WEAPON_REVOLVER_SCHOFIELD_GRIP`) or slot == `SLOTID_WEAPON_REVOLVER_LEMAT_GRIP`) or slot == `SLOTID_WEAPON_PISTOL_SEMIAUTO_GRIP`) or slot == `SLOTID_WEAPON_PISTOL_VOLCANIC_GRIP`) or slot == `SLOTID_WEAPON_REVOLVER_NAVY_GRIP`) or gripPage then
        camera = { 0.1826, 0.0545, 0.2128, -52.836, 0.0, -7.647, 42.0591 }
    elseif slot == `SLOTID_WEAPON_PISTOL_MAUSER_SIGHT` then
        camera = { 0.4133, 0.2407, 0.1718, -31.9677, 62.7346, 89.109, 36.2665 }
    elseif slot == `SLOTID_WEAPON_PISTOL_SEMIAUTO_SIGHT` then
        camera = { 0.4776, 0.2229, 0.2122, -43.2181, 62.7346, 89.109, 36.2665 }
    elseif slot == `SLOTID_WEAPON_REVOLVER_CATTLEMAN_SIGHT` then
        camera = { 0.3238, 0.2338, 0.1973, -43.5019, 62.7346, 89.109, 36.2665 }
    elseif slot == `SLOTID_WEAPON_REVOLVER_SCHOFIELD_SIGHT` then
        camera = { 0.3371, 0.2419, 0.195, -39.506, 62.7346, 89.109, 36.2665 }
    elseif slot == `SLOTID_WEAPON_REVOLVER_LEMAT_SIGHT` then
        camera = { 0.0906, 0.4433, 0.1456, -32.079, -16.039, -148.0758, 24.8845 }
    elseif (slot == `SLOTID_WEAPON_REVOLVER_DOUBLEACTION_SIGHT` or slot == `SLOTID_WEAPON_PISTOL_VOLCANIC_SIGHT`) or page == H_E0EC0914 then
        camera = { 0.3702, 0.2059, 0.2075, -40.452, 62.7346, 82.1106, 36.2665 }
    elseif slot == `SLOTID_WEAPON_REVOLVER_NAVY_SIGHT` then
        camera = { 0.4034, 0.2424, 0.1623, -33.8631, 62.7346, 91.9936, 29.4903 }
    elseif page == H_BF5FE844 then
        camera = pickCamera(SHORT_ARM_PAGE_BF5FE844_CAMERAS, weapon, camera)
    elseif page == H_C12DE162 or page == H_0117CE34 then
        camera = pickCamera(SHORT_ARM_PAGE_C12DE162_0117CE34_CAMERAS, weapon, camera)
    elseif page == H_3805B66E then
        camera = pickCamera(SHORT_ARM_PAGE_3805B66E_CAMERAS, weapon, camera)
    elseif page == H_1783A2AF then
        camera = pickCamera(SHORT_ARM_PAGE_1783A2AF_CAMERAS, weapon, camera)
    elseif (page == H_60F1B556 or page == H_0105818A) or (detailPage and zoomHeld) then
        camera = pickCamera(SHORT_ARM_ZOOMED_60F1B556_0105818A_CAMERAS, weapon, camera)
    elseif page == H_3D4CF7C7 or page == H_45603FFC then
        camera = pickCamera(SHORT_ARM_PAGE_3D4CF7C7_45603FFC_CAMERAS, weapon, camera)
    elseif page == H_234CC183 then
        camera = pickCamera(SHORT_ARM_PAGE_234CC183_CAMERAS, weapon, camera)
    elseif page == H_465A466B then
        camera = { 0.307, 0.1439, 0.1992, -51.5828, 28.2729, 51.3715, 36.2788 }
    else
        camera = WeaponCameras.GetDefault(weapon)
        canZoomOut = false
    end

    return camera, canZoomOut
end

--- Picks the camera on a weapon being customized.
---@param weapon integer The weapon's hash.
---@param page integer? The menu's item database shop layout page key.
---@param component integer? The focused attachment's hash.
---@param zoomHeld boolean Whether the player holds Zoom.
---@return table camera { x, y, z, rx, ry, rz, fov }
---@return boolean canZoomOut Whether the camera is the attachment's own, so Zoom
--- shows (Zoom Out, or Zoom on the pages where it zooms in).
---@return boolean zoomsIn Whether Zoom zooms in rather than out.
function WeaponCameras.Pick(weapon, page, component, zoomHeld)
    weapon = toSigned(weapon)
    page = page and toSigned(page) or -1
    component = component and toSigned(component) or 0

    -- Pick the camera by the kind of weapon: a bow, a long arm or a short arm
    local detailPage = DETAIL_PAGES[page] == true
    local camera, canZoomOut
    if isTrue(IsWeaponBow(weapon)) then
        camera, canZoomOut = pickBowCamera(weapon, page)
    else
        local context = {
            weapon = weapon,
            page = page,
            component = component,
            slot = WeaponCameras.GetSlot(component),
            wrapped = isWrap(component),
            gripPage = GRIP_PAGES[page] == true,
            detailPage = detailPage,
            zoomHeld = zoomHeld,
        }
        if isTrue(IsWeaponTwoHanded(weapon)) or weapon == `WEAPON_SHOTGUN_SAWEDOFF` then
            camera, canZoomOut = pickLongArmCamera(context)
        else
            camera, canZoomOut = pickShortArmCamera(context)
        end
    end

    -- Fall back to the default where the game has none, and zoom out on Zoom
    if camera == nil or camera[7] == 0.0 or page == WEAPON_PAGE then
        return WeaponCameras.GetDefault(weapon), false, detailPage
    end

    if canZoomOut and zoomHeld and not detailPage then
        return WeaponCameras.GetDefault(weapon), true, detailPage
    end

    return camera, canZoomOut, detailPage
end
