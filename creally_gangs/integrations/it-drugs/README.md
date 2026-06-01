# it-drugs integration for creally_gangs

Your farming and processing should stay in `it-drugs`. This gang resource only provides:

```txt
Gang/traphouse access checks
Traphouse ox_doorlock controls
Respect rewards from drug actions
Drug sale turf price multiplier
Gang logs for drug actions
```

it-drugs supports Qbox and ox_inventory and already includes planting, processing tables, and NPC selling, so v10.2 removes duplicate built-in farming/processing from creally_gangs.

## Exports available from creally_gangs

```lua
exports['creally_gangs']:CanUseITDrugs(source, 'process', {
    table = 'weed_processing_table',
    recipe = 'joint'
})

exports['creally_gangs']:RegisterITDrugsAction(source, 'process', {
    table = 'weed_processing_table',
    recipe = 'joint'
})

local finalPrice, multiplier = exports['creally_gangs']:ApplyDrugSaleBonus(source, price)
```

Supported action names:

```txt
plant
harvest
process
sell
```

## Recommended usage

### Before processing starts

Call:

```lua
local allowed, reason = exports['creally_gangs']:CanUseITDrugs(source, 'process', {
    table = tableId,
    recipe = recipeId
})

if not allowed then
    -- notify player and stop processing
    return
end
```

### After processing succeeds

Call:

```lua
exports['creally_gangs']:RegisterITDrugsAction(source, 'process', {
    table = tableId,
    recipe = recipeId
})
```

### After harvesting succeeds

Call:

```lua
exports['creally_gangs']:RegisterITDrugsAction(source, 'harvest', {
    plant = plantType,
    amount = amount
})
```

### Before paying drug sale money

Call:

```lua
local finalPrice = price

if GetResourceState('creally_gangs') == 'started' then
    local ok, newPrice = pcall(function()
        return exports['creally_gangs']:ApplyDrugSaleBonus(source, price)
    end)

    if ok and newPrice then
        finalPrice = newPrice
    end
end
```

Then pay `finalPrice`.

## Config

See:

```lua
Config.ITDrugs
Config.Traphouses
```

Important default:

```lua
requireGangForProcessing = true
requireTraphouseForProcessing = true
```

That means processing can be restricted to the player’s gang traphouse, while planting/harvesting can remain handled normally by it-drugs unless you enable those requirements.
