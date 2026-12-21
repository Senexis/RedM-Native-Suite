-- The general store's texts that count or hold amounts; the others are written in
-- place

return {
    store = {
        buy = { one = "Buy", other = "Buy {count}x" },
        bought = { one = "Bought", other = "Bought {count}x" },
        tooltip = "In stock: {stock}    Bought: {bought}    Cash: {cash}",
        outOfStock = "Out of stock",
        short = "Not enough money: you have {cash}",
    },
}
