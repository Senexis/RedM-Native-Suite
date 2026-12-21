# Permissions

A permission is a named yes or no that menus, items and prompts point to with their `permission`
key. While it is denied, what needs it shows grayed, and the row's tooltip says why. The rows stay
on the list, so players see what exists and what they would need.

```lua
-- An ace permission: the core asks the server whether the player has it
NativeShop.SetPermission("admin", {
    ace = "adminmenu",
    reason = "You need the adminmenu permission on this server.",
})

-- Or one your resource decides, such as a job from your framework
NativeShop.SetPermission("doctor", { allowed = false, reason = "Doctors only" })
NativeShop.SetPermission("doctor", { allowed = true })

NativeShop.CreateMenu({
    id = "admin",
    title = "ADMIN MENU",
    permission = "admin", -- every row grayed, and the rows that open this menu too
    items = { ... },
})
```

## Where a permission goes

| Where | While it is denied |
| --- | --- |
| A menu's `permission` | Every row of the menu is grayed, and so is every row elsewhere that opens it. The menu still opens when you open it yourself, with its rows grayed. |
| An item's `permission` | The row is grayed. |
| A prompt's `permission`, as `{ label, permission }` | Only that prompt is grayed, and the row's tooltip says why. The row's other prompts keep working. |
| A stepper option's `permission`, as `{ label, permission }` | The player can still step to the option, but while it is chosen Select, Option and Toggle do nothing and the tooltip says why. See [Checks & Results](./results#options-that-can-t-be-used). |

On a grayed row every prompt but Back grays out and does nothing, key and extra prompts included, and
left and right do not change its value, so nothing about the row can change. This is stricter
than `enabled = false`, which keeps Info, Modify and Adjust. Its tooltip is the permission's reason, in
red. When the permission is allowed again, the row's own `enabled` and `tooltip` come back.

Use a prompt's permission for rows anyone may look at but only some may use, such as a toggle
that also has a Teleport prompt:

```lua
{
    id = "doors",
    label = "Saloon Doors",
    tooltip = "Opens and closes them",
    prompts = {
        select = { label = "Enable", permission = "edit" }, -- grayed without "edit"
        option = "Teleport",                                -- works for everyone
    },
    onSelect = function() ... end,
    onOption = function() ... end,
}
```

## Setting one

`NativeShop.SetPermission(name, definition)` sets a permission for your resource and returns
whether the definition is valid. The name is a non-empty string without a colon and is yours alone;
a `permission` key points to another resource's as `"resource:name"`. An invalid name or key
warns in the console, returns `false` and changes nothing.

| Key | Type | Notes |
| --- | --- | --- |
| `allowed` | bool | Set by your resource. Call `SetPermission` again with the new value whenever it changes. |
| `ace` | string | An ace permission the core asks the server about. It is denied until the server answers, and asked again each time a shop opens. |
| `reason` | text | The tooltip while it is denied, shown in red unless it starts with a color of its own. By default the game's "This option is not available right now." |

The keys you give replace the ones set before, and `allowed` and `ace` replace each other.
`NativeShop.IsAllowed(name)` tells whether a permission is allowed now; a permission no resource
has set is denied, with a warning the first time. The core forgets your permissions when your
resource stops.

The shop redraws by itself when a permission changes: builders do not need to run again. The
`permission` [event](/shop/reference/events) fires on your resource with `event.permission` and
`event.allowed`:

```lua
NativeShop.AddEventHandler("permission", function(event)
    if event.permission == "admin" and event.allowed then
        TriggerServerEvent("admin:reports")
    end
end)
```

## Ace permissions

The core asks the server about every `ace` permission when it is set and each time a shop opens.
One check covers at most 64 different aces; the rest are not checked, with a warning. The server
answers only for the asking player.
When your server changes a player's aces while they play, as `add_principal` does, have their
shop check again right away:

```lua
-- On the server
exports["native-shop"]:CheckPermissions(player) -- a server id, or -1 for everyone

-- Or on the client
NativeShop.CheckPermissions()
```

::: warning Check again on the server
A permission only decides what the shop shows. A player can still send your server events
directly, so check the permission again on the server for every request it handles. A
[server callback](./server-actions#callbacks) does this with its `ace` option.
:::
