-- The roles' toasts: the player reached a rank in a role, as the game's rank-up
-- toast. Using the toast's prompt launches the role progression app, and the feed
-- sends the toast's hash and rank on the app's channel, so the app opens on that
-- role's page

local Util <const> = NativeLib.Util
local Feed <const> = NativeLib.Feed
local Text <const> = NativeLib.Text
local State <const> = NativeRoles.State
local Config <const> = NativeRoles.Config
local Texts <const> = NativeRoles.Texts
local Styles <const> = NativeRoles.Styles

---@class Toasts
---@field rankUpId integer? The feed id of the last rank-up toast, which a newer
--- one replaces.
local Toasts = {
    rankUpId = nil,
}
NativeRoles.Toasts = Toasts

-- The UI app and channel, and the start of the hash a rank-up toast sends on it,
-- which the role's id follows
local APP <const> = "role_progression"
local CHANNEL <const> = "ui_event_channel_role_progression"
Toasts.RANK_UP = "NATIVE_ROLES_RANK_UP:"

-- The launcher entry the toasts' prompt opens the app with, the resource's own
local ENTRY <const> = "default"

-- The icon of a role without a style's, as the game's rank-up toasts have one for
-- each role
local DEFAULT_ICON <const> = { Styles.TOAST_DICT, "MP_ROLES_TRADER" }

--- Finds the role a toast's hash is for.
---@param hash integer The hash the toast sent, unsigned.
---@return string? roleId
function Toasts.FindRole(hash)
    for _, role in ipairs(State.roles) do
        if Util.ToUnsigned(joaat(Toasts.RANK_UP .. role.id)) == hash then return role.id end
    end
end

--- Shows the toast for a rank the player reached in a role, in place of the last
--- one.
---@param role table The role.
---@param rank integer The rank.
function Toasts.RankUp(role, rank)
    if not Config.toasts.rankUp then return end

    local title = Texts.GetRoleText(role, "rankUp")
    local sound = Config.sounds.toast
    local style = Styles.Get(role.style or nil)
    Feed.Remove(Toasts.rankUpId)
    Toasts.rankUpId = Feed.PostToast({
        title = title and Text.ToString(title) or Texts.Get("toasts.rankUpTitle", {
            name = Texts.GetName(role),
        }),
        text = Texts.Fill(Text.GetGameText("RP_RANK_UP_DESC"), rank),
        icon = style and style.toastIcon or DEFAULT_ICON,
        sound = sound and { name = sound[1], soundSet = sound[2] } or false,
        app = APP,
        entry = ENTRY,
        channel = CHANNEL,
        hash = Toasts.RANK_UP .. role.id,
        int = rank,
    })
end
