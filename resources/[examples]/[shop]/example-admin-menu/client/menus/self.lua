-- Yourself: the player modes, healing, the toggles, your model, your weapons,
-- cancelling an animation and dying

local Config <const> = ExampleAdminMenu.Config
local Admin <const> = ExampleAdminMenu.Admin

-- The player modes, each with its label and its description
local MODES <const> = {
    {
        id = "normal",
        label = NativeShop.GetText("self.normal.label"),
        description = NativeShop.GetText("self.normal.description"),
    },
    {
        id = "noclip",
        label = NativeShop.GetText("self.noclip.label"),
        description = NativeShop.GetText("self.flyThroughWallsAnd", {
            command = Config.commands.menu .. " noclip",
        }),
    },
    {
        id = "freecam",
        label = NativeShop.GetText("self.freecam.label"),
        description = NativeShop.GetText("self.flyTheCameraAnywhere", {
            command = Config.commands.menu .. " freecam",
        }),
    },
    {
        id = "god",
        label = NativeShop.GetText("self.god.label"),
        description = NativeShop.GetText("self.god.description"),
    },
    {
        id = "jump",
        label = NativeShop.GetText("self.jump.label"),
        description = NativeShop.GetText("self.jump.description"),
    },
}

-- The label of each player mode, by mode id
Admin.MODE_NAMES = {}
for _, mode in ipairs(MODES) do
    Admin.MODE_NAMES[mode.id] = mode.label
end

-- The tabs of Toggles
local TOGGLE_TABS <const> = {
    { id = "body", label = NativeShop.GetText("self.body.label") },
    { id = "weapons", label = NativeShop.GetText("self.weapons.label") },
    { id = "others", label = NativeShop.GetText("self.others.label") },
}

-- The toggles, by tab, each next to the ones it is an alternative to
local TOGGLES <const> = {
    {
        id = "cores",
        tab = "body",
        label = NativeShop.GetText("self.cores.label"),
        description = NativeShop.GetText("self.cores.description"),
    },
    {
        id = "bars",
        tab = "body",
        label = NativeShop.GetText("self.bars.label"),
        description = NativeShop.GetText("self.bars.description"),
    },
    {
        id = "super_run",
        tab = "body",
        label = NativeShop.GetText("self.superRun.label"),
        description = NativeShop.GetText("self.superRun.description"),
    },
    {
        id = "no_ragdoll",
        tab = "body",
        label = NativeShop.GetText("self.noRagdoll.label"),
        description = NativeShop.GetText("self.noRagdoll.description"),
    },
    {
        id = "slopes",
        tab = "body",
        label = NativeShop.GetText("self.slopes.label"),
        description = NativeShop.GetText("self.slopes.description"),
    },
    {
        id = "punch",
        tab = "body",
        label = NativeShop.GetText("self.punch.label"),
        description = NativeShop.GetText("self.yourPunchesAndMelee", {
            factor = Config.superPunchFactor,
        }),
    },
    {
        id = "eagle_eye",
        tab = "body",
        label = NativeShop.GetText("self.eagleEye.label"),
        description = NativeShop.GetText("self.eagleEye.description"),
    },
    {
        id = "clean",
        tab = "body",
        label = NativeShop.GetText("self.clean.label"),
        description = NativeShop.GetText("self.clean.description"),
    },
    {
        id = "ammo",
        tab = "weapons",
        label = NativeShop.GetText("self.ammo.label"),
        description = NativeShop.GetText("self.ammo.description"),
    },
    {
        id = "clip",
        tab = "weapons",
        label = NativeShop.GetText("self.clip.label"),
        description = NativeShop.GetText("self.clip.description"),
    },
    {
        id = "aim",
        tab = "weapons",
        label = NativeShop.GetText("self.aim.label"),
        description = NativeShop.GetText("self.aim.description"),
    },
    {
        id = "clean_weapons",
        tab = "weapons",
        label = NativeShop.GetText("self.cleanWeapons.label"),
        description = NativeShop.GetText("self.cleanWeapons.description"),
    },
    {
        id = "invisible",
        tab = "others",
        label = NativeShop.GetText("self.invisible.label"),
        description = NativeShop.GetText("self.invisible.description"),
    },
    {
        id = "ignored",
        tab = "others",
        label = NativeShop.GetText("self.ignored.label"),
        description = NativeShop.GetText("self.ignored.description"),
    },
    {
        id = "no_hogtie",
        tab = "others",
        label = NativeShop.GetText("self.noHogtie.label"),
        description = NativeShop.GetText("self.noHogtie.description"),
    },
    {
        id = "no_melee",
        tab = "others",
        label = NativeShop.GetText("self.noMelee.label"),
        description = NativeShop.GetText("self.noMelee.description"),
    },
    {
        id = "waypoint",
        tab = "others",
        label = NativeShop.GetText("self.waypoint.label"),
        description = NativeShop.GetText("self.waypoint.description"),
    },
    {
        id = "hud",
        tab = "others",
        label = NativeShop.GetText("self.hud.label"),
        description = NativeShop.GetText("self.hud.description"),
    },
}

