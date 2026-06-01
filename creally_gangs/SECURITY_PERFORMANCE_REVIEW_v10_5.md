# Security / Performance Review - v1.0.5 Square Blocks

## Scope

This update only changes the client-side map overlay shape for Blocks.

## Security

No new privileged server events were added.
No economic logic was changed.
No capture/selling/protection checks were changed.
The server still returns only block display data through the existing callback.

## Performance

The map overlay is created/refreshed event-style:
- once shortly after resource start,
- when turf/block ownership changes,
- when `/cg_refreshblocks` is used.

There is no per-frame drawing loop.

`AddBlipForArea` replaces `AddBlipForRadius`, so performance impact should be comparable to the previous circular overlay system.

## Compatibility

`radiusBlips` still exists as a fallback option. Set:

```lua
areaBlips = false
radiusBlips = true
```

to restore circular overlays.
