-- The shelf example's own texts: what the commands and the shelf events print.
-- {item} is the item's name, {price} its price

return {
    usage = "/shelf [steal | take | sale | lock | ammo | off]",
    stocked = "The general store's shelves are stocked. Walk up to its goods.",
    mode = "The shelves are in {mode} mode.",
    sale = "The goods are on sale: {on}.",
    lock = "The Buy, Steal and Take prompts are dimmed: {on}.",
    ammo = "The sweet corn can's examine card shows an ammo line: {on}.",
    off = "The shelves are empty of answers again.",
    examine = "You examine {item}.",
    putBack = "You put {item} back.",
    buy = "You bought {item} for ${price}. The example charges nothing.",
    take = "You took {item}.",
    steal = "You stole {item}. The example adds no bounty.",
}
