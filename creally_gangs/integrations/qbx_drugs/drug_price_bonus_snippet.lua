-- Turf drug sell price bonus snippet.
-- Use this after calculating the sale price and before AddMoney.
-- This multiplier applies when the seller is inside a turf owned by their gang.

local finalPrice = price

if GetResourceState('creally_gangs') == 'started' then
    local ok, newPrice, multiplier = pcall(function()
        return exports['creally_gangs']:ApplyDrugSaleBonus(src, price)
    end)

    if ok and newPrice then
        finalPrice = newPrice

        if multiplier and multiplier > 1.0 then
            exports.qbx_core:Notify(src, ('Turf bonus: +%s%% drug sale price'):format(math.floor((multiplier - 1.0) * 100)), 'success')
        end
    end
end

player.Functions.AddMoney('cash', finalPrice, 'sold-cornerdrugs')
