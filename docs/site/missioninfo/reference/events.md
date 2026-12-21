# Events

Listen with `NativeMissionInfo.AddEventHandler(name, handler)`, which returns a function that
stops listening. The screen's events go to the resource that opened it. Every event has `screen`,
the screen's handle.

| Event | Fields | When |
| --- | --- | --- |
| `opened` | `screen` | The screen you opened shows. |
| `closed` | `screen`, `reason`, `interrupt` | The screen you opened closed. `reason` is `"back"` (the player closed it), `"script"` (`Close`), `"interrupt"` (with `interrupt`, which one), `"disabled"` (a resource turned the suite's UIs off) or `"stopped"`. |
| `readyUp` | `screen` | The player pressed **Ready Up**. The screen changes nothing itself: set what changed, such as `readyText`. See [The prompts](/missioninfo/screen/menu#the-prompts). |
| `profile` | `screen` | The player pressed the profile prompt. |
| `start` | `screen` | native-missioninfo started again. Your API has given it the keys you set first. |
