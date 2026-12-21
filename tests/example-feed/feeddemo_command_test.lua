-- Integration tests for example-feed's /feeddemo command, run against the mock
-- of the feed natives: every demo posts, the clear demo clears the toasts
-- channel, and the game update demo asks for native-hud

local lu = require("luaunit")
local Fixture = require("support.fixture")

-- The demos /feeddemo takes
local DEMOS <const> = {
    "shard",
    "shard2",
    "shard3",
    "update",
    "mission",
    "reticle",
    "reticle2",
    "cash",
    "pelt",
    "weapon",
    "loss",
    "long",
    "toast",
    "app",
    "event",
    "dual",
    "dual2",
    "now",
    "collector",
    "naturalist",
    "rankup",
    "warning",
    "error",
    "death",
    "countdown",
    "locked",
    "voice",
    "help",
    "ticker",
    "clear",
}

-- The game's toasts channel
local TOASTS_CHANNEL <const> = 6

TestFeedDemoCommand = {}

function TestFeedDemoCommand:setUp()
    self.mock = Fixture.NewMock()
    require("mocks.feed").Install(self.mock)
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/[examples]/example-feed")
end

function TestFeedDemoCommand:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Runs /feeddemo with a demo, then runs frames.
---@param demo string
---@param frames integer? The frames to run; 2 when nil.
function TestFeedDemoCommand:RunDemo(demo, frames)
    Fixture.RunCommand(self.mock, "feeddemo", { demo }, frames or 2)
end

for _, demo in ipairs(DEMOS) do
    TestFeedDemoCommand["test_" .. demo .. "_posts"] = function(self)
        self:RunDemo(demo)

        lu.assertTrue(#self.mock.feedPosts > 0)
    end
end

function TestFeedDemoCommand:test_clear_reads_toasts_channel_after_2_seconds()
    self:RunDemo("clear", 130)

    lu.assertEquals(self.mock.feedReads[1], TOASTS_CHANNEL)
end

function TestFeedDemoCommand:test_clear_clears_toasts_channel_after_2_seconds()
    self:RunDemo("clear", 130)

    lu.assertEquals(self.mock.clearedFeedChannels[1][1], TOASTS_CHANNEL)
end

function TestFeedDemoCommand:test_update_asks_to_start_native_hud_when_it_is_missing()
    self:RunDemo("update")

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "start native-hud and post it again")
end

function TestFeedDemoCommand:test_off_takes_alert_off()
    self:RunDemo("countdown")
    local alert = self.mock.feedPosts[#self.mock.feedPosts]

    self:RunDemo("off")

    lu.assertEquals(self.mock.clearedStickyMessages, { alert.id })
end

function TestFeedDemoCommand:test_off_takes_message_off()
    self:RunDemo("toast")
    local toast = self.mock.feedPosts[#self.mock.feedPosts]

    self:RunDemo("off")

    lu.assertEquals(self.mock.removedToasts, { toast.id })
end

function TestFeedDemoCommand:test_off_takes_ticker_off()
    self:RunDemo("ticker")
    local ticker = self.mock.feedPosts[#self.mock.feedPosts]

    self:RunDemo("off")

    lu.assertEquals(self.mock.removedToasts, { ticker.id })
end

function TestFeedDemoCommand:test_countdown_updates_alert_each_second()
    self:RunDemo("countdown")
    local alert = self.mock.feedPosts[#self.mock.feedPosts]

    self.mock.ticks(70)

    lu.assertEquals(self.mock.feedCalls.updateAlert[1], alert.id)
end

function TestFeedDemoCommand:test_takes_alert_off_when_example_stops()
    self:RunDemo("countdown")
    local alert = self.mock.feedPosts[#self.mock.feedPosts]

    self.mock.stop("example-feed")

    lu.assertEquals(self.mock.clearedStickyMessages, { alert.id })
end

os.exit(lu.LuaUnit.run())
