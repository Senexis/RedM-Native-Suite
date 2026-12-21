-- The HUD's parts written as the fields the game's UI files read: the central
-- block under centralInfoDatastore and the top right corner's lines under
-- helperTextfields. Bind keeps what each field last held, so a rewrite only
-- writes what changed, and only the parts the layout shows get fields at all

local Util <const> = NativeLib.Util
local Databinding <const> = NativeLib.Natives.Databinding
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Screens <const> = NativeLib.Screens
local State <const> = NativeHud.State
local Config <const> = NativeHud.Config

---@class Render
---@field version integer Bumped on every write, so a texture wait skips old HUDs.
local Render = { version = 0 }
NativeHud.Render = Render

local ROOT <const> = "centralInfoDatastore"
local CORNER <const> = "helperTextfields"

-- The game's defaults, as its scripts add the fields
local WHITE <const> = "COLOR_PURE_WHITE"
local SIDE_COLORS <const> = { left = "COLOR_BLUE", right = "COLOR_RED" }
local SCORE_TEXT_COLOR <const> = "COLOR_BLACK"
local OVERLAY_IMAGE <const> = { "scoretimer_textures", "SCORETIMER_GENERIC_CROSS" }

--- Gets a color's hash from its name or hash.
---@param color any A color name such as "COLOR_BLUE", a hash, or nil.
---@param default string The color when none is given.
---@return integer hash
local function getColor(color, default)
    if type(color) == "number" then return color end
    return Util.GetHash(color or default)
end

-- The owner of the HUD being written, so a text's warning goes to its debug mode
local textOwner = nil

--- Gets the string a game text key shows, or the key itself when its mission
--- text database isn't loaded (e.g. GEIRON_RACE_GO in geironmp).
---@param key string|integer The label key or its hash.
---@param owner string? Who set the text, for the warning.
---@return string text
local function getGameText(key, owner)
    local text = Text.GetGameString(key)
    if text then return text end

    Util.DebugWarn(owner, "A HUD text's game label has no text loaded (it may belong to a mission's text database), so its key shows instead:", { { "Label", tostring(key) } }, "label:" .. tostring(key))
    return tostring(key)
end

--- Gets the string a text value shows.
---@param value any A string, a number, a text value or { gameText = key }.
---@param owner string? Who set the text; the HUD being written when nil.
---@return string text
local function getText(value, owner)
    if type(value) == "table" and value.gameText then
        return getGameText(value.gameText, owner or textOwner)
    end
    if type(value) == "number" then return Format.Number(value) end
    return Text.ToString(value or "")
end
Render.GetText = getText

--- Checks whether an image's dictionary is loaded, asking for it when it isn't.
--- Images whose dictionary doesn't exist are warned about once, in debug mode.
---@param owner string The HUD's owner, for the warning.
---@param image table? { dictionary, texture }.
---@param pending table<string, true> Collects the dictionaries still loading.
---@return boolean ready
local function isImageReady(owner, image, pending)
    if not image then return false end

    local dict = image[1]
    if not Bind.DoesDictExist(dict) then
        Util.DebugWarn(owner, "A HUD icon's texture dictionary doesn't exist, so the icon is left empty:", { { "Dictionary", dict } }, "dict:" .. dict)
        return false
    end

    if Bind.IsDictReady(dict) then return true end

    pending[dict] = true
    return false
end

--- Writes an image's dictionary and texture fields, or empty ones while it can't
--- show.
---@param path string The container's path.
---@param dictField string The dictionary's field.
---@param textureField string The texture's field.
---@param image table? { dictionary, texture }.
---@param ready boolean Whether the image can show.
local function writeImage(path, dictField, textureField, image, ready)
    Bind.Set(path .. "." .. dictField, "raw", ready and image[1] or "")
    Bind.Set(path .. "." .. textureField, "raw", ready and image[2] or "")
end

