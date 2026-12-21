-- /native_camera: the resource's own command, for integrators checking the display
--   /native_camera
--       prints every key, who set it, and the HUD context the display shows with

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Config <const> = NativeCamera.Config
local Display <const> = NativeCamera.Display

-- The keys in the order they print
local KEYS <const> = { "visible", "roll", "label1", "label2", "label3", "label4" }

RegisterCommand("native_camera", function()
    local details = { { "HUD context", tostring(Config.hudContext) } }
    for _, key in ipairs(KEYS) do
        local owner = Display.keys:GetOwner(key) or "default"
        details[#details + 1] = { key, ("%s (%s)"):format(Text.ToString(Display.Get(key)), owner) }
    end

    Util.Log("The camera display:", details)
end, false)
