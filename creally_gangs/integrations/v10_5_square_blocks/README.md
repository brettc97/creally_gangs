# v1.0.5 Square Block Map Overlays

This version changes Block visuals from circular radius blips to square/rectangle area blips.

## What changed

The old map overlay used:

```lua
AddBlipForRadius
```

That always creates circles.

This version uses:

```lua
AddBlipForArea
```

That creates square/rectangle overlays that look better for city blocks.

## Config

Global settings are in `Config.BlockMap`:

```lua
areaBlips = true
radiusBlips = false
shape = 'square'
areaAlpha = 95
```

Per-Block visual shape can be adjusted in `Config.Turfs`:

```lua
mapArea = {
    shape = 'square',
    width = 75.0,
    height = 75.0,
    rotation = 0.0
}
```

This is visual-only. It does not change capture, selling, protection money, or traphouse logic.

## KTS default

KTS is configured as a red 75x75 square for testing:

```lua
mapArea = {
    shape = 'square',
    width = 75.0,
    height = 75.0,
    rotation = 0.0
}
```

Use `/cg_refreshblocks` after changing ownership or restarting the resource if the map does not refresh immediately.
