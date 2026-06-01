# ox_doorlock integration

v0.7.0 adds gang door helper controls.

## Setup

1. Make or edit the KTS doors with `/doorlock`.
2. In each door's access settings, add group `kts` with the minimum grade you want.
3. Stand near each door and run:

```txt
/cg_neardoor
```

4. Add the printed IDs to:

```lua
Config.Gangs.kts.doorlocks.ids = { 12, 13 }
```

5. Restart `creally_gangs`.

## Boss menu

Once IDs are configured, KTS bosses can use:

```txt
Boss Menu > Gang Doors > Lock Gang Doors
Boss Menu > Gang Doors > Unlock Gang Doors
```

## Admin command

```txt
/cg_doorstate kts 1 -- lock
/cg_doorstate kts 0 -- unlock
```

## Police raid behavior

If `policeCanRaid = true`, a successful police stash raid unlocks configured KTS doors.

## Important

ox_doorlock's native group permission is still the recommended access-control layer. This resource controls lock state and gives you a helper export, but door access itself should be set in ox_doorlock's UI using group `kts`.
