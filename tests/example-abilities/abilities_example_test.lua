-- Integration tests for example-abilities, run against the mock with
-- native-abilities: ranks that lock cards and slots, buying, equipping, XP and
-- upgrading through its server, gold pricing, saving and /abilities_admin

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Abilities = require("support.abilities")

local EXAMPLE <const> = "example-abilities"
local FOLDER <const> = "resources/[examples]/example-abilities/"

local BUY <const> = "ABILITY_CARD_UI_EVENT_BUY_CARD_EVENT"

TestAbilitiesExample = {}

function TestAbilitiesExample:setUp()
    self.mock = Fixture.NewMock()
    self.app, self.machine = Abilities.Start(self.mock)
    self.mock.globals.GetPlayerIdentifierByType = function(player)
        return "license:" .. tostring(player)
    end

    self.mock.startServer(EXAMPLE, {
        "resources/native-lib/server/init.lua",
        FOLDER .. "namespace.lua",
        FOLDER .. "config.lua",
        "resources/native-abilities/server/api.lua",
        FOLDER .. "server/main.lua",
    })
    self.mock.start(EXAMPLE, {
        "resources/native-lib/client/init.lua",
        FOLDER .. "namespace.lua",
        FOLDER .. "config.lua",
        "resources/native-abilities/client/api.lua",
        FOLDER .. "client/main.lua",
    })
    self.mock.ticks(10)

    self.paint = self:Call("GetCard", "paint_it_black")
end

function TestAbilitiesExample:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls an API function as the consumer.
---@param name string The function's name.
---@param ... any Its arguments.
---@return any ... What it returns.
function TestAbilitiesExample:Call(name, ...)
    local arguments = table.pack(...)
    return Abilities.CallApi(self.mock, function(api)
        return api[name](table.unpack(arguments, 1, arguments.n))
    end)
end

--- Calls a method of a handle as the consumer.
---@param handle table The handle.
---@param method string The method's name.
---@param ... any Its arguments.
---@return any ... What it returns.
function TestAbilitiesExample:CallMethod(handle, method, ...)
    return Abilities.CallMethod(self.mock, handle, method, ...)
end

--- Gets a tier of Paint It Black.
---@param number integer The tier's number.
---@return table tier
function TestAbilitiesExample:GetPaintTier(number)
    return self:CallMethod(self.paint, "GetTier", number)
end

