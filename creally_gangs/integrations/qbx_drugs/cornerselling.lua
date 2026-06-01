local config = require 'config.server'

local function getAvailableDrugs(source)
    local availableDrugs = {}
    local player = exports.qbx_core:GetPlayer(source)

    if not player then return nil end

    for i = 1, #config.cornerSellingDrugsList do
        local itemName = config.cornerSellingDrugsList[i]
        local itemCount = exports.ox_inventory:Search(source, 'count', itemName)
        if itemCount > 0 then
            availableDrugs[#availableDrugs + 1] = {
                item = itemName,
                amount = itemCount,
                label = exports.ox_inventory:Items()[itemName].label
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

    return { chosen = chosenDrug, idx = randomDrug, amount = offeredAmount, total = totalPrice }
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

    local item = drugData.item
    local hasItem = player.Functions.GetItemByName(item)

    if hasItem and hasItem.amount >= amount then
        exports.qbx_core:Notify(player.PlayerData.source, locale('success.offer_accepted'), 'success')

        exports.ox_inventory:RemoveItem(player.PlayerData.source, item, amount)
        player.Functions.AddMoney('cash', price, 'sold-cornerdrugs')

        -- Existing Pickle XP support.
        -- Left intentionally as your current min/max style call.
        if GetResourceState('pickle_xp') == 'started' then
            local ok, err = pcall(function()
                exports['pickle_xp']:AddPlayerXP(src, 'dealer', 5, 20)
            end)

            if not ok then
                print(('[qbx_drugs] pickle_xp AddPlayerXP failed: %s'):format(err))
            end
        end

        -- Creally gangs turf influence.
        -- Adds Config.Turfs[turf].influence.drugSaleGain, currently +1 for KTS Turf.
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
