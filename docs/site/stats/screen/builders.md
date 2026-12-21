# Builders

A builder is a function of your resource that gets a page and changes it:

```lua
local builder = NativeStats.AddBuilder("health", function(page, context)
    page.rows[#page.rows + 1] = { label = "Tonics Drunk", value = tostring(tonics) }
end)
```

- It changes the page it gets, or gives back a page of its own (`return { ... }`). Giving back
  nothing keeps the page as it changed it.
- The page it gets is a copy: what the game filled, then every builder added before it, in the
  order they were added.
- `context` holds `page` (the page's name), `ped` (the player's ped), `horse` (the horse the horse
  page is about, or nil) and `player` (the player's id).
- An error in a builder is printed, and the page shows as the builders before it left it.

## Page handles

To set a page's keys one by one instead, take its handle. It has every setter form the suite's
handles take, and lays the keys you set over the page (as a builder of yours, added the first
time you set a key):

```lua
local health = NativeStats.GetPageHandle("health")
health:SetTitle("Vigor")                     -- or health:Set("title", "Vigor")
health:Set({ tooltip = "Eat well." })        -- or health:Update({ ... })
health:Set("title", nil)                     -- the game's title again (or NativeStats.unset)
print(health:GetTitle(), health:Get("rows")) -- the page as it shows now
```

A key replaces the page's whole value: set `rows` to set every row, or use a builder to add one.

## When builders run

A page is built when the screen opens, when the page shows, and every
`Config.refreshIntervalMs` while it shows (the cards with it), so live values follow on their
own. `NativeStats.Refresh()` builds them at once, such as right after your values changed. A
refresh writes only what changed and keeps the player's place in the lists.

Builders are called on the main thread: keep them short and don't `Wait` in them. Keep your values
in variables and read them in the builder.

## Pages and the first screen

A builder names one page: `general`, `health`, `stamina`, `deadeye`, `stats`, `horse`, or `index`
for the first screen's names and pictures:

```lua
NativeStats.AddBuilder("index", function(index)
    index.characterName = "Alex Carter"
    index.horseName = "Biscuit"
end)
```

A builder can hide a page: `page.hidden = true` takes its card away (or makes the horse's tile
unpickable), and `NativeStats.Open` refuses it.

## Removing builders

`NativeStats.RemoveBuilder(builder)` removes one. A resource's builders go when it stops, and come
back when `native-stats` restarts while your resource runs.

## Reading a page

`NativeStats.GetPage(page)` gives back a page as it shows now, with every builder applied.
