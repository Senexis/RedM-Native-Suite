# Events

`native-objectives` raises local client events, which any resource can hear with
`AddEventHandler`.

| Event | Arguments | When |
| --- | --- | --- |
| `native-objectives:shown` | `resource`, `objectiveId` | An objective showed. |
| `native-objectives:hidden` | `resource`, `objectiveId` | An objective was hidden, or its timed line ran out. |
| `native-objectives:replaced` | `resource`, `byResource` | A resource's objective was replaced by another's. |
| `native-objectives:expired` | `resource`, `objectiveId` | A timed line ran out. |

When a timed line runs out, `native-objectives:expired` is raised, then `native-objectives:hidden`.
An objective that another resource replaces raises `replaced`, not `hidden`.

`resource` is the resource whose objective it is. `objectiveId` is the objective's `id`.

```lua
AddEventHandler("native-objectives:replaced", function(resource, byResource)
    if resource ~= GetCurrentResourceName() then return end
    print(("%s took over the objective line"):format(byResource))
end)
```

An objective's own `onExpire` is the simpler way to hear its own line run out.
