-- The general store's settings

local Config = {}
ExampleGeneralStore.Config = Config

-- The chat command that opens the store
Config.command = "general_store"

-- The cash the wallet holds each time the command opens the store, in dollars
Config.startingCash = 10.0

-- How many of a good the store stocks when the good sets no stock of its own
Config.defaultStock = 10