--- Writes one meter or avatar (meter0.., dynamicIcon0..).
---@param owner string The HUD's owner.
---@param path string The container's path.
---@param meter table|nil The meter's keys, or nil to hide it.
---@param hasRing boolean Whether it is a meter (with a ring), not an avatar.
---@param pending table<string, true> Collects the dictionaries still loading.
local function writeMeter(owner, path, meter, hasRing, pending)
    Bind.Set(path .. ".visible", "bool", meter ~= nil)
    if not meter then return end

    if hasRing then
        Bind.Set(path .. ".enabled", "int", meter.dimmed and 0 or 1)
        Bind.Set(path .. ".meterVisible", "bool", meter.value ~= nil)
        Bind.Set(path .. ".meterValue", "float", Util.Clamp(meter.value or 0, 0, 1))
        Bind.Set(path .. ".meterColor", "hash", getColor(meter.color, WHITE))
        Bind.Set(path .. ".meterThirdsVisible", "bool", meter.thirds == true)
        Bind.Set(path .. ".showPulse", "bool", meter.pulse == true)
    end

    writeImage(path, "txd", "txn", meter.icon, isImageReady(owner, meter.icon, pending))
    Bind.Set(path .. ".imgColor", "hash", getColor(meter.iconColor, WHITE))
    Bind.Set(path .. ".iconEnabled", "int", meter.iconDimmed and 0 or 1)
    Bind.Set(path .. ".isIconBackgroundVisible", "bool", meter.iconBackground == true)

    local alternate = meter.alternateIcon
    local alternateReady = isImageReady(owner, alternate, pending)
    Bind.Set(path .. ".showAlternateIcons", "bool", alternateReady)
    writeImage(path, "secondaryTxd", "secondaryTxn", alternate, alternateReady)
    Bind.Set(path .. ".secondaryImgColor", "hash", getColor(meter.alternateIconColor, WHITE))

    local overlay = meter.overlay or nil
    if overlay == true then
        overlay = OVERLAY_IMAGE
    end
    local overlayReady = isImageReady(owner, overlay, pending)
    Bind.Set(path .. ".overlayVisible", "bool", overlayReady)
    writeImage(path, "overlayTxd", "overlayTxn", overlay, overlayReady)
    Bind.Set(path .. ".overlayColor", "hash", getColor(meter.overlayColor or meter.color, WHITE))

    -- The text sits where the icon does, so it shows only without an icon
    Bind.Set(path .. ".text", "raw", (meter.icon or alternate) and "" or getText(meter.text))
    Bind.Set(path .. ".showBlinkIcon", "bool", meter.blink == true)
end

local TIMER_FIELD <const> = ROOT .. ".timerString"
local MESSAGE_FIELD <const> = ROOT .. ".timerMessageString"

--- Writes the timer's or the message's line. The other line is force-written
--- empty each time, since the game otherwise shows it again.
---@param path string The line's field.
---@param text string Its text; empty to clear it.
---@param other string The other line's field.
local function writeLine(path, text, other)
    if text ~= "" and Bind.fields[path] ~= text then
        Bind.ForceSet(other, "raw", "")
    end

    Bind.Set(path, "raw", text)
end

--- Writes the timer's text and the message, with their colors. While a message
--- shows, the timer's text is left empty, as the game's scripts do.
---@param hud table The HUD.
function Render.WriteTimer(hud)
    textOwner = hud.owner
    local timer = hud.parts.timer
    local message = hud.parts.message
    local timerText = ""
    local messageText = ""
    local low = false
    if message then
        messageText = getText(message.text)
    elseif timer then
        local text
        text, low = NativeHud.Timer.GetText(timer)
        timerText = getText(text)
    end

    writeLine(TIMER_FIELD, timerText, MESSAGE_FIELD)
    writeLine(MESSAGE_FIELD, messageText, TIMER_FIELD)
    Bind.Set(ROOT .. ".isTimerLow", "bool", low)
    Bind.Set(ROOT .. ".isTimerMessageLow", "bool", message ~= nil and message.low == true)
end

--- Writes the 3-2-1 countdown's trigger.
---@param shown boolean Whether it plays.
function Render.WriteCountdown(shown)
    Bind.Set(ROOT .. ".countDownTimer.isVisible", "bool", shown)
end

