-- it-drugs server patch examples
-- These are examples because it-drugs file structure can vary by version.

-- 1. BEFORE PROCESSING STARTS / BEFORE INGREDIENTS ARE REMOVED
local allowed, reason = true, nil

if GetResourceState('creally_gangs') == 'started' then
    allowed, reason = exports['creally_gangs']:CanUseITDrugs(source, 'process', {
        table = tableId,
        recipe = recipeId
    })
end

if not allowed then
    TriggerClientEvent('ox_lib:notify', source, {
        title = 'Traphouse',
        description = reason or 'You cannot process here.',
        type = 'error'
    })
    return
end

-- 2. AFTER PROCESSING SUCCEEDS
if GetResourceState('creally_gangs') == 'started' then
    exports['creally_gangs']:RegisterITDrugsAction(source, 'process', {
        table = tableId,
        recipe = recipeId
    })
end

-- 3. AFTER HARVEST SUCCEEDS
if GetResourceState('creally_gangs') == 'started' then
    exports['creally_gangs']:RegisterITDrugsAction(source, 'harvest', {
        plant = plantType,
        amount = amount
    })
end

-- 4. BEFORE PAYING NPC SALE MONEY
local finalPrice = price

if GetResourceState('creally_gangs') == 'started' then
    local ok, newPrice, multiplier = pcall(function()
        return exports['creally_gangs']:ApplyDrugSaleBonus(source, price)
    end)

    if ok and newPrice then
        finalPrice = newPrice
    end
end

-- Use finalPrice in the money payout instead of price.
-- player.Functions.AddMoney('cash', finalPrice, 'sold-drugs')
