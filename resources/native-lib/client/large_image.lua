-- The large picture behind a page of the game's progression screens (the season
-- pass, the role pages), faded as the game's scripts fade it: the old picture
-- fades out, the new one's dictionary loads after a short wait (so moving quickly
-- over items doesn't load each one), then it fades in. The page's three fields
-- hold the texture, dictionary and alpha (0-100)

local Bind <const> = NativeLib.Bind

---@class NativeLibLargeImage
local LargeImage = {}
NativeLib.LargeImage = LargeImage

-- How long the picture fades in and out, and how long a new one waits before its
-- dictionary loads, as the game's scripts have them; a shorter wait asks the
-- game for many dictionaries at once
local FADE_IN_S <const> = 0.15
local FADE_OUT_S <const> = 0.15
local LOAD_DELAY_S <const> = 0.3

-- The steps a picture goes through
local IDLE <const> = "idle"
local FADING_OUT <const> = "fadingOut"
local WAITING <const> = "waiting"
local LOADING <const> = "loading"
local FADING_IN <const> = "fadingIn"

---@class LargeImage
---@field nameField string The texture name field's path.
---@field dictField string The dictionary field's path.
---@field alphaField string The alpha field's path.
local Image = {}
Image.__index = Image

--- Checks whether two pictures are the same.
---@param left table?
---@param right table?
---@return boolean
local function isSame(left, right)
    if left == nil or right == nil then return left == right end
    return left[1] == right[1] and left[2] == right[2]
end

--- Creates the large picture of a page.
---@param container string The container that holds the fields, such as
--- "season_rewards_data.progressPage".
---@param fields table? The fields' names: name, dict and alpha; largeTextureName,
--- largeTextureTxd and largeTextureAlpha by default.
---@return LargeImage image
function LargeImage.New(container, fields)
    fields = fields or {}
    local image = setmetatable({
        nameField = container .. "." .. (fields.name or "largeTextureName"),
        dictField = container .. "." .. (fields.dict or "largeTextureTxd"),
        alphaField = container .. "." .. (fields.alpha or "largeTextureAlpha"),
        step = IDLE,
        wanted = nil,
        shown = nil,
        alpha = 0,
        waitedS = 0,
    }, Image)

    return image
end

--- Writes the picture's alpha, 0-100.
---@param value number The alpha.
function Image:SetAlpha(value)
    self.alpha = math.max(0, math.min(100, value))
    Bind.Set(self.alphaField, "int", math.ceil(self.alpha))
end

--- Asks for a picture to show, or none.
---@param picture table? { dictionary, texture }.
function Image:Show(picture)
    self.wanted = picture
end

--- Takes the picture off at once and forgets it, as when the page closes.
function Image:Reset()
    if self.shown and not isSame(self.shown, self.wanted) then
        SetStreamedTxdAsNoLongerNeeded(self.shown[1])
    end

    self.step = IDLE
    self.wanted = nil
    self.shown = nil
    self.waitedS = 0
    Bind.Set(self.nameField, "hash", 0)
    Bind.Set(self.dictField, "hash", 0)
    self:SetAlpha(0)
end

--- Moves the picture one frame on.
function Image:Update()
    local frameS = GetFrameTime()
    local step = self.step

    if step == IDLE then
        if not isSame(self.shown, self.wanted) then
            self.step = FADING_OUT
        end
    elseif step == FADING_OUT then
        self:SetAlpha(self.alpha - frameS / FADE_OUT_S * 100)
        if self.alpha > 0 then return end

        Bind.Set(self.nameField, "hash", 0)
        Bind.Set(self.dictField, "hash", 0)
        if self.shown and not isSame(self.shown, self.wanted) then
            SetStreamedTxdAsNoLongerNeeded(self.shown[1])
        end

        self.shown = self.wanted
        self.waitedS = 0
        self.step = self.shown and WAITING or IDLE
    elseif not isSame(self.shown, self.wanted) then
        self.step = FADING_OUT
    elseif step == WAITING then
        self.waitedS = self.waitedS + frameS
        if self.waitedS >= LOAD_DELAY_S then
            self.step = LOADING
        end
    elseif step == LOADING then
        if not Bind.DoesDictExist(self.shown[1]) then
            self.step = IDLE
            return
        end

        if not Bind.IsDictReady(self.shown[1]) then return end

        Bind.Set(self.nameField, "hash", self.shown[2])
        Bind.Set(self.dictField, "hash", self.shown[1])
        self.step = FADING_IN
    elseif step == FADING_IN then
        self:SetAlpha(self.alpha + frameS / FADE_IN_S * 100)
        if self.alpha >= 100 then
            self.step = IDLE
        end
    end
end
