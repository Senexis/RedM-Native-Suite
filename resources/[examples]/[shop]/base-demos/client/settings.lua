-- The demos' own settings, kept between sessions with the resource's own storage
-- (KVP). Each one changes at once, also while the shop is open. The menu is added
-- to the core's settings menu with NativeShop.AddSettings, as the Demos row next
-- to General, where the player picks their language, units and controls

local Demo <const> = BaseDemos.Demo

-- option names the open option a setting gives, and setter the NativeShop function
-- that changes it while the shop is open
local SETTINGS <const> = {
    {
        key = "walk",
        label = "Walking",
        toggle = true,
        about = "Lets you walk while the shop is open; changes at once",
        option = "allowWalking",
        setter = "AllowWalking",
    },
    {
        key = "orbit",
        label = "Camera",
        toggle = { on = "Orbit", off = "Normal" },
        about = "The game's orbit camera around you; changes at once",
        option = "orbitCamera",
        setter = "SetOrbitCamera",
    },
    {
        key = "debug",
        label = "Debug Warnings",
        toggle = true,
        about = "Warnings in the F8 console for things that are probably mistakes; changes at once",
    },
}

--- Checks whether a setting is saved as on.
---@param key string The setting's key, such as "walk".
---@return boolean
local function isStored(key)
    local ok, value = pcall(GetResourceKvpInt, "setting_" .. key)
    return ok and value == 1
end

-- Whether each setting is saved as on
Demo.settings = {}
for _, setting in ipairs(SETTINGS) do
    Demo.settings[setting.key] = isStored(setting.key)
end

--- Gets the open options for the current settings.
---@return table options The options for NativeShop.Open.
function Demo.GetOpenOptions()
    local options = {}
    for _, setting in ipairs(SETTINGS) do
        if setting.option then
            options[setting.option] = Demo.settings[setting.key]
        end
    end

    return options
end

if Demo.settings.debug then
    NativeShop.SetDebug(true)
end

--- Creates the row of a setting, showing its saved value.
---@param setting table An entry of SETTINGS.
---@return table row
local function createSettingRow(setting)
    return {
        id = setting.key,
        label = setting.label,
        toggle = setting.toggle,
        value = Demo.settings[setting.key],
        description = setting.about,
        tooltip = "Saved between sessions",
        onChange = function(event)
            local on = event.value

            Demo.settings[setting.key] = on
            SetResourceKvpInt("setting_" .. setting.key, on and 1 or 0)

            if setting.option and NativeShop.IsOpen() then
                NativeShop[setting.setter](on)
            elseif setting.key == "debug" then
                NativeShop.SetDebug(on)
            end

            return true, "Saved"
        end,
    }
end

-- The Demos row of the core's settings menu opens it
NativeShop.CreateMenu({
    id = "settings",
    title = "DEMOS",
    subtitle = "Demo Settings",
    scene = "description_no_price",
    items = function()
        local rows = {}
        for index, setting in ipairs(SETTINGS) do
            rows[index] = createSettingRow(setting)
        end

        return rows
    end,
})

NativeShop.AddSettings("settings", {
    label = "Demos",
    description = "How the demos open: walking, the camera and debug warnings",
})
