-- The fishing example's own texts: the card's title, as the game words it, the
-- prompts, and each fish's name and description. {weight} is the catch's weight
-- and {fish} the fish's name

return {
    caught = "{weight} {fish}",
    poisoned = "{weight} poisoned {fish}",
    prompt = {
        keep = "Keep",
        release = "Throw Back",
    },
    fish = {
        bluegill = {
            name = "Bluegill",
            text = "A small, oily sunfish, best pan fried. Cheese makes a good bait.",
        },
        bullheadCatfish = {
            name = "Bullhead Catfish",
            text = "A bottom feeder with a squared tail, usually breaded and fried. It takes cornmeal.",
        },
        chainPickerel = {
            name = "Chain Pickerel",
            text = "A lively fighter of the pike family with flaky meat. It favors cornmeal bait.",
        },
        largemouthBass = {
            name = "Largemouth Bass",
            text = "An anglers' favorite that fights harder than it tastes. It likes crayfish.",
        },
        muskie = {
            name = "Muskie",
            text = "The largest of the pikes, slow to tire on the line. River lures work best.",
        },
        perch = {
            name = "Perch",
            text = "A small striped fish with sweet meat, common in lakes. Worms do well.",
        },
        steelheadTrout = {
            name = "Steelhead Trout",
            text = "A strong swimmer of cold rivers with tender pink meat. River lures work best.",
        },
        sockeyeSalmon = {
            name = "Sockeye Salmon",
            text = "A red-backed salmon of the northern rivers, rich and oily. River lures work best.",
        },
    },
}
