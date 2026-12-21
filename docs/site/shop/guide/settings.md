# Player Settings

The core has a ready-made settings menu where each player picks their own preferences for every
shop: the language of the menus' texts, the units and hold to close.
Link to it from any menu, or open it from a command, and your resource needs no settings code of
its own.

```lua
{ id = "settings", label = "Settings", opens = "native-shop:settings" }
```

```lua
NativeShop.OpenSettings()
```

`NativeShop.OpenSettings(options)` goes to the menu in an open shop, so Back comes back, and opens
the shop on it otherwise; it takes [navigation and open options](/shop/menus/navigation#options) and
returns `true` in an open shop, else what `NativeShop.Open` returns.

## What the player picks

| Row | Choices | Stands in for |
| --- | --- | --- |
| Language | Game Language, or one of the 13 base game languages | the game's language, as [`NativeShop.SetLanguage`](./translations#picking-a-language) picks it |
| Units | Default, Metric or Imperial for distances and speeds, weight and temperature; Default, 24-Hour or 12-Hour for the clock | the server's `NativeLib.SetUnit` and the game's settings, as [`NativeShop.SetUnits`](./formatting#units) picks them |
| Hold to Close | On or Off | `Config.holdToClose` |

Language and Units open a menu of their own. The Game Language row's tooltip names the game's
language now, the Units rows' Default names the units in use and where they come from (the
server's setting or the player's game settings). Picking a language goes straight back, and the
language changes once the menu before it shows, so the Language menu never flashes in the new one.
The menu's title (**SETTINGS**) and a toggle's On and Off are the game's own texts, so they stay in
the game's language, as do resources that ship only English texts.
Units picks change what is open in place. Each row with a choice other than its default gets the game's Restore Default prompt on Option.

Every pick is kept on the player's machine between sessions and changes at once, also in the open
shop. A pick only stands in for the server's [configuration](/shop/reference/configuration): a shop that
sets `holdToClose` in its open options or with `NativeShop.SetHoldToClose`, and a menu with
`holdToClose = false`, still win.

Hold to Close Off counts only where Back works. On a menu whose Back prompt is hidden or grayed
out, holding Back still closes the shop for a player who turned it off, so no menu leaves them
without a way out. A menu or shop that turns `holdToClose` off itself offers its own way out.

The server hides rows it doesn't want with `Config.settingsMenu`, such as
`Config.settingsMenu.language = false`. A player's earlier pick for a hidden Hold to Close no
longer counts.

## Adding your own settings

A resource adds a menu of its own settings with `NativeShop.AddSettings(menu, row)`. The settings
menu then lists the core's own settings under General at the top, and one row for each resource
below it, which opens that resource's menu:

```lua
NativeShop.CreateMenu({
    id = "hud_settings",
    title = "HUD",
    subtitle = "HUD Settings",
    remember = "kvp",
    items = {
        { id = "compass", label = "Compass", toggle = true, default = true, onChange = function(event)
            setCompass(event.value)
        end },
        { id = "scale", label = "Scale", options = { "Small", "Medium", "Large" }, default = 2 },
    },
})

NativeShop.AddSettings("hud_settings", {
    label = "HUD",
    description = "The compass and the size of the HUD.",
})
```

The row's `label`, `description` and `tooltip` take any text, such as `NativeShop.GetText(...)`;
the label is your resource's name when you give none. Each resource has one row: adding again
replaces it, and the function `AddSettings` returns takes it out. The row goes when your resource
stops. Your menu is an ordinary menu, so give its value rows
[`remember = "kvp"`](/shop/menus/values#remembered-values) to keep the player's picks, and read them
back with `menu:GetItem(id):Get("value")`.
