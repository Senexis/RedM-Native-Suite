-- The camp the ledger keeps, as the story camps keep theirs: its funds, who gave
-- what, and the upgrades it can buy. The camps write their ledger like this:
--   page 1, contributions: the camp's name, the balance carried over, one row per
--   gift (who gave, what and how much) and the camp's funds as the total
--   upgrades pages: four levels, the bought ones struck through and the next one
--   shown with its price; a restock line, when the upgrade has one, with a price
--   per bought level, the lower ones struck through
--   half pages: one upgrade each, its notes struck through and its price crossed
--   out once bought
-- Buying takes the price from the camp's funds. native-ledger only shows the
-- pages and says what the player picked: every rule is here

local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Feed <const> = NativeLib.Feed
local Config <const> = ExampleLedger.Config

-- How many pages the book has: three spreads
local PAGE_COUNT <const> = 6

-- The upgrades with levels, each on its own page: the sketch, whether it has a
-- restock line, and the price of each level and each restock
local LEVELED <const> = {
    provisions = {
        page = 2,
        sketch = "LEDGER_CAMP_PROVISIONS",
        prices = { 0, 100, 150, 250 },
        restocks = { 10, 20, 30, 40 },
    },
    lodging = {
        page = 3,
        sketch = "LEDGER_CAMP_TENT",
        prices = { 0, 60, 120, 200 },
    },
}

-- The upgrades on half pages: their page, half, sketch and price
local HALVES <const> = {
    boat = { page = 4, half = "top", sketch = "LEDGER_CAMP_BOAT", price = 40 },
    horse = { page = 4, half = "bottom", sketch = "LEDGER_CAMP_HORSE_STATION", price = 50 },
    chickens = { page = 5, half = "top", sketch = "LEDGER_CAMP_CHICKENS", price = 30 },
    tools = { page = 5, half = "bottom", sketch = "LEDGER_CAMP_LEATHER_WORKING_TOOLS", price = 60 },
}

-- The gifts the ledger starts with: who gave, what and how much
local STARTING_GIFTS <const> = {
    { "dutch", "cash", 100 },
    { "hosea", "jewelry", 45 },
    { "pearson", "pelts", 20 },
    { "strauss", "cash", 35 },
}

---@class Camp
---@field funds number The camp's funds, in dollars.
---@field gifts table[] The gifts, oldest first: { member, what, dollars }.
---@field levels table<string, integer> How many levels of each upgrade are bought.
---@field bought table<string, boolean> The half-page upgrades bought.
---@field targets table<string, table> What each price the player can pick buys,
--- by its handle's id.
local Camp = {
    funds = Config.startingFunds,
    gifts = {},
    levels = { provisions = 1, lodging = 1 },
    bought = {},
    targets = {},
}
ExampleLedger.Camp = Camp