local MODEL_ACTIONS <const> = {
    {
        id = "change",
        label = NativeShop.GetText("self.change.label"),
        description = NativeShop.GetText("self.description"),
    },
    {
        id = "reset",
        label = NativeShop.GetText("self.reset.label"),
        description = NativeShop.GetText("self.reset.description"),
    },
}

for _, action in ipairs(MODEL_ACTIONS) do
    action.prompts = { select = action.label }
end

-- What was typed last for the model
local lastModel = "a_m_m_valfarmer_01"

-- The command that turns each flying mode off, by mode id
local FLY_COMMANDS <const> = {
    noclip = Config.commands.menu .. " noclip",
    freecam = Config.commands.menu .. " freecam",
}

--- Turns Noclip or Freecam on or off, from the menu or its command.
---@param mode string "noclip" or "freecam".
function Admin.ToggleFlying(mode)
    local label = Admin.MODE_NAMES[mode]
    if Admin.state.mode == mode then
        Admin.SetMode("normal")
        NativeShop.Notify(NativeShop.GetText("self.off", { label = label }))
        return
    end

    NativeShop.Close()
    Admin.SetMode(mode)
    NativeShop.Notify(
        NativeShop.GetText("self.onTurnsItOff", {
            label = label,
            command = FLY_COMMANDS[mode],
        }),
        5000
    )
end

--- Counts how many of a list's toggles are on, for the number badge of the row
--- that opens them.
---@param toggles table[] The toggles, each with an id.
---@return integer count
function Admin.CountToggles(toggles)
    local count = 0
    for _, toggle in ipairs(toggles) do
        count = count + (Admin.toggles[toggle.id] and 1 or 0)
    end

    return count
end

--- Gets the rows of a list of toggles, each in its tab. Each row is bound to its
--- toggle in Admin.state, so it follows the toggle wherever it is switched.
---@param toggles table[] The toggles: id, tab, label, description.
---@return table[] rows
function Admin.GetToggleRows(toggles)
    local rows = {}
    for index, toggle in ipairs(toggles) do
        rows[index] = {
            id = toggle.id,
            label = toggle.label,
            description = toggle.description,
            tooltip = NativeShop.GetText("self.tooltip"),
            tabs = { toggle.tab },
            toggle = true,
            store = Admin.state,
            bind = "toggles." .. toggle.id,
            onChange = function(event)
                Admin.SetToggle(toggle.id, event.value)
            end,
        }
    end

    return rows
end

--- Handles the mode row: Noclip and Freecam toggle, every other mode is set.
---@param event table The row's select event; event.value is the mode's index.
local function selectMode(event)
    local mode = MODES[event.value].id
    if mode ~= "noclip" and mode ~= "freecam" then
        Admin.SetMode(mode)
        return
    end

    if Admin.state.mode ~= mode then
        Admin.ToggleFlying(mode)
    end
end

--- Puts the player's own model back, or asks for a model name and changes to it.
---@param event table The row's select event; event.value is the action's index.
---@return boolean? ok
---@return any text What the row shows.
local function selectModelAction(event)
    if MODEL_ACTIONS[event.value].id == "reset" then
        local ok = Admin.ResetModel()
        return ok, ok and NativeShop.GetText("self.model.backToYourOwn") or NativeShop.GetText("self.model.youHaveNotChanged")
    end

    local model = Admin.AskText({
        title = NativeShop.GetText("self.model.personOrAnimal.title"),
        type = "filename",
        default = lastModel,
    })
    if not model then return end

    lastModel = model
    local ok, problem = Admin.ChangeModel(model)
    return ok, ok and NativeShop.GetText("self.youAreNow", {
        model = model,
    }) or problem