-- The match screens' containers; the countdown splash shares its container with
-- the generic MP HUD's countdown circle
local SPLASH <const> = "MPCountdown"
local TRANSITION <const> = "transitionData"
local COMPLETION <const> = "MPLobbiesTransition"
local CORONA <const> = "CoronaTitle"

-- The match screens whose fields were written, so a HUD that never shows one adds
-- none of its fields
local written = {}

-- Where the transitions flow is entered: the transition screens from its root,
-- match completion from its older part. The lobby transitions flow has no entry
-- points
local TRANSITION_ENTRY <const> = `transition_root`
local COMPLETION_ENTRY <const> = `legacy`
local LOBBY_ENTRY <const> = 0

--- Writes the text the countdown splash, circle and lobby countdown share, and
--- shows or hides the splash and circle. The splash's text wins, then the circle's.
---@param splash table? The splash part, or nil for none.
---@param circle table? The circle part, or nil for none.
---@param countdown any The lobby countdown's text, or nil while it isn't shown.
local function writeSplash(splash, circle, countdown)
    local shown = splash or circle
    if shown or countdown ~= nil or written.splash then
        written.splash = true
        local text = ""
        if shown then
            text = getText(shown.text)
        elseif countdown ~= nil then
            text = getText(countdown)
        end

        Bind.Set(SPLASH .. ".Timer", "raw", text)
    end

    if circle or written.circle then
        written.circle = true
        Bind.Set(SPLASH .. ".showTimer", "bool", circle ~= nil)
    end

    NativeHud.Overlays.Set("splash", splash and `COUNTDOWN` or nil)
end

--- Writes the game mode card's fields: its description, icon and full-screen
--- background, hidden while it has none or its dictionary loads.
---@param values table The transition part's values.
---@param pending table<string, true> Collects the dictionaries still loading.
local function writeModeCard(values, pending)
    local background = values.modeBackground
    if background then
        background = { background.dict or background[1], background.texture or background[2] }
    end

    local backgroundReady = isImageReady(textOwner, background, pending)
    Bind.Set(COMPLETION .. ".ScreenDescription", "raw", getText(values.modeDescription))
    Bind.Set(COMPLETION .. ".ScreenIcon", "raw", values.modeIcon or "")
    writeImage(COMPLETION, "ScreenBackgroundTXD", "ScreenBackground", background, backgroundReady)
    Bind.Set(COMPLETION .. ".ScreenBackgroundVisible", "bool", backgroundReady)
end

--- Puts the wanted transition or lobby screen on screen, or takes them off. A part
--- without a screen fills the fields but shows nothing.
---@param screen string? The part's screen, such as "matchCompletion".
local function setTransitionScreens(screen)
    -- Match completion takes `next` from the legacy part's host scene to its card;
    -- the lobby's screens take their link from the lobby flow's host scene
    local lobbyLink = screen and NativeHud.Overlays.LOBBY_LINKS[screen]
    local link = screen and NativeHud.Overlays.TRANSITION_LINKS[screen]
    NativeHud.Overlays.Set("lobby", lobbyLink and LOBBY_ENTRY or nil, lobbyLink)
    if screen == "matchCompletion" then
        NativeHud.Overlays.Set("transition", COMPLETION_ENTRY, link)
    elseif link then
        NativeHud.Overlays.Set("transition", TRANSITION_ENTRY, link)
    else
        NativeHud.Overlays.Set("transition", nil)
    end
end