--- Runs /abilities_admin from the server console on the mock's player.
---@param ... string Its arguments.
function TestAbilitiesExample:RunAdmin(...)
    local command = self.mock.commands.abilities_admin
    local arguments = { ... }
    arguments[#arguments + 1] = "@" .. self.mock.serverId
    self.mock.run(command.resource, command.handler, 0, arguments)
    self.mock.ticks(10)
end

--- Opens the app as the consumer and loads its pages.
---@return boolean ok
function TestAbilitiesExample:Open()
    local ok = self:Call("Open")
    self.mock.ticks(2)
    Abilities.Send(self.mock, "NEW_PAGE", "ABILITY_CARD_UI_EVENT_MENU_LOAD_LOCAL_PLAYER_EVENT")
    return ok
end

--- Posts a UI event on a card's container.
---@param event string The event's type.
---@param parameter string Its hash parameter.
---@param id string The card's id.
function TestAbilitiesExample:SendOnCard(event, parameter, id)
    Abilities.Send(self.mock, event, parameter, Abilities.CardPath(self.mock, id))
end

--- Ranks the player up to 12, opens the app and buys Paint It Black.
function TestAbilitiesExample:BuyPaint()
    self:RunAdmin("rank", "12")
    self:Open()
    self:SendOnCard("ITEM_SELECTED", BUY, "paint_it_black")
end

function TestAbilitiesExample:test_locks_card_above_player_rank()
    lu.assertTrue(self:CallMethod(self.paint, "GetLocked"))
    lu.assertFalse(self:CallMethod(self.paint, "GetOwned"))
end

function TestAbilitiesExample:test_locks_slot_above_player_rank()
    lu.assertTrue(self:CallMethod(self:Call("GetSlot", 2), "GetLocked"))
end

function TestAbilitiesExample:test_admin_rank_unlocks_card_and_slot()
    self:RunAdmin("rank", "12")

    lu.assertFalse(self:CallMethod(self.paint, "GetLocked"))
    lu.assertFalse(self:CallMethod(self:Call("GetSlot", 2), "GetLocked"))
end

function TestAbilitiesExample:test_cards_open()
    lu.assertTrue(self:Open())
end

function TestAbilitiesExample:test_buy_owns_card_with_next_tier_xp_to_reach()
    self:BuyPaint()

    lu.assertTrue(self:CallMethod(self.paint, "GetOwned"))
    lu.assertEquals(self:CallMethod(self.paint, "GetProgressMax"), 2500)
end

function TestAbilitiesExample:test_buy_leaves_next_tier_needing_xp()
    self:BuyPaint()

    lu.assertNotEquals(self:CallMethod(self:GetPaintTier(2), "GetNote"), false)
    lu.assertFalse(self:CallMethod(self:GetPaintTier(2), "GetReady"))
end

function TestAbilitiesExample:test_refusal_shows_in_footer()
    self:RunAdmin("rank", "12")
    self:Open()

    self:SendOnCard("ITEM_SELECTED", BUY, "slow_and_steady")

    lu.assertEquals(Abilities.Field(self.mock, "ability_card_footer_text"), "Reach rank 24 to buy this card.")
    lu.assertTrue(Abilities.Field(self.mock, "ability_card_footer_warning_state"))
end

function TestAbilitiesExample:test_every_loadout_slot_has_footer()
    self:Open()

    for slot = 0, 3 do
        Abilities.Send(self.mock, "ITEM_FOCUSED", "ABILITY_CARD_UI_EVENT_LOADOUT_CARD_FOCUS_EVENT", "Loadout_Ability_Card_Root_" .. slot)

        lu.assertNotEquals(Abilities.Field(self.mock, "ability_card_footer_text") or "", "", "slot " .. slot)
    end
end

function TestAbilitiesExample:test_every_browsed_card_has_footer()
    self:BuyPaint()
    local cards = self:Call("GetCards")
    local checked = 0

    for _, card in ipairs(cards) do
        local path = Abilities.CardPath(self.mock, card.id)
        if Abilities.Field(self.mock, path .. ".ability_card_ability_hash") ~= nil then
            Abilities.Send(self.mock, "ITEM_FOCUSED", "ABILITY_CARD_UI_EVENT_FOCUS_EVENT", path)

            lu.assertNotEquals(Abilities.Field(self.mock, "ability_card_footer_text") or "", "", card.id)
            checked = checked + 1
        end
    end

    lu.assertTrue(checked > 0)
end

function TestAbilitiesExample:test_equip_fills_slot_and_goes_back()
    self:BuyPaint()

    Abilities.Send(self.mock, "ITEM_SELECTED", "ABILITY_CARD_UI_EVENT_LOADOUT_CARD_SELECT_SLOT_EVENT", "Loadout_Ability_Card_Root_0")
    self:SendOnCard("ITEM_SELECTED", "ABILITY_CARD_UI_EVENT_EQUIP_CARD_EVENT", "paint_it_black")

    lu.assertEquals(self:CallMethod(self:Call("GetSlot", 1), "GetCard").id, "paint_it_black")
    lu.assertEquals(Abilities.LastTransition(self.machine), self.mock.u32(self.mock.joaat("back")))
end

function TestAbilitiesExample:test_admin_xp_stops_at_next_tier_and_makes_it_ready()
    self:BuyPaint()

    self:RunAdmin("xp", "5000", "paint_it_black")

    lu.assertEquals(self:CallMethod(self.paint, "GetProgress"), 2500)
    lu.assertTrue(self:CallMethod(self:GetPaintTier(2), "GetReady"))
end

function TestAbilitiesExample:test_upgrade_raises_tier_and_starts_xp_again()
    self:BuyPaint()
    self:RunAdmin("xp", "5000", "paint_it_black")

    self:SendOnCard("ITEM_SELECTED", "ABILITY_CARD_UI_EVENT_VIEW_UPGRADES_EVENT", "paint_it_black")
    Abilities.Send(self.mock, "ITEM_SELECTED", "ABILITY_CARD_UI_EVENT_UPGRADE_CARD_EVENT", "Upgrade_Ability_Card_Root_1")

    lu.assertEquals(self:CallMethod(self.paint, "Get", "tier"), 2)
    lu.assertEquals(self:CallMethod(self.paint, "GetProgress"), 0)
end

function TestAbilitiesExample:test_admin_gold_sets_every_tier_price()
    self:RunAdmin("gold")

    local tier = self:CallMethod(self:Call("GetCard", "focus_fire"), "GetTier", 1)
    lu.assertEquals(self:CallMethod(tier, "GetPrice").gold, 5)
end

function TestAbilitiesExample:test_saves_state_in_kvp()
    self:BuyPaint()

    local kvp = self.mock.kvp["server:" .. EXAMPLE]
    lu.assertNotNil(kvp["example-abilities:license:" .. self.mock.serverId])
end

function TestAbilitiesExample:test_keeps_player_cards_when_app_closes()
    self:BuyPaint()

    self:Call("Close")
    self.mock.ticks(2)

    lu.assertTrue(self:CallMethod(self.paint, "GetOwned"))
end

os.exit(lu.LuaUnit.run())
