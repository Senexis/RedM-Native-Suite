# Events

The running `native-lib` resource raises these events. Most are for the library's own copies in
each resource, which keep the player's picks cached; a resource that keeps its own copy of a pick
can listen to them too.

## Client

| Event | Arguments | When |
| --- | --- | --- |
| `native-lib:languageChanged` | `language` | The player picked another language; `nil` is the game's. |
| `native-lib:unitsChanged` | `setting, metric` | The player picked units for `measurements`, `weight`, `temperature` or `clock`; `nil` follows the game. |
| `native-lib:settingChanged` | `resource, name, value` | One of a resource's [player settings](/lib/guide/languages#player-settings) changed (`value` is `nil` when the pick was forgotten). |
| `native-lib:interruptsChanged` | `disabled` | A resource turned every suite UI off or on again. `disabled` is a table of the resources that keep them off, by resource name, each with the text it gave (`false` when it gave none); it is empty once the last one turned them on. |

```lua
AddEventHandler("native-lib:languageChanged", function(language)
    print("Texts now show in " .. (language or "the game's language"))
end)
```

## Server

### `native-lib:audit`

Raised for each call to a [server callback](/lib/building/server-calls) registered with
`audit`, after it was answered. Its one argument is the call's entry:

| Field | Is |
| --- | --- |
| `player`, `playerName` | The calling player's server id and name. |
| `resource`, `name` | The resource that registered the callback, and its name. |
| `arguments` | The call's arguments. |
| `status` | `"ok"` when the callback answered, or why it didn't: `"denied"`, `"limited"`, `"missing"` or `"error"`. |
| `ok`, `reason` | What the callback answered. |
| `time` | When it was called, as `os.time()` gives it. |

```lua
AddEventHandler("native-lib:audit", function(entry)
    MyLog.Write(("%s used %s: %s"):format(entry.playerName, entry.name, entry.ok and "ok" or "refused"))
end)
```
