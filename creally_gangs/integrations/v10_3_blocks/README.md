# v10.3 Blocks minimap layer

Gang turfs are now player-facing **Blocks**.

Internal resource names still use `turf` in some places for backwards compatibility.

## Features

- Colored minimap/map radius blips for every configured block.
- Optional center blip with block label.
- Live color updates when ownership changes.
- Configurable gang colors.
- KTS is red for testing.

## Config

```lua
Config.BlockMap = {
    enabled = true,
    radiusBlips = true,
    centerBlips = true,
    display = 4,
    radiusAlpha = 95,
    neutralColor = 40,
    gangColors = {
        kts = 1
    }
}
```

## Testing

```txt
/cg_refreshblocks
/cg_turfowner kts_forum_drive none
/cg_turfowner kts_forum_drive kts
```

KTS should show red.
Unowned blocks should show neutral gray.