end

NativeShop.CreateMenu({
    id = "admin_self",
    permission = "admin",
    title = NativeShop.GetText("self.adminSelf.title"),
    subtitle = NativeShop.GetText("self.adminSelf.subtitle"),
    scene = "description_no_price",
    parent = "admin",
    items = function()
        return {
            {
                id = "mode",
                label = NativeShop.GetText("self.mode.label"),
                options = Admin.ToOptions(MODES),
                remember = true,
                tooltip = function()
                    return NativeShop.GetText("self.now", {
                        mode = Admin.MODE_NAMES[Admin.state.mode],
                    })
                end,
                prompts = { select = NativeShop.GetText("self.mode.prompt") },
                onSelect = selectMode,
            },
            {
                id = "heal",
                label = NativeShop.GetText("self.heal.label"),
                description = NativeShop.GetText("self.heal.description"),
                tooltip = NativeShop.GetText("self.heal.tooltip"),
                prompts = { select = NativeShop.GetText("self.heal.label") },
                onSelect = function()
                    Admin.HealSelf()
                    return true, NativeShop.GetText("self.heal.allHealedUp")
                end,
            },
            {
                id = "toggles",
                label = NativeShop.GetText("self.toggles.label"),
                number = function()
                    return Admin.CountToggles(TOGGLES)
                end,
                description = NativeShop.GetText("self.toggles.description"),
                tooltip = NativeShop.GetText("self.toggles.tooltip"),
                opens = "admin_toggles",
            },
            {
                id = "model",
                label = NativeShop.GetText("self.model.label"),
                options = Admin.ToOptions(MODEL_ACTIONS),
                remember = true,
                tooltip = NativeShop.GetText("self.model.tooltip"),
                onSelect = selectModelAction,
            },
            {
                id = "weapons",
                label = NativeShop.GetText("self.weapons.label"),
                description = NativeShop.GetText("self.weapons.description"),
                tooltip = NativeShop.GetText("self.weapons.tooltip"),
                onSelect = function()
                    NativeShop.GoTo("admin_weapons", {
                        context = {
                            serverId = GetPlayerServerId(PlayerId()),
                            name = NativeShop.GetText("self.weapons.context.name"),
                            you = true,
                        },
                    })
                end,
            },
            {
                id = "cancel_animation",
                label = NativeShop.GetText("self.cancelAnimation.label"),
                description = NativeShop.GetText("self.cancelAnimation.description"),
                tooltip = NativeShop.GetText("self.cancelAnimation.tooltip"),
                prompts = { select = NativeShop.GetText("self.cancelAnimation.select") },
                onSelect = function()
                    Admin.CancelAnimation()
                    return true, NativeShop.GetText("self.cancelAnimation.cancelled")
                end,
            },
            {
                id = "die",
                label = NativeShop.GetText("self.die.label"),
                description = NativeShop.GetText("self.die.description"),
                tooltip = NativeShop.GetText("self.die.tooltip"),
                prompts = {
                    select = { label = NativeShop.GetText("self.die.label"), hold = true },
                },
                onSelect = function()
                    NativeShop.Close()
                    Admin.KillSelf()
                end,
            },
        }
    end,
})

NativeShop.CreateMenu({
    id = "admin_toggles",
    permission = "admin",
    title = NativeShop.GetText("self.adminToggles.title"),
    scene = "description",
    parent = "admin_self",
    tabs = TOGGLE_TABS,
    items = function()
        return Admin.GetToggleRows(TOGGLES)
    end,
})

-- Weapons for yourself or another player: the context says whose

