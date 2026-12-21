-- The bait counter part of the HUD example: a small tackle box of bait and lures
-- that /huddemo bait shows on native-hud's bait counter, the way Red Dead Online
-- shows the bait on your line while you fish. native-hud only shows what you
-- give it, so everything here is yours to change: the tackle box, what a cast
-- uses up and when the counter shows. Bait counts down as you cast and runs out;
-- a lure has no count and never runs out, and shows the lure icon instead of the
-- bobber. In rod mode the counter shows only while you hold a fishing rod

local Text <const> = NativeLib.Text

-- The tackle box: each bait or lure, how many you have and whether it's a lure
local TACKLE <const> = {
    { name = "bread", count = 10 },
    { name = "corn", count = 6 },
    { name = "cheese", count = 2 },
    { name = "lakeLure", lure = true },
}

-- The textures of the counter's icon, in the game's ammo_types dictionary
local BOBBER_ICON <const> = "FISHING_TYPE_BOBBER"
local LURE_ICON <const> = "FISHING_TYPE_LURE"

-- The weapon the counter follows in rod mode
local FISHING_ROD <const> = `WEAPON_FISHINGROD`

-- How often rod mode checks what you hold
local ROD_CHECK_MS <const> = 250

---@class ExampleBait
---@field counts table<string, integer> How many of each bait are left, by name.
---@field current integer The tackle on the line, as an index in TACKLE.
---@field rodMode boolean Whether the counter follows the fishing rod.
local Bait = {
    counts = {},
    current = 1,
    rodMode = false,
}
ExampleHud.Bait = Bait

local counter = NativeHud.GetBaitCounter()

--- Fills the tackle box back up.
local function refill()
    for _, tackle in ipairs(TACKLE) do
        Bait.counts[tackle.name] = tackle.count
    end
end

--- Writes the tackle on the line to the counter: its name, how many are left
--- (nothing for a lure, as the game shows one) and its icon.
local function writeCounter()
    local tackle = TACKLE[Bait.current]
    counter:Set({
        name = Text.Translate("bait." .. tackle.name),
        count = tackle.lure and NativeHud.unset or Bait.counts[tackle.name],
        icon = tackle.lure and LURE_ICON or BOBBER_ICON,
    })
end

--- Checks whether a tackle can go on the line: a lure, or bait you have left.
---@param index integer The tackle's index in TACKLE.
---@return boolean
local function isUsable(index)
    local tackle = TACKLE[index]
    return tackle.lure == true or Bait.counts[tackle.name] > 0
end

--- Puts the next tackle you have on the line.
local function switchTackle()
    for step = 1, #TACKLE do
        local index = (Bait.current + step - 1) % #TACKLE + 1
        if isUsable(index) then
            Bait.current = index
            break
        end
    end

    writeCounter()
end

--- Casts once: uses up one bait, and puts the next tackle on the line when the
--- bait ran out. A lure is never used up.
local function cast()
    local tackle = TACKLE[Bait.current]
    if not tackle.lure then
        Bait.counts[tackle.name] = math.max(0, Bait.counts[tackle.name] - 1)
    end

    if isUsable(Bait.current) then
        writeCounter()
        return
    end

    print(("[ExampleHud] You ran out of %s."):format(Text.Translate("bait." .. tackle.name)))
    switchTackle()
end

--- Checks whether you hold a fishing rod.
---@return boolean
local function isHoldingRod()
    local _, weapon = GetCurrentPedWeapon(PlayerPedId(), true, 0, false)
    return weapon == FISHING_ROD
end

--- Shows the counter while you hold a fishing rod and hides it when you put the
--- rod away, until rod mode ends.
local function followRod()
    Bait.rodMode = true
    while Bait.rodMode do
        if isHoldingRod() ~= counter:IsShown() then
            if isHoldingRod() then
                counter:Show()
            else
                counter:Hide()
            end
        end

        Wait(ROD_CHECK_MS)
    end
end

--- Hides the counter and ends rod mode.
function Bait.Stop()
    Bait.rodMode = false
    counter:Hide()
end

--- Runs /huddemo bait with its argument.
---@param action string? Nil shows the counter; next, cast, refill, rod or hide.
function Bait.Run(action)
    if action == "next" then
        switchTackle()
    elseif action == "cast" then
        cast()
    elseif action == "refill" then
        refill()
        writeCounter()
    elseif action == "rod" then
        writeCounter()
        if not Bait.rodMode then
            counter:Hide()
            CreateThread(followRod)
        end
    elseif action == "hide" then
        Bait.Stop()
    else
        Bait.rodMode = false
        writeCounter()
        counter:Show()
    end
end

refill()
