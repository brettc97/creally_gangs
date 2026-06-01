CG = CG or {}

local function getLocation(locationId)
    return Config.BlackMarket.locations[locationId]
end

local function getItem(itemName)
    for _, item in ipairs(Config.BlackMarket.items or {}) do
        if item.name == itemName then return item end
    end
    return nil
end

local function getBestTurfDiscount(gangName)
    if not Config.BlackMarket.turfOwnerDiscount.enabled then return 0 end

    for turfName in pairs(Config.Turfs) do
        if CG.GetTurfOwner(turfName) == gangName then
            return Config.BlackMarket.turfOwnerDiscount.percent or 0
        end
    end

    return 0
end

local function canUseMarket(src, locationId)
    if not Config.Modules.blackMarket or not Config.BlackMarket.enabled then
        return false, 'Black market is disabled.'
    end

    local location = getLocation(locationId)
    if not location then return false, 'Invalid black market.' end

    if CG.Distance(src, location.coords) > 5.0 then
        return false, 'You are too far away from the black market.'
    end

    local gang = CG.GetPlayerGang(src)
    if not gang or gang.name ~= location.gang then
        return false, 'You are not allowed to use this black market.'
    end

    if gang.grade < (location.minGrade or 0) then
        return false, 'Your rank cannot use this black market.'
    end

    return true, gang, location
end

lib.callback.register('creally_gangs:server:getBlackMarketData', function(src, locationId)
    local ok, gangOrReason = canUseMarket(src, locationId)
    if not ok then return nil, gangOrReason end

    local gang = gangOrReason
    local discount = getBestTurfDiscount(gang.name)

    local items = {}
    for _, item in ipairs(Config.BlackMarket.items or {}) do
        if gang.grade >= (item.minGrade or 0) then
            local price = tonumber(item.price) or 0
            local finalPrice = math.floor(price * (1.0 - discount))

            items[#items + 1] = {
                name = item.name,
                label = item.label or item.name,
                amount = item.amount or 1,
                minGrade = item.minGrade or 0,
                price = price,
                finalPrice = finalPrice,
                discount = discount
            }
        end
    end

    return {
        location = Config.BlackMarket.locations[locationId],
        gang = gang,
        items = items,
        discount = discount
    }
end)

RegisterNetEvent('creally_gangs:server:buyBlackMarketItem', function(locationId, itemName)
    local src = source
    local ok, gangOrReason = canUseMarket(src, locationId)
    if not ok then
        CG.Notify(src, gangOrReason, 'error')
        return
    end

    local gang = gangOrReason
    local item = getItem(itemName)
    if not item then
        CG.Notify(src, 'Invalid item.', 'error')
        return
    end

    if gang.grade < (item.minGrade or 0) then
        CG.Notify(src, 'Your rank cannot buy this item.', 'error')
        return
    end

    local discount = getBestTurfDiscount(gang.name)
    local finalPrice = math.floor((tonumber(item.price) or 0) * (1.0 - discount))

    local paid, reason = CG.RemoveDirtyMoney(src, finalPrice, 'gang_black_market')
    if not paid then
        CG.Notify(src, ('Not enough dirty money: %s'):format(reason or 'payment_failed'), 'error')
        return
    end

    local added, addReason = exports[Config.InventoryResource]:AddItem(src, item.name, item.amount or 1)
    if not added then
        CG.GiveDirtyMoney(src, finalPrice, 'black_market_refund')
        CG.Notify(src, ('Could not add item, refunded: %s'):format(addReason or 'inventory_failed'), 'error')
        return
    end

    CG.Log(gang.name, 'black_market_purchase', ('%s bought %sx %s for $%s.'):format(CG.SafePlayerName(src), item.amount or 1, item.label or item.name, finalPrice), CG.GetCitizenId(src))
    CG.Notify(src, ('Purchased %s for $%s.'):format(item.label or item.name, finalPrice), 'success')
end)
