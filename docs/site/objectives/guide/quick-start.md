# Quick Start

## A first objective

```lua
-- fxmanifest.lua
dependency "native-objectives"
client_script "@native-objectives/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua
local objective = NativeObjectives.Show({ text = "Ride to ~o~Valentine~s~" })
```

That shows "Ride to Valentine" at the bottom of the screen, with "Valentine" in orange, until you
hide it.

## A job in steps

```lua
local objective = NativeObjectives.Show({
    steps = {
        "Get on the ~o~Wagon~s~",
        "Drive the wagon to the ~o~Drop Off~s~",
        "Unload the ~o~Crates~s~",
    },
})

-- When the player gets on the wagon
objective:Next()

-- When they get off it again: back a step, and that step's dot flashes
objective:Back()
```

Three dots show above the line, the current one lit, and the line says the current step's text.

## Changing it

```lua
objective:SetText("Find the ~o~Crates~s~")  -- a text of its own, over the steps' texts
objective:SetText(nil)                       -- back to the step's text
objective:SetStep(3)                         -- any step, from 1
objective:Set({ steps = 4, step = 2 })       -- also Set(key, value) and Update(table)
print(objective:GetText(), objective:Get("step"))
```

## Hiding it

```lua
objective:Hide()
```

Another resource that shows an objective replaces yours; see
[Who Owns the Line](/objectives/objective/ownership).

## Where to go next

- [The Line](/objectives/objective/line) for texts and timed lines.
- [Steps](/objectives/objective/steps) for the dots and the failed flash.
- [NativeObjectives](/objectives/reference/api/native-objectives) for every call.
