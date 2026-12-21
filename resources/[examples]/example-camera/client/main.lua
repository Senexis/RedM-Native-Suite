-- The camera example: /camera raises and lowers a camera the way Red Dead Online's
-- camera shows it on the HUD: the camera roll's photos over its room at the top
-- (12 / 30), and under it the photo mode's filter and its intensity, as the game's
-- advanced camera writes them (the intensity only shows with a filter on).
-- /camera snap takes a photo on the example's roll, /camera filter picks a filter
-- and /camera clear empties the roll. native-camera only shows the lines, through
-- NativeCamera from @native-camera/client/api.lua. Nothing here takes a real
-- photo, and the roll lasts until the resource restarts

local Text <const> = NativeLib.Text
local Config <const> = ExampleCamera.Config

-- What /camera can do, for its usage line
local USAGE <const> = "/camera [snap | filter <name|none> [intensity] | clear]"

-- The filters /camera filter takes, as keys of filters in locales/en.lua
local FILTERS <const> = {
    daguerreotype = true,
    tintype = true,
    cyanotype = true,
    platinum = true,
    noir = true,
    western = true,
}

---@class Camera
---@field raised boolean Whether the camera is up.
---@field taken integer The photos on the roll.
---@field filter string? The filter on, or nil for none.
---@field intensity integer The filter's intensity, from 0 to 100.
local Camera = { raised = false, taken = 0, filter = nil, intensity = Config.intensity }

local display = NativeCamera.GetDisplay()

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleCamera] " .. text)
end

--- Writes the display's lines as the game words them: the roll, then the filter
--- and its intensity, or nothing under the roll without a filter.
local function writeLines()
    display:Set({
        roll = Text.GetText("roll", { taken = Camera.taken, capacity = Config.rollCapacity }),
        label3 = "",
        label4 = "",
    })

    if not Camera.filter then
        display:Update({ label1 = "", label2 = "" })
        return
    end

    local filterName = Text.GetText(("filters.%s"):format(Camera.filter))
    display:Update({
        label1 = Text.GetText("filter", { filter = filterName }),
        label2 = Text.GetText("intensity", { percent = Camera.intensity }),
    })
end

--- Raises or lowers the camera: the display shows while it's up.
local function toggle()
    Camera.raised = not Camera.raised
    if Camera.raised then
        writeLines()
    end

    display:SetVisible(Camera.raised)
end

--- Takes a photo on the roll, when the camera is up and the roll has room.
local function snap()
    if not Camera.raised then
        say("Raise the camera with /camera first.")
        return
    end

    if Camera.taken >= Config.rollCapacity then
        say("The roll is full. Empty it with /camera clear.")
        return
    end

    Camera.taken = Camera.taken + 1
    writeLines()
end

--- Picks a filter and its intensity, or none.
---@param name string? A key of FILTERS, or "none".
---@param intensity string? The intensity, from 0 to 100.
local function pickFilter(name, intensity)
    if name ~= "none" and not FILTERS[name] then
        local names = {}
        for key in pairs(FILTERS) do
            names[#names + 1] = key
        end

        table.sort(names)
        say("Filters: none, " .. table.concat(names, ", "))
        return
    end

    Camera.filter = name ~= "none" and name or nil
    Camera.intensity = math.max(0, math.min(100, math.floor(tonumber(intensity) or Config.intensity)))
    writeLines()
end

RegisterCommand("camera", function(_, arguments)
    local action = arguments[1]
    if action == nil then
        toggle()
    elseif action == "snap" then
        snap()
    elseif action == "filter" then
        pickFilter(arguments[2], arguments[3])
    elseif action == "clear" then
        Camera.taken = 0
        writeLines()
    else
        say(USAGE)
    end
end, false)
