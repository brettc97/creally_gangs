local config = require 'config.server'

local function getAvailableDrugs(source)
    local availableDrugs = {}
    local player = exports.qbx_core:GetPlayer(source)

    if not player then return nil end

    for i = 1, #config.cornerSellingDrugsList do
        local itemName = config.cornerSellingDrugsList[i]
        local itemCount = exports.ox_inventory:Search(source, 'count', itemName)

        if itemCount > 0 then
            local itemData = exports.ox_inventory:Items()[itemName]

            availableDrugs[#availableDrugs + 1] = {
                item = itemName,
                amount = itemCount,
                label = itemData and itemData.label or itemName
            }
        end
    end

    return table.type(availableDrugs) ~= 'empty' and availableDrugs or nil
end

lib.callback.register('qb-drugs:server:getDrugOffer', function(source)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return nil end

    local availableDrugs = getAvailableDrugs(player.PlayerData.source)
    if availableDrugs == nil then return nil end

    local randomDrug = math.random(1, #availableDrugs)
    local chosenDrug = availableDrugs[randomDrug]
    local offeredAmount = math.random(1, chosenDrug.amount > 5 and 5 or chosenDrug.amount)
    local basePrice = math.random(config.cornerSellingDrugsPrice[chosenDrug.item].min, config.cornerSellingDrugsPrice[chosenDrug.item].max)
    local totalPrice = basePrice * offeredAmount

    return {
        chosen = chosenDrug,
        idx = randomDrug,
        amount = offeredAmount,
        total = totalPrice
    }
end)

lib.callback.register('qb-drugs:server:getGangBlockCornerState', function(source)
    if GetResourceState('creally_gangs') ~= 'started' then
        return {
            allowed = false,
            reason = 'creally_gangs is not started',
            multiplier = 1.0
        }
    end

    local player = exports.qbx_core:GetPlayer(source)
    if not player then
        return {
            allowed = false,
            reason = 'No player object',
            multiplier = 1.0
        }
    end

    local multiplier = 1.0

    local ok, result = pcall(function()
        return exports['creally_gangs']:GetDrugSaleMultiplier(source)
    end)

    if not ok then
        return {
            allowed = false,
            reason = ('GetDrugSaleMultiplier failed: %s'):format(result),
            multiplier = 1.0
        }
    end

    multiplier = tonumber(result) or 1.0

    if multiplier <= 1.0 then
        return {
            allowed = false,
            reason = 'Player is not inside a gang-owned Block with a sale bonus',
            multiplier = multiplier
        }
    end

    return {
        allowed = true,
        reason = 'Allowed',
        multiplier = multiplier
    }
end)

RegisterNetEvent('qb-drugs:server:giveStealItems', function(drugType, amount)
    local src = source
    local availableDrugs = getAvailableDrugs(src)
    local player = exports.qbx_core:GetPlayer(src)

    if not availableDrugs or not player then return end
    if not availableDrugs[drugType] then return end

    exports.ox_inventory:AddItem(player.PlayerData.source, availableDrugs[drugType].item, amount)
end)

RegisterNetEvent('qb-drugs:server:sellCornerDrugs', function(drugType, amount, price)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local availableDrugs = getAvailableDrugs(player.PlayerData.source)
    if not availableDrugs then return end

    local drugData = availableDrugs[drugType]
    if not drugData then return end

    amount = tonumber(amount) or 0
    price = tonumber(price) or 0

    if amount <= 0 or price <= 0 then return end

    local item = drugData.item
    local hasItem = player.Functions.GetItemByName(item)

    if hasItem and hasItem.amount >= amount then
        local finalPrice = price
        local saleMultiplier = 1.0

        if GetResourceState('creally_gangs') == 'started' then
            local ok, newPrice, multiplier = pcall(function()
                return exports['creally_gangs']:ApplyDrugSaleBonus(src, price)
            end)

            if ok and newPrice then
                finalPrice = tonumber(newPrice) or price
                saleMultiplier = tonumber(multiplier) or 1.0
            end
        end

        exports.qbx_core:Notify(player.PlayerData.source, locale('success.offer_accepted'), 'success')

        exports.ox_inventory:RemoveItem(player.PlayerData.source, item, amount)
        player.Functions.AddMoney('cash', finalPrice, 'sold-cornerdrugs')

        if saleMultiplier > 1.0 then
            exports.qbx_core:Notify(
                player.PlayerData.source,
                ('Block bonus: +%s%% sale price'):format(math.floor((saleMultiplier - 1.0) * 100)),
                'success'
            )
        end

        if GetResourceState('pickle_xp') == 'started' then
            local ok, err = pcall(function()
                exports['pickle_xp']:AddPlayerXP(src, 'dealer', 5, 20)
            end)

            if not ok then
                print(('[qbx_drugs] pickle_xp AddPlayerXP failed: %s'):format(err))
            end
        end

        if GetResourceState('creally_gangs') == 'started' then
            local ok, result = pcall(function()
                return exports['creally_gangs']:RegisterDrugSale(src, amount)
            end)

            if not ok then
                print(('[qbx_drugs] creally_gangs RegisterDrugSale failed: %s'):format(result))
            end
        end

        if config.policeCallChance >= math.random(1, 100) then
            TriggerEvent('police:server:policeAlert', locale('info.possible_drug_dealing'), nil, player.PlayerData.source)
        end
    else
        TriggerClientEvent('qb-drugs:client:cornerselling', player.PlayerData.source)
    end
end)

RegisterNetEvent('qb-drugs:server:robCornerDrugs', function(drugType, amount)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local availableDrugs = getAvailableDrugs(player.PlayerData.source)
    if not availableDrugs then return end
    if not availableDrugs[drugType] then return end

    local item = availableDrugs[drugType].item
    exports.ox_inventory:RemoveItem(player.PlayerData.source, item, amount)
end)
