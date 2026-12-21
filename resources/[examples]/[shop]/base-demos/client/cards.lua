-- Cards and toasts, with an info card shown in place of the shop and a feed toast
-- that opens it

local Demo <const> = BaseDemos.Demo

-- How long a demo card stays up
local CARD_TIME_MS <const> = 4000

--- Shows a card for 4 seconds once it is on screen, then closes it, which brings
--- the shop back. A card that does not show within 10 seconds is closed at once.
---@param definition table The card, as NativeShop.ShowCard takes it.
function Demo.ShowCard(definition)
    NativeShop.ShowCard(definition)
    if NativeShop.WaitFor(NativeShop.IsCardShown, 10000) then
        Wait(CARD_TIME_MS)
    end

    NativeShop.CloseCard()
end

Demo.HORSE_CARD = {
    title = "Morgan",
    tip = "A calm, reliable horse",
    horse = {
        speed = { value = 6, equipment = 7, capacity = 8 },
        acceleration = { 4, equipment = 6 },
        coat = "Bay",
        handling = "Standard",
    },
}
Demo.CARD = { title = "Winter Coat", text = "Lined with wool for the cold months." }

NativeShop.CreateMenu({
    id = "cards",
    title = "CARDS & TOASTS",
    subtitle = "Outside the List",
    scene = "menu",
    parent = "menus",
    items = {
        {
            id = "card",
            label = "Info Card",
            description = "A card with a title and a text for 4 seconds, then the shop comes back",
            prompts = { select = "Show" },
            tooltip = "The shop hides while the card shows",
            onSelect = function()
                Demo.ShowCard(Demo.CARD)
            end,
        },
        {
            id = "horse_card",
            label = "Horse Card",
            description = "A horse's bars, coat and handling, with a tip line",
            prompts = { select = "Show" },
            tooltip = "The shop hides while the card shows",
            onSelect = function()
                Demo.ShowCard(Demo.HORSE_CARD)
            end,
        },
        {
            id = "toast",
            label = "Toast",
            description = "Closes the shop and shows a toast; its prompt opens the demos again",
            prompts = { select = "Show" },
            tooltip = "Hold the toast's prompt",
            onSelect = function()
                Demo.CloseShop()
                NativeShop.ShowToast({
                    title = "Native Suite",
                    text = "Open the demos again",
                    icon = { "generic_textures", "tick", color = "COLOR_WHITE" },
                    duration = 8000,
                    opens = "menus",
                    focus = "cards",
                })
            end,
        },
    },
})
