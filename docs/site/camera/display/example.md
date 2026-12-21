# The Example's Camera

`example-camera` fills the display with a roll and two filter lines, from its own camera. It only sets the display's keys: no camera opens and no photo is taken. `/camera`
runs it; the commands are on [Installation](/camera/guide/installation#trying-the-example).

| Key | What the example writes |
| --- | --- |
| `visible` | Whether the example's camera is raised. |
| `roll` | The photos on the example's roll over its room, such as **12 / 30**. The room is `Config.rollCapacity`. |
| `label1` | **Filter:** and the filter's name, with a filter on. |
| `label2` | **Intensity:** and the filter's intensity (0 to 100), with a filter on (the game writes it only then). |
| `label3`, `label4` | Blank, as the game leaves them. |

`label1` and `label2` are blank with no filter on. The roll lasts until the example restarts:
`/camera snap` adds a photo while the camera is up and the roll has room, and `/camera clear`
empties it.

## Making it yours

The texts are the example's own, in `locales/en.lua`. Copy `client/main.lua` and fill the lines
from your own camera, or set the keys yourself: see [The Camera Display](./display).