--- Writes every field the transition screens read and puts the wanted screen on
--- or off screen.
---@param transition table? The transition part, or nil for none.
---@param pending table<string, true> Collects the dictionaries still loading.
local function writeTransition(transition, pending)
    if not transition and not written.transition then
        NativeHud.Overlays.Set("transition", nil)
        NativeHud.Overlays.Set("lobby", nil)
        return
    end

    -- Write the header, team and key player fields
    written.transition = true
    local values = transition or {}
    local info = values.info or {}
    local keyPlayers = values.keyPlayers or {}
    Bind.Set(TRANSITION .. ".showTransitionScreen", "bool", transition ~= nil and values.visible ~= false)
    Bind.Set(TRANSITION .. ".gamerTag", "raw", getText(values.gamerTag))
    Bind.Set(TRANSITION .. ".gamerTagColor", "int", getColor(values.gamerTagColor, WHITE))
    Bind.Set(TRANSITION .. ".teamName", "raw", getText(values.teamName))
    Bind.Set(TRANSITION .. ".teamNameColor", "int", getColor(values.teamNameColor, WHITE))
    Bind.Set(TRANSITION .. ".mvpTitle", "raw", getText(values.mvpTitle))
    for index = 1, 4 do
        local player = keyPlayers[index] or {}
        Bind.Set(TRANSITION .. ".info" .. (index - 1), "raw", getText(info[index]))
        Bind.Set(TRANSITION .. ".nameKeyPlayer" .. (index - 1), "raw", getText(player.name))
        Bind.Set(TRANSITION .. ".colorKeyPlayer" .. (index - 1), "int", getColor(player.color, WHITE))
        Bind.Set(TRANSITION .. ".styleKeyPlayer" .. (index - 1), "raw", getText(player.style))
    end

    -- Write the headings, the body and the completion titles
    Bind.Set(TRANSITION .. ".largeHeader", "raw", getText(values.largeHeader))
    Bind.Set(TRANSITION .. ".subHeader", "raw", getText(values.subHeader))
    Bind.Set(TRANSITION .. ".body", "raw", getText(values.body))
    Bind.Set(COMPLETION .. ".ScreenTitle", "raw", getText(values.completionTitle))
    Bind.Set(COMPLETION .. ".ScreenSubtitle", "raw", getText(values.completionSubtitle))

    -- Write the game mode card, then put the wanted screen on screen
    writeModeCard(values, pending)
    setTransitionScreens(values.screen)
end

--- Writes the corona title card's two lines and loads it or lets it go.
---@param corona table? The corona part, or nil for none.
local function writeCorona(corona)
    if corona or written.corona then
        written.corona = true
        local values = corona or {}
        local gameMode = values.gameMode
        if type(gameMode) == "table" and gameMode.gameText then
            gameMode = Text.GetGameText(gameMode.gameText)
        end

        -- The mode's name is read as a text key, the line under it as plain text
        Bind.Set(CORONA .. ".GameModeText", "label", Bind.GetLabel(gameMode))
        Bind.Set(CORONA .. ".PlayerCountText", "raw", getText(values.playerCount))
    end

    NativeHud.Overlays.Set("corona", corona and `MP_PLAYLIST_SERIES` or nil)
end

-- The capitale counter's text, a string at the datastore's root that the generic
-- MP HUD reads, and the game's icon beside it
local CAPITALE_FIELD <const> = "capitaleHudValue"
local CAPITALE_DICT <const> = "inventory_items_mp"

-- The capitale text's field entry, added once and then written in place as the
-- game's scripts do, the text it holds, and whether this resource turned the
-- counter's HUD context on
local capitale = {
    entry = nil,
    text = nil,
    context = false,
}

--- Writes the capitale counter's text, adding its field the first time.
---@param text string
local function writeCapitaleText(text)
    if capitale.text == text then return end

    if capitale.entry and Databinding.IsEntryValid(capitale.entry) then
        Databinding.WriteDataString(capitale.entry, text)
    else
        capitale.entry = Databinding.AddDataStringFromPath("", CAPITALE_FIELD, text)
    end

    capitale.text = text
end

--- Writes the capitale counter's text and shows or hides it, asking for its
--- icon's dictionary while it shows.
---@param part table? The capitale part, or nil for none.
---@param pending table<string, true> Collects the dictionaries still loading.
local function writeCapitale(part, pending)
    if part or capitale.entry then
        writeCapitaleText(part and getText(part.text) or "")
    end

    if part and Bind.DoesDictExist(CAPITALE_DICT) and not Bind.IsDictReady(CAPITALE_DICT) then
        pending[CAPITALE_DICT] = true
    end

    Screens.SetHudContext(capitale, Config.capitaleContext, part ~= nil)
end

