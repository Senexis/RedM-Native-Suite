-- Checks & results: rows that say why they can't be used, and what a press did.
-- A disabled row, a stepper option and a grayed prompt each show their reason in
-- red as the tooltip; a handler shows its result on its row with item:ShowResult
-- or by returning ok and a text, and one that raises an error says so there too.
-- Rows and prompts with a cooldown gray out after a press and count down in the
-- tooltip; a press that fails gives the cooldown back.
-- The Server tab's rows call server callbacks (serverAction) or ask the server
-- from a handler (NativeShop.Request). The callbacks live in
-- server/server_actions.lua, where the core checks each call's ace, rate limit
-- and arguments before it runs, and the answer shows on the row. Value rows show
-- a change at once and go back by themselves when the server says no, and a call
-- that fails or gets no answer turns Select into Retry. Server Menu asks the
-- server to open a menu it sends (server/server_menus.lua)
-- The Busy tab's rows make their menu or their row busy while they work: a busy
-- menu locks and shows the busyspinner, and a busy row hides its prompts and shows
-- its progress while the rest of the menu stays usable

local Demo <const> = BaseDemos.Demo

-- How long the made-up server takes to answer
local SERVER_REPLY_MS <const> = 500

-- How long paying keeps the menu busy
local PAY_TIME_MS <const> = 3000

-- How long each fitting step takes
local FITTING_STEP_MS <const> = 1000

-- How long each crate takes to load
local CRATE_STEP_MS <const> = 1000

-- How often the Crates row checks for Stop while it loads a crate
local CRATE_CHECK_MS <const> = 100

-- How long each step of the shack takes
local SHACK_STEP_MS <const> = 500

-- The weather options: Storm needs the storm permission, and Snow is disabled
local WEATHER <const> = {
    "Sunny",
    "Rain",
    { label = "Storm", permission = "storm" },
    { label = "Snow", enabled = false, reason = "Too warm for snow" },
}

-- The counts the Beans row offers, as the server checks them
local BEAN_COUNTS <const> = { 1, 5, 20 }

-- How many steps the Tailored Coat's fitting takes, a second each
local FITTING_STEPS <const> = 5

-- How many crates the Crates row packs, one a second
local CRATE_COUNT <const> = 8

-- How many steps the Moonshine Shack's restock takes, half a second each
local SHACK_STEPS <const> = 10

-- The rows whose cooldowns the Reset Cooldowns row ends
local COOLDOWN_ROWS <const> = { "pump", "horse", "coin", "spam" }

NativeShop.SetPermission("storm", { allowed = false, reason = "Turn on Storm Access first" })

