-- The feed example's own texts: what each demo posts. {count} is a count,
-- {index} a toast's number and {seconds} the countdown's seconds

return {
    shard = {
        title = "Supply Train",
        subtitle = "Event Over",
        text = "Your posse won",
    },
    update = {
        lead = "Rival took the lead",
    },
    mission = {
        name = "The Iron Horse",
    },
    voice = {
        name = "Arthur Morgan",
    },
    help = {
        text = "A notice the demo finds by its text",
    },
    ticker = {
        text = "A ticker line at the middle right",
    },
    reticle = {
        points = "+5",
        penalty = "+10s",
    },
    transaction = {
        cash = "$12.50",
        bear = "Black Bear Pelt",
        revolver = "Double-Action Revolver",
        lost = "Lost {count} Arrows",
        long = "A long line that shows how the transaction shrinks a text that doesn't fit",
    },
    toast = {
        title = "Example Toast",
        text = "A plain toast with an icon",
        appTitle = "Player Menu",
        appText = "A toast whose prompt opens the player menu",
        appPrompt = "Hold ~INPUT_FEED_INTERACT~ to open",
        eventTitle = "Script Event",
        eventText = "A toast whose prompt sends a UI event",
        eventPrompt = "Hold ~INPUT_FEED_INTERACT~ to send",
        dualTitle = "Dual Layer",
        dualText = "An icon over a background",
        collectorTitle = "Collector",
        collectorText = "A toast that opens the collector's bag",
        naturalistTitle = "Naturalist",
        naturalistText = "A toast that opens the field guide",
        line = "A second line, with no app or event",
        nowTitle = "Right Away",
        nowText = "Shown at once instead of queuing",
        clearTitle = "Toast {index}",
        clearText = "Cleared with its channel",
    },
    rankUp = {
        title = "Rank Up",
        text = "Increased to 5",
    },
    alert = {
        warningTitle = "Warning",
        warningText = "Do you want to leave the posse?",
        errorTitle = "Alert",
        errorText = "The text you entered was empty. Please try again.",
        deathTitle = "Dead",
        countdownTitle = "Alert",
        countdownText = "Returning to Free Roam in {seconds}",
        noneTitle = "Loading",
        noneText = "An alert with no button. It goes away by itself in 5 seconds.",
    },
}
