# Zones & the Footer

```lua
NativeMap.SetZone("VALENTINE", { tag = "~COLOR_RED~No Guns in Town" })
NativeMap.SetZone("HEARTLANDS", { footer = "The Heartlands, Cattle Country" })
NativeMap.RemoveZone("VALENTINE")
NativeMap.UpdateZone("HEARTLANDS", { tag = "Ranch Country" }) -- merges keys; NativeMap.unset clears one
NativeMap.ClearZones()
```

A zone is a town, a district or a state, named as the game names them (`"VALENTINE"`,
`"HEARTLANDS"`, `"NEWHANOVER"`) or by its hash. While the cursor is over it:

| Key | Type | Shows |
| --- | --- | --- |
| `tag` | text | The tag under the cursor, while the cursor is over no blip. It is rich text, so `~COLOR_RED~` works. |
| `footer` | text | The footer under the map's side panel, in place of the game's. |

::: warning The tag shows on a controller only
The game draws the cursor tag only while the map is used with a controller. With a mouse it
doesn't show, also for the game's own tags. The footer shows either way.
:::

![A zone's footer under the map's side panel: The Heartlands, Cattle Country](/screenshots/map/zone-footer.webp)

A town's entry wins over its district's, and a district's over its state's. When two resources
set the same zone, the newest entry wins; removing it brings the older one back.

`SetZone` returns the entry's handle (`NativeMap.GetZoneHandle(zone)` gives it again), with every
setter form the suite's handles take: `zone:SetTag(text)`, `zone:Set("footer", text)`,
`zone:Set({ ... })`, `zone:Update({ ... })`, `zone:GetTag()`, `zone:Get("footer")` and
`zone:Remove()`.

## The game's footer

native-map writes the footer: "Town,
District" over one of the [eleven towns](./towns), otherwise "District, State", such as
"Heartlands, New Hanover", in the player's language. A zone's `footer` takes its place.

![The game's footer over a town: Valentine, Heartlands](/screenshots/map/game-footer.webp)

The districts: `BAYOUNWA`, `BIGVALLEY`, `BLUEWATERMARSH`, `CUMBERLAND`, `GREATPLAINS`,
`GRIZZLIESEAST`, `GRIZZLIESWEST`, `GUARMAD`, `HEARTLANDS`, `ROANOKE`, `SCARLETTMEADOWS`,
`TALLTREES`, `GAPTOOTHRIDGE`, `RIOBRAVO`, `CHOLLASPRINGS` and `HENNIGANSSTEAD`.
