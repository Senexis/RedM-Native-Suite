# Steps

Steps are the dots above the line: one per step of a job, the current one lit and the others
faint.
```lua
-- A count: the line keeps its own text
local objective = NativeObjectives.Show({ text = "Collect the ~o~Herbs~s~", steps = 3 })

-- Or a list: each step has its own text, shown when it is the current step
local objective = NativeObjectives.Show({
    steps = { "Plant the ~o~Dynamite~s~", "Lay the ~o~Wire~s~", "Use the ~o~Detonator~s~" },
    step = 1,
})
```

- The dots only show while the line shows: steps without any text show nothing.
- At most `Config.maxSteps` dots show (6 by default). Steps past it are left
  out, with a warning in debug mode.
- `step` is clamped to the steps (1 when it isn't a whole number). `SetStep` refuses a step that
  doesn't exist.
- Done steps and steps still to do look the same: only the current one is lit.

## Moving

| Call | Does |
| --- | --- |
| `objective:SetStep(step, failed?)` | Moves to a step, from 1. False when there is no such step. |
| `objective:Next()` | One step on; false on the last step. |
| `objective:Back()` | One step back; false on the first step. |
| `objective:GetStep()` | The current step and the number of steps. |
| `objective:SetSteps(steps, step?)` | Replaces the steps: a count, a list of texts, or `false` for none. |

## The failed flash

Going back a step plays the failed flash on the dot of the step the player went back to.

```lua
objective:Back()              -- flashes
objective:SetStep(1)          -- from a later step: flashes
objective:SetStep(1, false)   -- a step back without the flash
objective:SetStep(3, true)    -- a step on with the flash
```
