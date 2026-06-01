# Gang Block Corner Selling install

These files modify **qbx_drugs**, not `creally_gangs`.

They are included here as ready-to-copy companion files so the gang resource zip contains everything related to the current build.

## Copy files

Copy:

```txt
creally_gangs/integrations/qbx_drugs/server/cornerselling.lua
```

to:

```txt
qbx_drugs/server/cornerselling.lua
```

Copy:

```txt
creally_gangs/integrations/qbx_drugs/client/gangblock_cornerselling.lua
```

to:

```txt
qbx_drugs/client/gangblock_cornerselling.lua
```

## fxmanifest

If qbx_drugs uses:

```lua
client_scripts {
    'client/*.lua'
}
```

you do not need to edit the manifest.

If it lists files one-by-one, add:

```lua
'client/gangblock_cornerselling.lua',
```

## What it does

When the player is inside a gang-owned Block that belongs to their gang:

```txt
1 NPC buyer may spawn roughly every 45 seconds
NPC walks toward the player
Player uses ox_target on the NPC
Sale uses qb-drugs:server:sellCornerDrugs
NPC walks away/despawns shortly after
Block sale bonus applies
Respect gain applies
Pickle XP still applies
Police alert chance still applies
```

## Important

The qbx_drugs server event still accepts the client-provided price. This was already present in qbx_drugs and should be hardened later by recalculating price server-side.