-- What each weapons action does to yourself, and what it says it did
local OWN_WEAPONS <const> = {
    give = function(weapon, label)
        local ok = Admin.GiveWeapon(weapon)
        return ok, ok and NativeShop.GetText("picker.gave", { label = label }) or NativeShop.GetText("picker.isNotAWeapon", { model = weapon })
    end,
    ammo = function()
        local ok = Admin.RefillAmmo()
        return ok, ok and NativeShop.GetText("self.ammo.refilled") or NativeShop.GetText("self.ammo.youHoldNoWeapon")
    end,
    all = function()
        Admin.GiveAllWeapons()
        return true, NativeShop.GetText("self.giveAll.gaveEveryWeapon")
    end,
    allAmmo = function()
        Admin.GiveAllAmmo()
        return true, NativeShop.GetText("self.allAmmo.filledEveryKindOf")
    end,
    remove = function()
        Admin.RemoveWeapons()
        return true, NativeShop.GetText("self.remove.removedEveryWeapon")
    end,
}

--- Runs a weapons action on the player in the context: here for yourself, through
--- the server for another player.
---@param context table { serverId, name, you } of the player.
---@param action string "give", "ammo", "all", "allAmmo" or "remove".
---@param weapon string? The weapon's name, for "give".
---@param label any? What the menu calls the weapon, for "give".
---@return boolean ok
---@return any text What the row shows.
function Admin.RunWeapons(context, action, weapon, label)
    if context.you then return OWN_WEAPONS[action](weapon, label or weapon) end

    return Admin.Run("weapons", context.serverId, action, weapon, label and NativeShop.ToString(label))
end

--- Creates a row of the Weapons menu that runs an action.
---@param context table { serverId, name, you } of the player.
---@param definition table The row: id, label, description, tooltip, prompt,
--- action.
---@return table row
local function createWeaponsRow(context, definition)
    return {
        id = definition.id,
        label = definition.label,
        description = definition.description,
        tooltip = definition.tooltip,
        prompts = { select = definition.prompt },
        onSelect = function()
            return Admin.RunWeapons(context, definition.action)
        end,
    }
end

NativeShop.CreateMenu({
    id = "admin_weapons",
    permission = "admin",
    title = NativeShop.GetText("self.adminWeapons.title"),
    scene = "description_no_price",
    parent = "admin_self",
    items = function(event)
        local context = event.context or {}
        local rounds = NativeShop.GetText("self.rounds", { count = Config.ammoRounds })
        return {
            {
                id = "give",
                label = NativeShop.GetText("self.give.label"),
                description = NativeShop.GetText("self.givesAWeaponFrom", { rounds = rounds }),
                tooltip = NativeShop.GetText("self.give.tooltip"),
                onSelect = function()
                    Admin.OpenPicker("weapons", context)
                end,
            },
            createWeaponsRow(context, {
                id = "give_all",
                label = NativeShop.GetText("self.giveAll.label"),
                description = NativeShop.GetText("self.givesEveryWeaponOn", { rounds = rounds }),
                tooltip = NativeShop.GetText("self.giveAll.tooltip"),
                prompt = NativeShop.GetText("self.giveAll.select"),
                action = "all",
            }),
            createWeaponsRow(context, {
                id = "ammo",
                label = NativeShop.GetText("self.ammo.label2"),
                description = NativeShop.GetText("self.givesTheWeaponIn", { rounds = rounds }),
                tooltip = NativeShop.GetText("self.ammo.tooltip"),
                prompt = NativeShop.GetText("self.ammo.select"),
                action = "ammo",
            }),
            createWeaponsRow(context, {
                id = "all_ammo",
                label = NativeShop.GetText("self.allAmmo.label"),
                description = NativeShop.GetText("self.givesRoundsOfEvery", { rounds = rounds }),
                tooltip = NativeShop.GetText("self.allAmmo.tooltip"),
                prompt = NativeShop.GetText("self.allAmmo.select"),
                action = "allAmmo",
            }),
            createWeaponsRow(context, {
                id = "remove",
                label = NativeShop.GetText("self.remove.label"),
                description = NativeShop.GetText("self.remove.description"),
                tooltip = NativeShop.GetText("self.die.tooltip"),
                prompt = { label = NativeShop.GetText("self.remove.remove.label"), hold = true },
                action = "remove",
            }),
        }
    end,
    onEnter = function(event)
        event.menu:SetSubtitle((event.context or {}).name or NativeShop.GetText("self.weapons.context.name"))
    end,
})
