-- The game's five roles, which a role can take its texts and pictures from with
-- style: the name, description and tooltip of its card, its card's picture and
-- rank badge, and the title and icon of its rank-up toast. And the game's names of
-- the tabs (tiers) and their kits, by tab

local Text <const> = NativeLib.Text

---@class Styles
local Styles = {}
NativeRoles.Styles = Styles

-- The dictionary the role cards' pictures and badges are in
Styles.DICT = "pm_roles_mp_index"

-- The dictionary the rank-up toasts' icons are in
Styles.TOAST_DICT = "toasts_mp_generic"

-- The game's roles, by the style name a role uses
local STYLES <const> = {
    trader = {
        name = Text.GetGameText("RP_ROLE_TRADER"),
        description = Text.GetGameText("RP_RS_TRADER_DESCRIPTION"),
        tooltip = Text.GetGameText("RP_RS_TRADER_TOOLTIP"),
        rankUp = Text.GetGameText("RP_RANK_UP_TITLE_TRADER"),
        image = { Styles.DICT, "MP_ROLES_OVERVIEW_TRADER" },
        badge = { Styles.DICT, "MP_ROLES_TRADER_TIER" },
        toastIcon = { Styles.TOAST_DICT, "MP_ROLES_TRADER" },
    },
    bountyHunter = {
        name = Text.GetGameText("RP_ROLE_BOUNTY_HUNTER"),
        description = Text.GetGameText("RP_RS_BOUNTY_HUNTER_DESCRIPTION"),
        tooltip = Text.GetGameText("RP_RS_BOUNTY_HUNTER_TOOLTIP"),
        rankUp = Text.GetGameText("RP_RANK_UP_TITLE_BOUNTY_HUNTER"),
        image = { Styles.DICT, "MP_ROLES_OVERVIEW_BOUNTY_HUNTER" },
        badge = { Styles.DICT, "MP_ROLES_BOUNTY_HUNTER_TIER" },
        toastIcon = { Styles.TOAST_DICT, "MP_ROLES_BOUNTY_HUNTER" },
    },
    collector = {
        name = Text.GetGameText("RP_ROLE_COLLECTOR"),
        description = Text.GetGameText("RP_RS_COLLECTOR_DESCRIPTION"),
        tooltip = Text.GetGameText("RP_RS_COLLECTOR_TOOLTIP"),
        rankUp = Text.GetGameText("RP_RANK_UP_TITLE_COLLECTOR"),
        image = { Styles.DICT, "MP_ROLES_OVERVIEW_COLLECTOR" },
        badge = { Styles.DICT, "MP_ROLES_COLLECTOR_TIER" },
        toastIcon = { Styles.TOAST_DICT, "MP_ROLES_COLLECTOR" },
    },
    moonshiner = {
        name = Text.GetGameText("RP_ROLE_MOONSHINER"),
        description = Text.GetGameText("RP_RS_MOONSHINER_DESCRIPTION"),
        tooltip = Text.GetGameText("RP_RS_MOONSHINER_TOOLTIP"),
        rankUp = Text.GetGameText("RP_RANK_UP_TITLE_MOONSHINER"),
        image = { Styles.DICT, "MP_ROLES_OVERVIEW_MOONSHINER" },
        badge = { Styles.DICT, "MP_ROLES_MOONSHINER_TIER" },
        toastIcon = { Styles.TOAST_DICT, "MP_ROLES_MOONSHINER" },
    },
    naturalist = {
        name = Text.GetGameText("RP_ROLE_NATURALIST"),
        description = Text.GetGameText("RP_RS_NATURALIST_DESCRIPTION"),
        tooltip = Text.GetGameText("RP_RS_NATURALIST_TOOLTIP"),
        rankUp = Text.GetGameText("RP_RANK_UP_TITLE_NATURALIST"),
        image = { Styles.DICT, "MP_ROLES_OVERVIEW_NATURALIST" },
        badge = { Styles.DICT, "MP_ROLES_NATURALIST_TIER" },
        toastIcon = { Styles.TOAST_DICT, "MP_ROLES_NATURALIST" },
    },
}

-- The game's tiers, one for each tab of five ranks, and their kits
local TIERS <const> = {
    Text.GetGameText("RP_ROLE_SUBGROUP_NOVICE"),
    Text.GetGameText("RP_ROLE_SUBGROUP_PROMISING"),
    Text.GetGameText("RP_ROLE_SUBGROUP_ESTABLISHED"),
    Text.GetGameText("RP_ROLE_SUBGROUP_DISTINGUISHED"),
    Text.GetGameText("RP_ROLE_SUBGROUP_VETERAN"),
    Text.GetGameText("RP_ROLE_SUBGROUP_PRESTIGIOUS"),
}
local KITS <const> = {
    Text.GetGameText("RP_NOVICE_KIT"),
    Text.GetGameText("RP_PROMISING_KIT"),
    Text.GetGameText("RP_ESTABLISHED_KIT"),
    Text.GetGameText("RP_DISTINGUISHED_KIT"),
    Text.GetGameText("RP_VETERAN_KIT"),
    Text.GetGameText("RP_PRESTIGIOUS_KIT"),
}

--- Checks whether a name is one of the game's roles.
---@param name any The style's name.
---@return boolean
function Styles.Has(name)
    return type(name) == "string" and STYLES[name] ~= nil
end

--- Gets the style names, sorted, for a problem's text.
---@return string[] names
function Styles.GetNames()
    local names = {}
    for name in pairs(STYLES) do
        names[#names + 1] = name
    end

    table.sort(names)
    return names
end

--- Gets what one of the game's roles shows.
---@param name string? The style's name.
---@return table? style name, description, tooltip, rankUp (game texts), image,
--- badge and toastIcon ({ dictionary, texture }).
function Styles.Get(name)
    return name and STYLES[name] or nil
end

--- Gets the game's name of a tab's tier, such as Novice.
---@param tab integer The tab, from 1.
---@return table? text Nil past the game's six tiers.
function Styles.GetTier(tab)
    return TIERS[tab]
end

--- Gets the game's name of a tab's kit, such as Novice Kit.
---@param tab integer The tab, from 1.
---@return table? text Nil past the game's six tiers.
function Styles.GetKit(tab)
    return KITS[tab]
end
