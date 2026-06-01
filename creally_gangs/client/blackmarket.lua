local function openBlackMarket(locationId)
    local data, err = lib.callback.await('creally_gangs:server:getBlackMarketData', false, locationId)

    if not data then
        lib.notify({
            title = 'Black Market',
            description = err or 'Unable to open black market.',
            type = 'error',
            position = Config.Notifications.position
        })
        return
    end

    local options = {}

    if data.discount and data.discount > 0 then
        options[#options + 1] = {
            title = 'Turf Discount Active',
            description = ('%s%% discount because your gang controls turf.'):format(math.floor(data.discount * 100)),
            icon = 'percent',
            disabled = true
        }
    end

    for _, item in ipairs(data.items or {}) do
        local description = ('$%s dirty money'):format(item.finalPrice)
        if item.discount and item.discount > 0 then
            description = description .. (' | Normally $%s'):format(item.price)
        end

        options[#options + 1] = {
            title = ('%sx %s'):format(item.amount or 1, item.label),
            description = description,
            icon = 'cart-shopping',
            onSelect = function()
                TriggerServerEvent('creally_gangs:server:buyBlackMarketItem', locationId, item.name)
            end
        }
    end

    lib.registerContext({
        id = 'creally_gangs_blackmarket_' .. locationId,
        title = data.location.label or 'Black Market',
        options = options
    })

    lib.showContext('creally_gangs_blackmarket_' .. locationId)
end

RegisterNetEvent('creally_gangs:client:openBlackMarket', openBlackMarket)

CreateThread(function()
    Wait(1500)

    if not Config.Modules.blackMarket or not Config.BlackMarket.enabled then return end

    for locationId, location in pairs(Config.BlackMarket.locations or {}) do
        exports[Config.TargetResource]:addBoxZone({
            coords = location.coords,
            size = location.size or vec3(1.5, 1.5, 2.0),
            rotation = location.rotation or 0.0,
            debug = Config.Debug,
            options = {
                {
                    name = 'creally_blackmarket_' .. locationId,
                    icon = 'fa-solid fa-cart-shopping',
                    label = location.label or 'Black Market',
                    onSelect = function()
                        openBlackMarket(locationId)
                    end
                }
            }
        })
    end
end)