for _, gift in ipairs(STARTING_GIFTS) do
    Camp.gifts[#Camp.gifts + 1] = gift
end

--- Gets one of the example's texts, read when it shows so it follows the
--- language.
---@param key string The text's key in locales/en.lua.
---@param values table? The values for its placeholders.
---@return table text
local function getText(key, values)
    return Text.GetText(key, values)
end

--- Tells the player what happened, at the top left.
---@param key string The notice's key under notice in locales/en.lua.
---@param values table? The values for its placeholders.
local function notify(key, values)
    Feed.PostHelp(Text.Translate("notice." .. key, values), 4000)
end

--- Plays one of the ledger's sounds.
---@param name string "PURCHASE" or "UNAFFORDABLE".
local function playSound(name)
    PlaySoundFrontend(name, "Ledger_Sounds", true, 0)
end

-- ===================================================================
-- Writing the Ledger
-- ===================================================================

--- Writes the contributions page: the camp's name, the balance carried over, the
--- gifts (the newest 12) and the funds.
local function writeContributions()
    local contributions = NativeLedger.GetPage(1):GetContributions()
    contributions:Set({
        visible = true,
        title = getText("camp"),
        carriedVisible = true,
        carried = Format.Money(Config.startingFunds),
        totalVisible = true,
        total = Format.Money(Camp.funds),
    })

    local first = math.max(1, #Camp.gifts - NativeLedger.ROW_COUNT + 1)
    for row = 1, NativeLedger.ROW_COUNT do
        local gift = Camp.gifts[first + row - 1]
        local handle = contributions:GetRow(row)
        if gift then
            handle:Set({
                visible = true,
                name = getText("member." .. gift[1]),
                description = getText("given." .. gift[2]),
                price = Format.Money(gift[3]),
            })
        else
            handle:SetVisible(false)
        end
    end
end

--- Writes an upgrade with levels on its page: the bought levels struck through,
--- the next one with its price, and the restock prices of the bought levels.
---@param name string The upgrade's name in LEVELED.
local function writeLeveled(name)
    local upgrade = LEVELED[name]
    local level = Camp.levels[name]
    local part = NativeLedger.GetPage(upgrade.page):GetUpgrades()
    part:Set({
        visible = true,
        title = getText(("upgrade.%s.title"):format(name)),
        subtitle = upgrade.restocks and getText(("upgrade.%s.subtitle"):format(name)) or false,
        sketch = upgrade.sketch,
        restock = upgrade.restocks ~= nil,
    })

    for number = 1, NativeLedger.UPGRADE_COUNT do
        local entry = part:GetUpgrade(number)
        entry:Set({
            visible = number <= level + 1,
            title = getText(("upgrade.%s.levels.%d"):format(name, number)),
            notes = getText(("upgrade.%s.notes.%d"):format(name, number)),
            crossedOut = number <= level,
            price = number > level and Format.Money(upgrade.prices[number]) or "",
        })
        Camp.targets[entry.id] = { kind = "level", name = name, number = number }

        if upgrade.restocks then
            local restock = part:GetRestock(number)
            restock:Set({
                visible = number <= level,
                price = Format.Money(upgrade.restocks[number]),
                crossedOut = number < level,
            })
            Camp.targets[restock.id] = { kind = "restock", name = name, number = number }
        end
    end
end

--- Writes a half-page upgrade: its notes struck through and its price crossed out
--- once bought.
---@param name string The upgrade's name in HALVES.
local function writeHalf(name)
    local upgrade = HALVES[name]
    local bought = Camp.bought[name] == true
    local half = NativeLedger.GetPage(upgrade.page):GetHalf(upgrade.half)
    half:Set({
        visible = true,
        title = getText(("upgrade.%s.title"):format(name)),
        notes = getText(("upgrade.%s.notes"):format(name)),
        sketch = upgrade.sketch,
        crossedOut = bought,
        price = Format.Money(upgrade.price),
        priceCrossedOut = bought,
    })
    Camp.targets[half.id] = { kind = "half", name = name }
end

--- Writes the whole ledger: the book's pages, the contributions and every upgrade.
function Camp.Write()
    NativeLedger.GetBook():SetPages(PAGE_COUNT)
    writeContributions()
    for name in pairs(LEVELED) do
        writeLeveled(name)
    end

    for name in pairs(HALVES) do
        writeHalf(name)
    end
end

-- ===================================================================
-- Buying & Giving
-- ===================================================================

--- Gets what a price buys and costs, and whether it can be bought now.
---@param target table The price's target, from Camp.targets.
---@return number? dollars Its price; nil when it can't be bought now.
---@return any name What it buys, for the notice.
local function getCost(target)
    if target.kind == "level" then
        local upgrade = LEVELED[target.name]
        if target.number ~= Camp.levels[target.name] + 1 then return nil end
        return upgrade.prices[target.number], getText(("upgrade.%s.levels.%d"):format(target.name, target.number))
    end

    if target.kind == "restock" then
        if target.number ~= Camp.levels[target.name] then return nil end
        return LEVELED[target.name].restocks[target.number], getText(("upgrade.%s.title"):format(target.name))
    end

    if Camp.bought[target.name] then return nil end
    return HALVES[target.name].price, getText(("upgrade.%s.title"):format(target.name))
end

--- Buys what the player picked, when the camp's funds cover it, and writes what
--- changed.
---@param handle table The picked price's handle, from native-ledger's event.
function Camp.Buy(handle)
    local target = handle and Camp.targets[handle.id]
    if not target then return end

    local dollars, name = getCost(target)
    if not dollars then
        playSound("UNAFFORDABLE")
        notify("owned")
        return
    end

    if dollars > Camp.funds then
        playSound("UNAFFORDABLE")
        notify("broke", { amount = Format.Money(dollars) })
        return
    end

    -- Take the price from the funds, and record the purchase
    Camp.funds = Camp.funds - dollars
    if target.kind == "level" then
        Camp.levels[target.name] = target.number
        writeLeveled(target.name)
    elseif target.kind == "half" then
        Camp.bought[target.name] = true
        writeHalf(target.name)
    end

    NativeLedger.GetPage(1):GetContributions():SetTotal(Format.Money(Camp.funds))
    playSound("PURCHASE")
    notify("bought", { name = Text.ToString(name), amount = Format.Money(dollars) })
end

--- Gives money to the camp: a new row in the contributions, and more funds.
---@param dollars number The gift, in dollars.
function Camp.Donate(dollars)
    Camp.funds = Camp.funds + dollars
    Camp.gifts[#Camp.gifts + 1] = { "you", "cash", dollars }
    writeContributions()
    notify("donated", { amount = Format.Money(dollars) })
end
