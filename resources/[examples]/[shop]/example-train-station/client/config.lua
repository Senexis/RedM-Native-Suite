-- The train station's settings

local Config = {}
ExampleTrainStation.Config = Config

-- The chat command that opens the ticket office
Config.command = "train_station"

-- How close the player is to a station, in meters, to count as being at it
-- Its row is then disabled and has no fare
Config.hereDistance = 150.0

-- The fare for each kilometer to a station, in dollars, rounded to whole dollars
Config.farePerKm = 1

-- The lowest fare, in dollars, however close the station is
Config.minimumFare = 1

-- How long the screen takes to fade out and back in around the trip, in ms
Config.fadeMs = 1000
