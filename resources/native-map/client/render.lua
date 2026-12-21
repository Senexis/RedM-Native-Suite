-- Writing what the map shows into the game's databinding, where the map's own
-- script writes it: the MapFocus list with its footer and cursor tag, the one card
-- in that list, and the job card's stickers

local Text <const> = NativeLib.Text
local Databinding <const> = NativeLib.Natives.Databinding
local Bind <const> = NativeLib.Bind
local Towns <const> = NativeMap.Towns
local CardTypes <const> = NativeMap.CardTypes

---@class Render
local Render = {}
NativeMap.Render = Render

-- The list the card panel builds its card from, and the card's container in it
local LIST <const> = "MapFocus"
local CARD <const> = "MapFocus.BLIP"

-- The job card's sticker containers, in the order a card's stickers fill them
local STICKERS <const> = { "StickerA", "StickerB" }

-- The job card's prompt text when the card gives none: the game's
local DEFAULT_PROMPT <const> = Text.GetGameText("START_MATCHMAKING")

Bind.MarkList(LIST)

--- Fills a card's keys from the game's town card, keeping the keys the card gives
--- itself.
---@param definition table The card, its keys checked.
---@return table card
function Render.Resolve(definition)
    local town = definition.town and Towns[definition.town]
    if not town then return definition end

    local key = Towns:GetKey(town)
    local picture = Towns:GetPicture(town)
    local card = {
        type = "town",
        title = Text.GetGameText(key),
        subtitle = Text.GetGameText(Towns:GetDistrict(town)),
        description = Text.GetGameText(("MAP_CARD_%s_DESC"):format(key)),
        image = { picture, picture },
    }

    for field, value in pairs(definition) do
        card[field] = value
    end

    return card
end

--- Gets the texture dictionary a card's picture needs.
---@param definition table The card, its keys checked.
---@return string? dict
function Render.GetDict(definition)
    return (Bind.ReadImage(Render.Resolve(definition).image))
end

--- Writes the stickers of a job card, or hides both.
---@param stickers string[]? The stamps, or nil to hide them.
local function writeStickers(stickers)
    for index, container in ipairs(STICKERS) do
        local stamp = stickers and stickers[index]
        if stamp then
            Bind.Set(container .. ".Texture", "hash", stamp)
        end

        Bind.Set(container .. ".Visible", "bool", stamp ~= nil)
    end
end

--- Takes the card out of the list, as the game's script does: the list is cleared
--- and the card's container removed.
function Render.ClearCard()
    local handle = Bind.containers[CARD]
    Bind.ClearList(LIST)
    if Bind.IsValid(handle) then
        Databinding.RemoveDataEntry(handle)
    end

    writeStickers(nil)
end

--- Writes one of a card's texts, as a label key or, for a field its template binds
--- as RawText, as the string.
---@param writer table The card's writer.
---@param field string The field's name.
---@param text any The text, or nil for none.
---@param raw boolean Whether the template binds the string itself.
local function writeText(writer, field, text, raw)
    if not raw then
        writer:WriteLabel(field, text)
        return
    end

    writer:WriteRaw(field, text ~= nil and Text.ToString(text) or "")
end

--- Writes a card into the list, in place of the one there.
---@param definition table The card, its keys checked.
---@param withImage boolean Whether its picture's dictionary loaded, so the picture
--- shows.
function Render.WriteCard(definition, withImage)
    Render.ClearCard()

    local card = Render.Resolve(definition)
    local kind = CardTypes[card.type or "mission"]
    local handle = Bind.GetContainer(CARD)
    local writer = Bind.CreateWriter(CARD, true, handle)

    writer:WriteLabel("name", card.title)
    writeText(writer, "description_title", card.subtitle, CardTypes:GetRawSubtitle(kind))
    writeText(writer, "description", card.description, CardTypes:GetRawBody(kind))

    local dict, texture = Bind.ReadImage(card.image)
    writer:WriteHash("imageTXD", withImage and dict or 0)
    writer:WriteHash("imageTX", withImage and texture or 0)

    if CardTypes:GetPrompt(kind) then
        local prompt = card.prompt
        writer:WriteBool("startable", prompt ~= nil and prompt.enabled ~= false)
        writer:WriteLabel("startPrompt", prompt and prompt.label or DEFAULT_PROMPT)
        writeStickers(card.stickers)
    end

    Bind.Insert(LIST, CARD, CardTypes:GetTemplate(kind))
end

--- Writes the tag under the cursor, or hides it.
---@param text any The tag's text, or nil to hide it.
function Render.WriteTag(text)
    Bind.Set(LIST .. ".ItemHovered", "bool", text ~= nil)
    Bind.Set(LIST .. ".HoveredName", "raw", text ~= nil and Text.ToString(text) or "")
end

--- Writes the footer under the map's side panel.
---@param text any The footer's text, or nil for none.
function Render.WriteFooter(text)
    Bind.Set(LIST .. ".Region", "raw", text ~= nil and Text.ToString(text) or "")
end

--- Makes the list and its fields with no card, tag or footer, as the map opens and
--- closes. The list itself stays when the map closes, as a UI's lists do.
function Render.Reset()
    Render.ClearCard()
    Render.WriteTag(nil)
    Render.WriteFooter(nil)
end
