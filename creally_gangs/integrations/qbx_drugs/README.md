# qbx_drugs integration

This folder contains two ways to integrate qbx_drugs corner selling with creally_gangs turf influence.

## Option A: patch snippet

Open your qbx_drugs `cornerselling.lua`.

Inside:

```lua
RegisterNetEvent('qb-drugs:server:sellCornerDrugs', function(drugType, amount, price)
```

find the success block after:

```lua
exports.ox_inventory:RemoveItem(...)
player.Functions.AddMoney(...)
```

then add the snippet from:

```txt
integrations/qbx_drugs/patch_snippet.lua
```

## Option B: replacement file

`integrations/qbx_drugs/cornerselling.lua` is a full replacement based on the file you provided.

Back up your original first.

## Testing

Stand inside the turf as a KTS member and run:

```txt
/cg_testdrugsale
```

or:

```txt
/cg_testdrugsale 5
```

This simulates the gang influence part only.

You can also manually test:

```txt
/cg_addinfluence kts_forum_drive kts 1 drug_test
```

Then open the turf status menu and confirm the influence changed.

## Notes

The integration only increases influence after a successful sale.

It does not change qbx_drugs pricing or security yet. The client-sent sale price issue should be handled in a later qbx_drugs hardening pass.
