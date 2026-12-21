-- The bounty example's own texts: what the posters say, the board's prompt and
-- the example's notices. {name} is a bounty's name

return {
    header = {
        wanted = "WANTED",
        deadOrAlive = "DEAD OR ALIVE",
        legendary = "LEGENDARY BOUNTY",
    },
    reward = {
        low = "REWARD $",
        medium = "REWARD $$",
        high = "REWARD $$$",
    },
    bounty = {
        thief = {
            name = "Cyrus Bell",
            body = "For the theft of a strongbox from the Valentine bank. Brought in alive for the full reward.",
        },
        rustler = {
            name = "Hattie Moss",
            body = "For rustling cattle across the Heartlands. Last seen near Flatneck Station.",
        },
        arsonist = {
            name = "Elias Crane",
            body = "For setting fire to the Emerald Ranch barn. Armed and dangerous.",
        },
        robber = {
            name = "The De la Mare Gang",
            body = "For robbing the stagecoach to Strawberry. Bethanie de la Mare, Cavendish Allen and Obadiah Fitch ride together.",
        },
        forger = {
            name = "Amos Pike",
            body = "For forging bank notes in Rhodes. Wanted alive to name his partners.",
        },
    },
    legendary = {
        alcazar = "Barbarella Alcazar",
        finley = 'Gene "Beau" Finley',
    },
    prompt = "Bounty Board",
    notice = {
        accepted = "Bounty accepted: {name}. Bring them in.",
        busy = "You are already hunting {name}.",
        turnedIn = "Bounty turned in: {name}.",
        nothing = "You are not hunting anybody.",
        legendary = "Legendary bounties are on the board's last poster.",
    },
}
