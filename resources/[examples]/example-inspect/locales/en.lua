-- The inspect example's own texts: the card's tips, the worn weapon's name and the
-- made-up weapon /inspect demo shows. The game's own tips say the same. {name} is
-- the weapon's name

return {
    tip = {
        clean = "Weapon is clean",
        dirty = "Weapon needs cleaning",
        worn = "Weapon cannot be cleaned further",
    },
    worn = "Worn {name}",
    demo = {
        title = "Custom Rifle",
        tip = "Every bar, set by hand",
    },
}
