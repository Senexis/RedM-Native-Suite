-- The death example's own texts: what the screen says after the player used
-- Parley, Press Charges or Feud, and the made-up killer /death show uses. The
-- game's own texts (Killed by, the causes, the prompts) come from the game.
-- {name} is the killer's name

return {
    used = {
        parley = "You parleyed with {name}",
        pressCharges = "You pressed charges against {name}",
        feud = "You challenged {name} to a Feud",
    },
    sample = {
        killer = "Wade Barrow",
        posse = "The Barrow Boys",
    },
}
