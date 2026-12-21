-- /test_quickselect: helpers for trying the quick select wheels. "fishing
-- on|off" turns on the HUD contexts the game's fishing script turns on, and
-- "ownhorse" makes the horse you ride (or last rode) yours, as the horse wheel
-- needs

-- The HUD contexts the game's fishing script (fishing_core) turns on
local FISHING_CONTEXTS <const> = { `HUD_CTX_FISHING`, `HUD_CTX_IN_FISHING_MODE` }

-- What each subcommand does
local CHECKS <const> = {
    fishing = function(value)
        local on = value ~= "off"
        for _, context in ipairs(FISHING_CONTEXTS) do
            if on then
                EnableHudContext(context)
            else
                DisableHudContext(context)
            end
        end

        print(("[test_quickselect] fishing contexts %s"):format(on and "on" or "off"))
    end,
    ownhorse = function()
        local ped = PlayerPedId()
        local horse = GetMount(ped)
        if horse == 0 then
            horse = Citizen.InvokeNative(0x4C8B59171957BCF7, ped, Citizen.ResultAsInteger()) -- _GET_LAST_MOUNT
        end

        if horse == 0 then
            print("[test_quickselect] no horse: ride one first")
            return
        end

        Citizen.InvokeNative(0xE6D4E435B56D5BD0, PlayerId(), horse) -- _SET_PLAYER_OWNS_MOUNT
        print(("[test_quickselect] horse %d is yours"):format(horse))
    end,
}

RegisterCommand("test_quickselect", function(_, arguments)
    local check = CHECKS[arguments[1] or ""]
    if check then
        check(arguments[2])
    else
        print("[test_quickselect] fishing on|off | ownhorse")
    end
end, false)
