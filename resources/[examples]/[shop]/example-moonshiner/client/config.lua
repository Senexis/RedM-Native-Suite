-- The moonshiner's settings

local Config = {}
ExampleMoonshiner.Config = Config

-- The chat command that opens the business
Config.command = "moonshiner"

-- How many bottles the stock holds; a batch that would go over fills it up to this
Config.maxBottles = 20

-- Each strength of mash: how many seconds a batch takes, how many bottles it makes
-- and what the mash costs, in dollars
-- The times are short so you can try the example; a real business would take
-- minutes
Config.strengths = {
    weak = { seconds = 20, bottles = 4, price = 50 },
    average = { seconds = 30, bottles = 6, price = 75 },
    strong = { seconds = 40, bottles = 8, price = 100 },
}