NativeShop.CreateMenu({
    id = "checks",
    title = "CHECKS & RESULTS",
    scene = "description",
    parent = "rows",
    tabs = {
        { id = "client", label = "On the Client" },
        { id = "server", label = "On the Server" },
        { id = "busy", label = "Busy" },
    },
    items = {
        {
            id = "sold_out",
            tabs = { "client" },
            label = "Sold Out",
            enabled = false,
            reason = "Sold out until Monday",
            description = "A disabled row with a reason: the reason shows in red in place of its tooltip",
            tooltip = "Restocked every Monday",
        },
        {
            id = "weather",
            tabs = { "client" },
            label = "Weather",
            options = WEATHER,
            prompts = { select = "Set" },
            description = "Storm needs a permission and Snow is disabled: on either, Set grays out and the tooltip says why",
            tooltip = "Step to Storm or Snow",
            onSelect = function(event)
                local option = WEATHER[event.item:GetValue() or 1]
                return true, ("Weather set to %s"):format(type(option) == "table" and option.label or option)
            end,
        },
        {
            id = "storm_access",
            tabs = { "client" },
            label = "Storm Access",
            toggle = true,
            description = "Allows or denies the permission the Storm option needs",
            tooltip = "Then step to Storm",
            onChange = function(event)
                NativeShop.SetPermission("storm", { allowed = event.value })
                return true, event.value and "Storm allowed" or "Storm denied"
            end,
        },
        {
            id = "bell",
            tabs = { "client" },
            label = "Bell",
            prompts = {
                select = { label = "Ring", enabled = false, reason = "The bell is broken" },
                option = "Look",
            },
            description = "A grayed prompt with a reason: the row's tooltip says why, and its other prompts still work",
            tooltip = "A brass bell",
            onOption = function()
                return true, "Cracked, but polished"
            end,
        },
        {
            id = "save",
            tabs = { "client" },
            label = "Save",
            prompts = { select = "Save", option = "Fail" },
            description = "item:ShowResult: Save shows a result as is, Fail one in red with the error sound",
            tooltip = "Try both prompts",
            onSelect = function(event)
                event.item:ShowResult(true, "Saved")
            end,
            onOption = function(event)
                event.item:ShowResult(false, "Disk full")
            end,
        },
        {
            id = "pay",
            tabs = { "client" },
            label = "Pay",
            prompts = { select = "Pay" },
            price = { cash = 1000 },
            description = "A handler that returns false and a reason after a wait, as after asking a server. The core holds Select on a price over $25",
            tooltip = "Held, then refused",
            onSelect = function()
                -- Stands in for the time a server takes to answer
                Wait(SERVER_REPLY_MS)
                return false, "Not enough money"
            end,
        },
        {
            id = "broken",
            tabs = { "client" },
            label = "Broken",
            prompts = { select = "Use" },
            description = "A handler that raises an error: the row says something went wrong, and the console has the error",
            tooltip = "Its handler fails",
            onSelect = function()
                error("The Broken row's handler fails on purpose.")
            end,
        },
        {
            id = "pump",
            tabs = { "client" },
            label = "Water Pump",
            cooldown = 5000,
            prompts = { select = "Pump", option = "Drink" },
            description = "A row with a cooldown: after Pump or Drink, both gray out for 5 seconds and the tooltip counts down",
            tooltip = "Works every 5 seconds",
            onSelect = function()
                return true, "A bucket of water"
            end,
            onOption = function()
                return true, "Cold and fresh"
            end,
        },
        {
            id = "horse",
            tabs = { "client" },
            label = "Horse",
            prompts = {
                select = "Pet",
                option = { label = "Whistle", cooldown = 3000 },
            },
            description = "A prompt with a cooldown: Whistle waits 3 seconds after each use, while Pet always works",
            tooltip = "Pet or whistle",
            onSelect = function()
                return true, "Your horse nickers"
            end,
            onOption = function()
                return true, "Your horse is on its way"
            end,
        },
        {
            id = "coin",
            tabs = { "client" },
            label = "Coin Toss",
            cooldown = 5000,
            prompts = { select = "Toss" },
            description = "A press that fails gives the cooldown back: tails lets you toss again at once, heads waits 5 seconds",
            tooltip = "Call heads",
            onSelect = function()
                if math.random(2) == 1 then return false, "Tails, toss again" end

                return true, "Heads"
            end,
        },
        {
            id = "reset_cooldowns",
            tabs = { "client" },
            label = "Reset Cooldowns",
            prompts = { select = "Reset" },
            description = "item:ClearCooldown ends the cooldowns of the rows above, and the Counter's on the server tab",
            tooltip = "Ends every cooldown",
            onSelect = function(event)
                for _, id in ipairs(COOLDOWN_ROWS) do
                    event.menu:GetItem(id):ClearCooldown()
                end

                return true, "Cooldowns ended"
            end,
        },
        {
            id = "ring",
            tabs = { "server" },
            label = "Bell",
            prompts = { select = "Ring" },
            serverAction = "ring",
            description = "serverAction calls a server callback on Select and shows its answer here; this one is audited in the server console",
            tooltip = "Rung by everyone",
        },
        {
            id = "beans",
            tabs = { "server" },
            label = "Beans",
            options = { "1 Can", "5 Cans", "20 Cans" },
            prompts = { select = "Buy" },
            description = "Buy sends the chosen count with NativeShop.Request; the server checks it, and answers with what is left of your $20",
            tooltip = NativeShop.GetText("checks.beans", { price = NativeShop.FormatMoney(2) }),
            onSelect = function(event)
                return NativeShop.Request("beans", BEAN_COUNTS[event.item:GetValue() or 1])
            end,
        },
        {
            id = "staff",
            tabs = { "server" },
            label = "Staff Door",
            prompts = { select = "Open" },
            serverAction = "staff",
            description = "Needs the basedemos.staff ace on the server; without it the server refuses, with the callback's reason",
            tooltip = "Staff only",
        },
        {
            id = "spam",
            tabs = { "server" },
            label = "Counter",
            prompts = { select = "Count" },
            serverAction = "spam",
            description = "Rate limited to 3 calls every 10 seconds; press quickly and Count grays out for as long as the server says, counting down",
            tooltip = "Press quickly",
        },
        {
            id = "slow",
            tabs = { "server" },
            label = "Slow Answer",
            prompts = { select = "Ask" },
            serverAction = "slow",
            description = "The server takes 3 seconds; the menu is busy meanwhile, with the spinner, and nothing takes input",
            tooltip = "Takes 3 seconds",
        },
        {
            id = "slow_row",
            tabs = { "server" },
            label = "Slow Row",
            prompts = { select = "Ask" },
            serverAction = "slow",
            busy = "item",
            description = 'The same slow call with busy = "item": only this row waits, with Processing in the spinner while it has focus, and the rest of the menu stays usable',
            tooltip = "Only this row waits",
        },
        {
            id = "server_broken",
            tabs = { "server" },
            label = "Broken",
            prompts = { select = "Use" },
            serverAction = "broken",
            description = "A callback that fails: the row says something went wrong, the server console has the error, and Select becomes Retry",
            tooltip = "Its callback fails",
        },
        {
            id = "lost",
            tabs = { "server" },
            label = "Lost Call",
            prompts = { select = "Call" },
            serverAction = "nowhere:ping",
            description = "Calls a resource that isn't running, so no answer comes; after 10 seconds the row says the server didn't answer, and Retry calls again",
            tooltip = "Takes 10 seconds",
        },
        {
            id = "time",
            tabs = { "server" },
            label = "Server Time",
            prompts = { select = "Ask" },
            description = "A handler of its own that calls NativeShop.Request and uses the value the server answers",
            tooltip = "Asked when pressed",
            onSelect = function()
                local ok, time = NativeShop.Request("time")
                if not ok then return false, time end

                return true, ("The server's clock says %s"):format(time)
            end,
        },
        {
            id = "lamp",
            tabs = { "server" },
            label = "Lamp",
            toggle = true,
            serverAction = "lamp",
            description = "A toggle with serverAction sends its new value when it changes; it shows at once, before the server's answer arrives a second later",
            tooltip = "Shows at once",
        },
        {
            id = "wager",
            tabs = { "server" },
            label = "Wager",
            range = { min = 0, max = 100, step = 10, format = "money" },
            value = 20,
            debounce = 300,
            serverAction = "wager",
            description = "The server refuses a wager over $50: the range goes back to where it was by itself, with the reason in red",
            tooltip = "House limit $50",
        },
        {
            id = "room",
            tabs = { "server" },
            label = "Room",
            options = { "Single", "Double", "Suite" },
            serverAction = "room",
            description = "A stepper with serverAction sends the chosen option on every change; the Suite is booked, so the stepper goes back by itself",
            tooltip = "The Suite is booked",
        },
        {
            id = "shaky",
            tabs = { "server" },
            label = "Shaky Switch",
            toggle = true,
            serverAction = "shaky",
            description = "Its callback fails every other call: the switch goes back, Select becomes Retry, and Retry sends the same change again",
            tooltip = "Fails every other call",
        },
        {
            id = "letter",
            tabs = { "server" },
            label = "Lost Letter",
            prompts = { select = "Read", option = "Send" },
            description = "Send asks a resource that isn't running, so after 10 seconds Send becomes Retry, while Read stays as it is",
            tooltip = "Send takes 10 seconds",
            onSelect = function()
                return true, "Nothing to read yet"
            end,
            onOption = function()
                local ok, reason = NativeShop.Request("nowhere:letter")
                if not ok then return false, reason end

                return true, "Sent"
            end,
        },
        {
            id = "server_menu",
            tabs = { "server" },
            label = "Server Menu",
            prompts = { select = "Open" },
            serverAction = "openMenu",
            serverArgs = function()
                return { Demo.GetOpenOptions() }
            end,
            description = "The server sends a menu of its own with NativeShop.OpenFor: its rows run their handlers on the server, with no client code. Back comes back here",
            tooltip = "Also /demos server",
        },
        {
            id = "clerk",
            tabs = { "busy" },
            label = "Pay the Clerk",
            prompts = { select = "Pay" },
            description = "A busy menu, as every press makes by default: for 3 seconds the prompts hide, nothing takes input, and the spinner shows Processing",
            tooltip = "Locks the menu",
            onSelect = function()
                Wait(PAY_TIME_MS)
                return true, "Paid"
            end,
        },
        {
            id = "fitting",
            tabs = { "busy" },
            label = "Tailored Coat",
            prompts = { select = "Fit" },
            busy = { scope = "menu", text = "Fitting", cancel = true },
            description = "A cancelable busy menu with its own text: the spinner shows Fitting with the progress, and only Back shows, as Cancel",
            tooltip = "Back cancels",
            onSelect = function(event)
                for step = 1, FITTING_STEPS do
                    if event.busy:IsCanceled() then return false, "Fitting stopped" end

                    event.busy:Set(step / FITTING_STEPS)
                    Wait(FITTING_STEP_MS)
                end

                return true, "Fitted"
            end,
        },
        {
            id = "crates",
            tabs = { "busy" },
            label = "Crates",
            prompts = { select = { label = "Pack", busy = { scope = "item", cancel = "Stop" } } },
            description = "A busy row: while it packs, its prompts hide but Back, which reads Stop, and the count shows on the right. Other rows keep working",
            tooltip = "Packs one crate a second",
            onSelect = function(event)
                for crate = 1, CRATE_COUNT do
                    -- The right side counts the crate it loads; Stop leaves that one
                    -- unpacked, so the crates before it are the ones packed
                    event.busy:Set(
                        crate / CRATE_COUNT,
                        NativeShop.GetText("checks.crate", {
                            count = crate,
                            total = CRATE_COUNT,
                        })
                    )

                    for _ = 1, CRATE_STEP_MS // CRATE_CHECK_MS do
                        if event.busy:IsCanceled() then
                            return true, NativeShop.GetText("checks.packed", { count = crate - 1 })
                        end

                        Wait(CRATE_CHECK_MS)
                    end
                end

                return true, NativeShop.GetText("checks.packed", { count = CRATE_COUNT })
            end,
        },
        {
            id = "still",
            tabs = { "busy" },
            label = "Copper Still",
            prompts = { select = "Brew" },
            busy = "item",
            description = "A timed busy row that outlives the shop: the batch cooks for a minute with the time left on the right, even after you close the shop. Back reads Dump",
            tooltip = "Cooks for a minute",
            onSelect = function(event)
                event.item:StartBusy({
                    durationMs = 60000,
                    remaining = true,
                    cancel = "Dump",
                    onCancel = function(canceled)
                        canceled.item:ShowResult(false, "Batch dumped")
                    end,
                    onDone = function(done)
                        done.item:ShowResult(true, "Batch ready")
                    end,
                })
            end,
        },
        {
            id = "stew",
            tabs = { "busy" },
            label = "Stew Pot",
            prompts = { select = "Cook" },
            busy = "item",
            description = "A busy row with the spinner: while the stew simmers, the spinner shows while this row has focus and hides when you move on",
            tooltip = "Simmers for 20 seconds",
            onSelect = function(event)
                event.item:StartBusy({
                    spinner = true,
                    text = "Simmering",
                    durationMs = 20000,
                    onDone = function(done)
                        done.item:ShowResult(true, "Stew ready")
                    end,
                })
            end,
        },
        {
            id = "business_row",
            tabs = { "busy" },
            label = "Business Row",
            description = "Opens a business row whose bar fills while it's busy",
            tooltip = "A busy row's bar",
            menu = {
                title = "CHECKS & RESULTS",
                subtitle = "Business Row",
                style = "business",
                items = {
                    {
                        id = "shack",
                        label = "Moonshine Shack",
                        image = Demo.ITEM,
                        text = "Restock the shelves",
                        progress = 0,
                        prompts = { select = { label = "Restock", busy = "item" } },
                        description = "A busy business row: the bar fills as it restocks, and its own value comes back once it's done",
                        tooltip = "Fills the bar",
                        onSelect = function(event)
                            for step = 1, SHACK_STEPS do
                                event.busy:Set(step / SHACK_STEPS)
                                Wait(SHACK_STEP_MS)
                            end

                            return true, "Restocked"
                        end,
                    },
                },
            },
        },
    },
})
