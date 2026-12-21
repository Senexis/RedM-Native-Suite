-- The core's settings, for how the shop feels and the defaults a server picks
-- Shops can still change most of them with open options and menu keys

local Config = {}
NativeShop.Config = Config

-- Whether holding Back closes the whole shop
-- A shop can still turn it off with the holdToClose open option or menu key
Config.holdToClose = true

-- How long Back is held before the prompt reads "Closing..."
Config.holdToCloseLabelMs = 300

-- How long Back is held before the shop closes
Config.holdToCloseMs = 1250

-- Whether the player can walk while a shop is open, unless the shop says otherwise
Config.allowWalking = false

-- Whether the game's orbit camera is used while a shop is open, unless it says not
Config.orbitCamera = false

-- Whether a shop closes when one of the interrupt checks starts while it is
-- open: true, false, or "walking" for the shops the player can walk in
-- (allowWalking), unless the shop says otherwise. Idle closes a shop whatever
-- this says
Config.closeOnInterrupt = "walking"

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu")

-- What a prompt press makes busy while its handler runs, unless the prompt, its
-- row or its menu says otherwise: "menu" locks the whole menu, "item" only the
-- pressed row, and false nothing (busy.lua). The text is a game text key for what
-- the busyspinner shows by default; nil shows the game's "Processing"
-- (SHOP_PROCESSING). A busy shows (hidden prompts, grayed rows, the spinner) only
-- once it has lasted showDelayMs, so a quick press doesn't flash it; its controls
-- go off at once
Config.busy = {
    scope = "menu",
    text = nil,
    showDelayMs = 250,
}

-- An options row with at least this many options gets the Type prompt, which opens
-- the keyboard to jump straight to an option by its name or number (a range row
-- always gets it); a row turns it on or off with typeIn
Config.typeInOptions = 10

-- How long a menu whose items builder waits may take before it shows with a
-- Loading row instead of its items
Config.loadingRowAfterMs = 250

-- A row with prefetch = true runs the items builder of the menu it opens once it
-- has had focus for delayMs, so scrolling past it asks nothing; the rows built are
-- shown when that menu is entered within keepMs (or its own cache, when longer)
Config.prefetch = {
    delayMs = 250,
    keepMs = 10000,
}

-- In debug mode, how many rows a menu may have before a warning suggests a lazy
-- list
Config.rowWarningCount = 250

-- Prices: Select on a row whose total is over this many dollars has to be held, so
-- nothing is bought by accident (a gold price is always held), unless the row's
-- own prompts.select.hold says otherwise
Config.holdToBuyOverCash = 25

-- Prices: a cash total over this many dollars gets the Use Gold prompt on Toggle,
-- which switches the price to gold and back (a price that sets both cash and gold
-- always gets it); a row turns it off with convert = false
Config.convertOverCash = 25

-- Prices: how many dollars one gold bar is worth when a cash price is converted,
-- unless the price sets its own dollarsPerGold
Config.dollarsPerGold = 25

-- How long a toast stays when it sets no duration
Config.toastDurationMs = 5000

-- How long a notice stays when NativeShop.Notify is given no time
Config.notifyDurationMs = 4000

-- How long to wait after the shop closes before a card shows
Config.cardDelayMs = 1500

-- The rows of the core's settings menu ("native-shop:settings", which any resource
-- can link to), where each player picks their own: false hides a row, and a
-- player's earlier pick for a hidden hold-to-close no longer counts. A pick only
-- stands in for this config: what a shop or menu sets itself still wins
Config.settingsMenu = {
    language = true, -- The language of every resource's own texts
    units = true, -- The units of the formats, as NativeShop.SetUnits picks them
    holdToClose = true, -- Whether holding Back closes the shop, over Config.holdToClose
}

-- How long a key bound with NativeShop.BindKey is held when it sets no hold time
Config.bindKeyHoldMs = 250
