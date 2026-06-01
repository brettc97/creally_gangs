-- qbx_drugs cornerselling.lua PATCH SNIPPET
-- Put this inside qb-drugs:server:sellCornerDrugs after:
-- exports.ox_inventory:RemoveItem(...)
-- player.Functions.AddMoney(...)
-- Pickle XP if you use it
--
-- This only adds influence if:
-- 1. creally_gangs is started
-- 2. player is in a configured gang
-- 3. player is standing inside a configured turf radius
-- 4. the drug sale has already succeeded

if GetResourceState('creally_gangs') == 'started' then
    local ok, result, reason = pcall(function()
        return exports['creally_gangs']:RegisterDrugSale(src, amount)
    end)

    if not ok then
        print(('[qbx_drugs] creally_gangs RegisterDrugSale failed: %s'):format(result))
    end
end
