-- Horse & Vehicle: spawning a horse or a vehicle from a list, bringing or riding
-- your horse, fixing, deleting and boosting the one you are on, and their toggles

local Admin <const> = ExampleAdminMenu.Admin

-- The tabs of the Horse & Vehicle toggles
local TOGGLE_TABS <const> = {
    { id = "horse", label = NativeShop.GetText("vehicle.horse.label") },
    { id = "vehicle", label = NativeShop.GetText("vehicle.vehicle.label") },
}

-- The horse and vehicle toggles, run by Admin.SetToggle. The horse ones work on
-- the horse you ride, else the one you rode last; the vehicle ones on the vehicle
-- you are in
local TOGGLES <const> = {
    {
        id = "horse_god",
        tab = "horse",
        label = NativeShop.GetText("vehicle.horseGod.label"),
        description = NativeShop.GetText("vehicle.horseGod.description"),
    },
    {
        id = "horse_run",
        tab = "horse",
        label = NativeShop.GetText("vehicle.horseRun.label"),
        description = NativeShop.GetText("vehicle.horseRun.description"),
    },
    {
        id = "horse_bars",
        tab = "horse",
        label = NativeShop.GetText("vehicle.horseBars.label"),
        description = NativeShop.GetText("vehicle.horseBars.description"),
    },
    {
        id = "horse_cores",
        tab = "horse",
        label = NativeShop.GetText("vehicle.horseCores.label"),
        description = NativeShop.GetText("vehicle.horseCores.description"),
    },
    {
        id = "horse_clean",
        tab = "horse",
        label = NativeShop.GetText("vehicle.horseClean.label"),
        description = NativeShop.GetText("vehicle.horseClean.description"),
    },
    {
        id = "horse_no_ragdoll",
        tab = "horse",
        label = NativeShop.GetText("vehicle.horseNoRagdoll.label"),
        description = NativeShop.GetText("vehicle.horseNoRagdoll.description"),
    },
    {
        id = "horse_slopes",
        tab = "horse",
        label = NativeShop.GetText("vehicle.horseSlopes.label"),
        description = NativeShop.GetText("vehicle.horseSlopes.description"),
    },
    {
        id = "horse_calm",
        tab = "horse",
        label = NativeShop.GetText("vehicle.horseCalm.label"),
        description = NativeShop.GetText("vehicle.horseCalm.description"),
    },
    {
        id = "hooves",
        tab = "horse",
        label = NativeShop.GetText("vehicle.hooves.label"),
        description = NativeShop.GetText("vehicle.hooves.description"),
    },
    {
        id = "vehicle_god",
        tab = "vehicle",
        label = NativeShop.GetText("vehicle.horseGod.label"),
        description = NativeShop.GetText("vehicle.vehicleGod.description"),
    },
    {
        id = "super_drive",
        tab = "vehicle",
        label = NativeShop.GetText("vehicle.superDrive.label"),
        description = NativeShop.GetText("vehicle.superDrive.description"),
    },
    {
        id = "super_brake",
        tab = "vehicle",
        label = NativeShop.GetText("vehicle.superBrake.label"),
        description = NativeShop.GetText("vehicle.superBrake.description"),
    },
    {
        id = "hitched",
        tab = "vehicle",
        label = NativeShop.GetText("vehicle.hitched.label"),
        description = NativeShop.GetText("vehicle.hitched.description"),
    },
}

