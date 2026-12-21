-- The weapon locker example's own texts: what the commands print and the server's
-- refusal

return {
    moved = "{weapon}: {from} to {to}",
    canceled = "The example refused storing your last long arm.",
    keepLongArm = "Keep one long arm with you.",
    -- The All tab's footer: where the focused weapon is
    places = {
        locker = "Stored in your Weapon Locker",
        horse = "Stowed on your horse",
        equipped = "Equipped",
    },
    usage = "/locker [nohorse|nooffhand|equipped|server]",
}
