-- /test_bait: bait counter checks that need the core's insides
--   /test_bait context <name>   enables another HUD context too (off: none)
--   /test_bait fresh            writes the counter into a new Fishing container

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Bait <const> = NativeHud.Bait

-- The extra HUD context the test enabled
local extraContext = nil

--- Enables another HUD context next to the counter's, or disables the one
--- enabled before.
---@param name string? The context's name, or "off".
local function setContext(name)
    if extraContext then
        DisableHudContext(extraContext)
        extraContext = nil
    end

    if not name or name == "off" then return end

    extraContext = Util.GetHash(name)
    EnableHudContext(extraContext)
    Util.Log("Enabled a HUD context for the test:", { { "Context", name } })
end

--- Removes the Fishing container and writes the counter into a new one.
local function writeFresh()
    Bind.Remove("Fishing")
    if Bait.shownBy then
        Bait.Show(Bait.shownBy)
    end

    Util.Log("Wrote the bait counter into a new Fishing container.")
end

RegisterCommand("test_bait", function(_, arguments)
    if arguments[1] == "context" then
        setContext(arguments[2])
        return
    end

    if arguments[1] == "fresh" then
        writeFresh()
        return
    end

    Util.Log("Usage: /test_bait context <name | off> | fresh")
end, false)
