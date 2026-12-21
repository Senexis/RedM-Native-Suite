# Quick Start

## Hang a poster

```lua
-- client.lua
local poster = NativeBounties.GetPoster(1)

poster:Set({
    style = 1,
    header = "WANTED",
    reward = "REWARD $$",
    name = "Cyrus Bell",
    body = "For the theft of a strongbox from the Valentine bank.",
    image = { "my_mugshots", "cyrus_bell" }, -- a texture dictionary you stream
})
poster:SetVisible(true)

NativeBounties.Show() -- draws the board on the bounty poster props near the player
```

The board shows on the bounty poster props near the player: slot 1 on
`mp005_p_mp_bountyposter01x`, slot 2 on `02x` and slot 3 on `03x`. The map's boards have none, so
stand the three on a board yourself (see [The Posters](/bounties/board/posters#the-props)).
`NativeBounties.Hide()` takes the board off again; show it while the player is near a board.

## Let the player browse it

```lua
NativeBounties.AddEventHandler("pick", function(event)
    -- event.poster is the focused poster's handle, event.slot its slot
    if event.poster ~= poster then return end

    NativeBounties.Close()
    poster:SetVisible(false) -- the poster comes off the board
    print("The player took the bounty on " .. poster:GetName())
end)

RegisterCommand("board", function()
    NativeBounties.Open({ focus = 1 })
end)
```

`/board` shows the board's prompts: **Next** and **Previous** move the focus, and **Choose Bounty
Poster** sends `pick`. Nothing happens to the board until your handler changes it. **Exit**
closes the prompts.

## A legendary bounty

```lua
NativeBounties.GetLegendaryPoster(3):Set({
    image = { "my_legendaries", "etta_doyle" }, -- the whole poster, her name drawn on it
    stars = 3,
    visible = true,
})
```

A legendary poster shows only its picture and stars, so its picture carries the name. A slot
shows its wanted poster over its legendary poster: show one at a time.

## A full board

Which bounties hang, what each prompt does and how the board turns are in `example-bounties`:
see [The Example's Board](/bounties/board/example) and copy what your server needs.

## Where to go next

- [The Posters](/bounties/board/posters) for every key and setter.
- [Browsing the Board](/bounties/board/browsing) for the prompts and events.
- [NativeBounties (Client)](/bounties/reference/api/client) for every call.
