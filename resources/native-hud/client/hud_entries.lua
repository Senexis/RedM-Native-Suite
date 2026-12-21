-- The entry points of the game's central info flow block
-- (scoretimer_preloader_flow), one per HUD layout. Layout is the name the API
-- uses, Parts the parts it shows (meters and avatars as counts), and Order its
-- place in lists

local Enum <const> = NativeLib.Enum

local NAMES <const> = {
    "cTimer",
    "fTimer",
    "cTimerAndScores",
    "msTimer_and_scores",
    "cTimer_and_one_meter",
    "cTimer_and_two_meters",
    "cTimer_and_four_meters",
    "cTimer_and_meters",
    "cTimer_and_eight_meters",
    "cTimer_two_meters_plus_eight_meters",
    "cTimer_Scores_and_meters",
    "fTimer_scores_and_a_meter",
    "cTimer_and_avatars",
    "cTimer_and_fistingMeter",
    "cTimer_scores_and_fistingMeter",
    "four_meters",
}

local HudEntries = Enum.New(NAMES)
NativeHud.HudEntries = HudEntries

local order = {}
for index, name in ipairs(NAMES) do
    order[name] = index
end

HudEntries:AddAttribute("Order", order)

HudEntries:AddAttribute("Layout", {
    cTimer = "timer",
    fTimer = "fractionTimer",
    cTimerAndScores = "timerScores",
    msTimer_and_scores = "raceTimer",
    cTimer_and_one_meter = "timerOneMeter",
    cTimer_and_two_meters = "timerThreeMeters",
    cTimer_and_four_meters = "timerFourMeters",
    cTimer_and_meters = "timerSevenMeters",
    cTimer_and_eight_meters = "timerEightMeters",
    cTimer_two_meters_plus_eight_meters = "timerTenMeters",
    cTimer_Scores_and_meters = "timerScoresMeters",
    fTimer_scores_and_a_meter = "fractionTimerScoresMeter",
    cTimer_and_avatars = "timerAvatars",
    cTimer_and_fistingMeter = "timerTug",
    cTimer_scores_and_fistingMeter = "timerScoresTug",
    four_meters = "fiveMeters",
})

HudEntries:AddAttribute("Parts", {
    cTimer = { timer = true, countdown = true },
    fTimer = { timer = true },
    cTimerAndScores = { timer = true, scores = true, countdown = true },
    msTimer_and_scores = {
        timer = true,
        scores = true,
        meters = 1,
        countdown = true,
        wrongWay = true,
    },
    cTimer_and_one_meter = { timer = true, meters = 1 },
    cTimer_and_two_meters = { timer = true, meters = 3, countdown = true },
    cTimer_and_four_meters = { timer = true, meters = 4 },
    cTimer_and_meters = { timer = true, meters = 7 },
    cTimer_and_eight_meters = { timer = true, meters = 8 },
    cTimer_two_meters_plus_eight_meters = { timer = true, meters = 10 },
    cTimer_Scores_and_meters = { timer = true, scores = true, meters = 5 },
    fTimer_scores_and_a_meter = { timer = true, scores = true, meters = 1 },
    cTimer_and_avatars = { timer = true, meters = 2, avatars = 6 },
    cTimer_and_fistingMeter = { timer = true, tug = true },
    cTimer_scores_and_fistingMeter = { timer = true, scores = true, tug = true },
    four_meters = { meters = 5 },
})
