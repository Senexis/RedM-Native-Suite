-- The pass's toasts: a new pass started, and the player reached a rank, shown
-- when a resource asks. Using a toast's prompt launches the rewards app, and the
-- feed sends the toast's hash and rank on the app's channel, so the page opens on
-- that rank

local Feed <const> = NativeLib.Feed
local Text <const> = NativeLib.Text
local State <const> = NativeRewards.State
local Config <const> = NativeRewards.Config
local Texts <const> = NativeRewards.Texts

---@class Toasts
---@field rankUpId integer? The feed id of the last rank-up toast, which a newer
--- one replaces.
local Toasts = {
    rankUpId = nil,
}
NativeRewards.Toasts = Toasts

-- The UI app and channel, and the hashes the toasts send on it
local APP <const> = "rewards"
local CHANNEL <const> = "ui_event_channel_rewards"
Toasts.NEW_PASS = "NATIVE_REWARDS_NEW_PASS"
Toasts.RANK_UP = "NATIVE_REWARDS_RANK_UP"

--- Shows one of the pass's toasts, in the pass's color.
---@param text string The toast's text.
---@param entry string? The app's entry the toast's prompt opens.
---@param hash string The hash the toast sends.
---@param rank integer? The rank it sends.
---@return integer id The feed message's id.
local function post(text, entry, hash, rank)
    local pass = State.pass
    local icon = pass.toastImage
    local sound = Config.sounds.toast

    return Feed.PostToast({
        title = ("~%s~%s~s~"):format(pass.color, Text.ToString(pass.name)),
        text = text,
        icon = { icon[1], icon[2], pass.color },
        sound = sound and { name = sound[1], soundSet = sound[2] } or false,
        app = APP,
        entry = entry,
        channel = CHANNEL,
        hash = hash,
        int = rank or 0,
    })
end

--- Shows the toast for a pass that just started.
---@param options table text (the toast's text), page (the VIP page its prompt
--- opens: "vip", "buy" or "info"; the season page when nil).
---@return boolean shown
function Toasts.NewPass(options)
    if not State.pass then return false end

    local values = Texts.GetValues(State.pass)
    post(Texts.Pick(options.text, "toasts.newPass", values), State.ENTRIES[options.page], Toasts.NEW_PASS)
    return true
end

--- Shows the toast for a rank the player reached, in place of the last one.
---@param rank integer The rank.
---@param options table text: the toast's text.
---@return boolean shown
function Toasts.RankUp(rank, options)
    if not State.pass then return false end

    Feed.Remove(Toasts.rankUpId)
    Toasts.rankUpId = post(
        Texts.Pick(options.text, "toasts.rankUp", {
            rank = rank,
        }),
        nil,
        Toasts.RANK_UP,
        rank
    )
    return true
end
