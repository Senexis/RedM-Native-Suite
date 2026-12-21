-- Sale and new marks carry up. A row that opens a menu shows the sale icon when a
-- row inside is on sale (however deep), else the star when one is new. Sale beats
-- new

local Demo <const> = BaseDemos.Demo

NativeShop.CreateMenu({
    id = "marks_sale",
    title = "SALE & NEW",
    subtitle = "A Sale Inside",
    parent = "marks",
    items = {
        {
            label = "On Sale",
            sale = true,
            tooltip = "This row's sale shows on the row that opened this menu",
        },
        { label = "Full Price", tooltip = "No mark" },
    },
})

NativeShop.CreateMenu({
    id = "marks_new",
    title = "SALE & NEW",
    subtitle = "A New Row Inside",
    parent = "marks",
    items = {
        {
            id = "new",
            label = "New Row",
            new = true,
            tooltip = "This row's star shows on the row that opened this menu",
        },
        {
            label = "Switch the Row Above",
            description = "new, then sale, then neither",
            tooltip = "Select: new, then sale, then nothing; go Back to see it carried up",
            onSelect = function(event)
                local row = event.menu:GetItem("new")
                if row:GetNew() then
                    row:Update({ new = false, sale = true })
                elseif row:GetSale() then
                    row:Update({ sale = false })
                else
                    row:Update({ new = true, sale = NativeShop.unset })
                end
            end,
        },
    },
})

NativeShop.CreateMenu({
    id = "marks_deep",
    title = "SALE & NEW",
    subtitle = "Two Menus Down",
    parent = "marks_both",
    items = {
        { label = "On Sale", sale = true, tooltip = "Two menus down, and still carried up" },
    },
})

NativeShop.CreateMenu({
    id = "marks_both",
    title = "SALE & NEW",
    subtitle = "Both Inside",
    parent = "marks",
    items = {
        { label = "New Row", new = true, tooltip = "A star here" },
        { label = "Goes Deeper", opens = "marks_deep", tooltip = "A sale one menu further down" },
    },
})

-- The rows that are new until you have been on them
local UNSEEN <const> = { "hat", "boots", "gloves" }

NativeShop.CreateMenu({
    id = "marks_unseen",
    title = "SALE & NEW",
    subtitle = "New Until Seen",
    parent = "marks",
    items = {
        {
            id = "hat",
            label = "Hat",
            new = "unseen",
            tooltip = "Its star went as soon as you were here",
        },
        {
            id = "boots",
            label = "Boots",
            new = "unseen",
            tooltip = "Its star goes once you are here",
        },
        {
            id = "gloves",
            label = "Gloves",
            new = "unseen",
            tooltip = "Its star goes once you are here",
        },
        {
            label = "Mark as New Again",
            description = "A resource saves what was seen its own way; this one forgets it",
            onSelect = function(event)
                for _, id in ipairs(UNSEEN) do
                    event.menu:GetItem(id):SetNew("unseen")
                end

                return true, "Every row is new again"
            end,
            tooltip = "Brings the stars back; go Back to see them carried up",
        },
    },
})

NativeShop.AddEventHandler("seen", function(event)
    Demo.Say(("Row '%s' was seen."):format(tostring(event.item and event.item.id)))
end)

NativeShop.CreateMenu({
    id = "marks",
    title = "SALE & NEW",
    subtitle = "Carried Up",
    parent = "rows",
    items = {
        {
            label = "A Sale Inside",
            opens = "marks_sale",
            tooltip = "The sale icon comes from a row inside",
        },
        {
            label = "A New Row Inside",
            opens = "marks_new",
            tooltip = "The star comes from a row inside",
        },
        {
            label = "Both Inside",
            opens = "marks_both",
            tooltip = "A sale two menus down wins over a star",
        },
        {
            label = "New Until Seen",
            opens = "marks_unseen",
            tooltip = "Stars that go once you have been on their row",
        },
        {
            label = "Sets Its Own",
            opens = "marks_sale",
            sale = false,
            tooltip = "This row says no mark, so none is carried up",
        },
    },
})
