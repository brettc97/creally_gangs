# v10 Traphouse / Respect / Protection Money pass

## Added

- Gang traphouses
- Traphouse farming target
- Traphouse processing target
- Traphouse ox_doorlock ID config
- Protection Money collection spots
- Passive Income renamed to Protection Money
- Influence renamed to Respect in UI/config
- Tagging spots to gain Respect
- Turf-owned drug sell price multiplier export
- Gang Upgrades remains in Boss Menu
- Gang Traphouses added to Boss Menu

## Protection Money

The old automatic passive deposit is disabled by default:

```lua
Config.Modules.passiveIncome = false
Config.Modules.protectionMoney = true
```

Owned turf money accrues into `creally_protection_money`, then authorized members collect from configured spots.

Testing helper:

```txt
/cg_addprotection kts_forum_drive kts 15000
```

## Drug sale price bonus

Use this in qbx_drugs before AddMoney:

```lua
local finalPrice, multiplier = exports['creally_gangs']:ApplyDrugSaleBonus(source, price)
player.Functions.AddMoney('cash', finalPrice, 'sold-cornerdrugs')
```

or copy:

```txt
integrations/qbx_drugs/drug_price_bonus_snippet.lua
```

## Respect

The database JSON column is still named `influence` for backwards compatibility, but config/UI uses Respect.

```lua
respect = {
    drugSaleGain = 1,
    killGain = 2,
    deathLoss = 2,
    tagGain = 5
}
```

## Traphouse doorlocks

Create doors in ox_doorlock, then add IDs:

```lua
Config.Traphouses.houses.kts_traphouse.doorlocks.ids = { 12, 13 }
```

## Items to make sure exist

The default traphouse/tagging config assumes these ox_inventory items exist:

```txt
weed_leaf
plasticbag
weed_baggy
spraycan
```

Change them in `Config.Traphouses` / `Config.Tagging` if your item names differ.