NativeShop.CreateMenu({
    id = "admin_vehicle",
    permission = "admin",
    title = NativeShop.GetText("vehicle.adminVehicle.title"),
    subtitle = NativeShop.GetText("vehicle.adminVehicle.subtitle"),
    scene = "description_no_price",
    parent = "admin",
    items = function()
        return {
            {
                id = "spawn_horse",
                label = NativeShop.GetText("vehicle.spawnHorse.label"),
                description = NativeShop.GetText("vehicle.spawnHorse.description"),
                tooltip = NativeShop.GetText("vehicle.spawnHorse.tooltip"),
                onSelect = function()
                    Admin.OpenPicker("horses")
                end,
            },
            {
                id = "bring_horse",
                label = NativeShop.GetText("vehicle.bringHorse.label"),
                description = NativeShop.GetText("vehicle.bringHorse.description"),
                tooltip = NativeShop.GetText("vehicle.bringHorse.tooltip"),
                prompts = { select = NativeShop.GetText("vehicle.bringHorse.select") },
                onSelect = function()
                    local ok, problem = Admin.BringHorse()
                    return ok, ok and NativeShop.GetText("vehicle.bringHorse.yourHorseIsHere") or problem
                end,
            },
            {
                id = "ride_horse",
                label = NativeShop.GetText("vehicle.rideHorse.label"),
                description = NativeShop.GetText("vehicle.rideHorse.description"),
                tooltip = NativeShop.GetText("vehicle.bringHorse.tooltip"),
                prompts = { select = NativeShop.GetText("vehicle.rideHorse.select") },
                onSelect = function()
                    local ok, problem = Admin.RideHorse()
                    return ok, ok and NativeShop.GetText("vehicle.rideHorse.inTheSaddle") or problem
                end,
            },
            {
                id = "spawn_vehicle",
                label = NativeShop.GetText("vehicle.spawnVehicle.label"),
                description = NativeShop.GetText("vehicle.spawnVehicle.description"),
                tooltip = NativeShop.GetText("vehicle.spawnVehicle.tooltip"),
                onSelect = function()
                    Admin.OpenPicker("vehicles")
                end,
            },
            {
                id = "fix",
                label = NativeShop.GetText("vehicle.fix.label"),
                description = NativeShop.GetText("vehicle.fix.description"),
                tooltip = NativeShop.GetText("vehicle.fix.tooltip"),
                prompts = { select = NativeShop.GetText("vehicle.fix.label") },
                onSelect = function()
                    local ok = Admin.Fix()
                    return ok, ok and NativeShop.GetText("vehicle.fix.fixed") or NativeShop.GetText("vehicle.fix.youAreNotOn")
                end,
            },
            {
                id = "boost",
                label = NativeShop.GetText("vehicle.boost.label"),
                description = NativeShop.GetText("vehicle.boost.description"),
                tooltip = NativeShop.GetText("vehicle.boost.tooltip"),
                prompts = { select = NativeShop.GetText("vehicle.boost.label") },
                onSelect = function()
                    local ok, problem = Admin.Boost()
                    return ok, ok and NativeShop.GetText("vehicle.boost.boosted") or problem
                end,
            },
            {
                id = "delete",
                label = NativeShop.GetText("vehicle.delete.label"),
                description = NativeShop.GetText("vehicle.delete.description"),
                tooltip = NativeShop.GetText("vehicle.delete.tooltip"),
                prompts = { select = NativeShop.GetText("vehicle.delete.label") },
                onSelect = function()
                    local ok = Admin.DeleteCarrier()
                    return ok, ok and NativeShop.GetText("vehicle.delete.deleted") or NativeShop.GetText("vehicle.fix.youAreNotOn")
                end,
            },
            {
                id = "toggles",
                label = NativeShop.GetText("vehicle.toggles.label"),
                number = function()
                    return Admin.CountToggles(TOGGLES)
                end,
                description = NativeShop.GetText("vehicle.toggles.description"),
                tooltip = NativeShop.GetText("vehicle.toggles.tooltip"),
                opens = "admin_vehicle_toggles",
            },
        }
    end,
})

NativeShop.CreateMenu({
    id = "admin_vehicle_toggles",
    permission = "admin",
    title = NativeShop.GetText("vehicle.adminVehicleToggles.title"),
    scene = "description",
    parent = "admin_vehicle",
    tabs = TOGGLE_TABS,
    items = function()
        return Admin.GetToggleRows(TOGGLES)
    end,
})