--- Writes the scores' two sides.
---@param scores table The scores part, empty for none.
local function writeScores(scores)
    Bind.Set(ROOT .. ".score.visible", "bool", scores.left ~= nil or scores.right ~= nil)
    for _, side in ipairs({ "left", "right" }) do
        local score = scores[side]
        local path = ROOT .. ".score." .. side .. "Score"
        Bind.Set(path .. "Visible", "bool", score ~= nil)
        if score then
            Bind.Set(path, "raw", getText(score.value or 0))
            Bind.Set(path .. "Color", "hash", getColor(score.color, SIDE_COLORS[side]))
            Bind.Set(path .. "TextColor", "hash", getColor(score.textColor, SCORE_TEXT_COLOR))
        end
    end
end

--- Writes the tug bar's two sides.
---@param tug table? The tug part, or nil for none.
local function writeTug(tug)
    Bind.Set(ROOT .. ".fistingMeter.visible", "bool", tug ~= nil)
    Bind.Set(ROOT .. ".fistingMeter.isVisible", "bool", tug ~= nil)
    if not tug then return end

    for _, side in ipairs({ "left", "right" }) do
        local bar = tug[side] or {}
        local field = side == "left" and "Left" or "Right"
        Bind.Set(ROOT .. ".fistingMeter.set" .. field .. "Meter", "int", Util.Clamp(bar.value or 0, 0, 100))
        Bind.Set(ROOT .. ".fistingMeter.set" .. field .. "MeterColor", "hash", getColor(bar.color, SIDE_COLORS[side]))
    end
end

--- Writes the corner's two lines.
---@param corner table The corner part: its lines by index.
local function writeCorner(corner)
    for index = 1, 2 do
        local line = corner[index]
        Bind.Set(CORNER .. ".rawLabel" .. (index - 1), "raw", line and getText(line.label) or "")
        Bind.Set(CORNER .. ".rawValue" .. (index - 1), "raw", line and getText(line.value) or "")
    end
end

--- Writes every field of a HUD's layout. Icons still loading stay empty until
--- their dictionaries load or Config.dictTimeoutMs passes.
---@param hud table The HUD: { id, owner, entry, parts }.
function Render.Apply(hud)
    Render.version = Render.version + 1
    local version = Render.version
    local layout = State.GetLayoutParts(hud.entry)
    local parts = hud.parts
    local pending = {}
    textOwner = hud.owner

    Bind.Set(ROOT .. ".isVisible", "bool", hud.entry ~= nil)

    if layout.timer then
        Render.WriteTimer(hud)
    end

    if layout.scores then
        writeScores(parts.scores or {})
    end

    if layout.tug then
        writeTug(parts.tug)
    end

    if layout.wrongWay then
        Bind.Set(ROOT .. ".wrongWay.isVisible", "bool", parts.wrongWay == true)
    end

    for index = 1, layout.meters or 0 do
        writeMeter(hud.owner, ROOT .. ".meter" .. (index - 1), parts.meters[index], true, pending)
    end

    for index = 1, layout.avatars or 0 do
        writeMeter(hud.owner, ROOT .. ".dynamicIcon" .. (index - 1), parts.avatars[index], false, pending)
    end

    -- The corner shows with any layout, and without one
    writeCorner(parts.corner)

    -- The countdown circle and the match screens show with any layout, and without
    -- one
    local transition = parts.transition
    writeSplash(parts.splash, parts.circle, transition and transition.screen == "countdown" and (transition.countdown or "") or nil)
    writeTransition(transition, pending)
    writeCorona(parts.corona)
    writeCapitale(parts.capitale, pending)

    if next(pending) then
        CreateThread(function()
            Bind.WaitForDicts(pending, Config.dictTimeoutMs)
            if Render.version == version and State.current == hud then
                Render.Apply(hud)
            end
        end)
    end
end

--- Writes every part of a HUD's layout back to hidden, so the next HUD never
--- shows its values.
---@param hud table The HUD.
function Render.Clear(hud)
    Render.version = Render.version + 1
    local cleared = {
        id = hud.id,
        owner = hud.owner,
        entry = hud.entry,
        parts = State.NewParts(),
    }
    Render.Apply(cleared)
    Render.WriteCountdown(false)
    Bind.Set(ROOT .. ".isVisible", "bool", false)
end
