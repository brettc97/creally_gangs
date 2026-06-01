local function coordString(coords)
    if not coords then return 'Not configured' end
    return ('%.2f, %.2f, %.2f'):format(coords.x, coords.y, coords.z)
end

local function openSingleTraphouseMenu(houseName, parentMenu)
    local house = Config.Traphouses and Config.Traphouses.houses and Config.Traphouses.houses[houseName]
    if not house then
        lib.notify({
            title = 'Traphouses',
            description = 'That traphouse is not configured.',
            type = 'error',
            position = Config.Notifications.position
        })
        return
    end

    local doorCount = house.doorlocks and house.doorlocks.ids and #house.doorlocks.ids or 0

    local options = {
        {
            title = 'Traphouse Info',
            description = 'Farming and processing are handled by it-drugs. This menu controls gang access features only.',
            icon = 'house',
            metadata = {
                { label = 'Gang', value = house.gang or 'None' },
                { label = 'Center', value = coordString(house.center) },
                { label = 'Doorlocks', value = tostring(doorCount) },
                { label = 'it-drugs Processing Required Here', value = tostring(Config.ITDrugs and Config.ITDrugs.requireTraphouseForProcessing == true) }
            },
            disabled = true
        }
    }

    if house.doorlocks and house.doorlocks.enabled and house.doorlocks.bossControls ~= false then
        options[#options + 1] = {
            title = 'Lock Traphouse Doors',
            description = ('Lock %s configured door(s)'):format(doorCount),
            icon = 'lock',
            disabled = doorCount <= 0,
            onSelect = function()
                TriggerServerEvent('creally_gangs:server:setTraphouseDoors', houseName, true)
            end
        }

        options[#options + 1] = {
            title = 'Unlock Traphouse Doors',
            description = ('Unlock %s configured door(s)'):format(doorCount),
            icon = 'unlock',
            disabled = doorCount <= 0,
            onSelect = function()
                TriggerServerEvent('creally_gangs:server:setTraphouseDoors', houseName, false)
            end
        }
    else
        options[#options + 1] = {
            title = 'Door Controls Disabled',
            description = 'Enable doorlocks.bossControls and configure ox_doorlock IDs to use this.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_traphouse_' .. houseName,
        title = house.label or 'Traphouse',
        menu = parentMenu,
        options = options
    })

    lib.showContext('creally_gangs_traphouse_' .. houseName)
end

RegisterNetEvent('creally_gangs:client:openTraphouseMenu', function(houseName, parentMenu)
    openSingleTraphouseMenu(houseName, parentMenu)
end)

RegisterNetEvent('creally_gangs:client:openGangTraphouses', function(gangName)
    local data, err = lib.callback.await('creally_gangs:server:getGangTraphouses', false, gangName)

    if not data then
        lib.notify({
            title = 'Traphouses',
            description = err or 'Unable to load traphouses.',
            type = 'error',
            position = Config.Notifications.position
        })
        return
    end

    local menuId = 'creally_gangs_traphouses_' .. gangName
    local options = {}

    for _, house in ipairs(data.houses or {}) do
        options[#options + 1] = {
            title = house.label or house.name,
            description = ('Gang: %s | Doors: %s | Distance: %sm'):format(
                house.gangLabel or house.gang or 'None',
                house.doorCount or 0,
                house.distance or '?'
            ),
            icon = house.isOwnedByGang and 'house-lock' or 'house',
            metadata = {
                { label = 'Name', value = house.name },
                { label = 'Center', value = house.centerText or 'Not configured' },
                { label = 'Door Controls', value = house.doorControls and 'Enabled' or 'Disabled' },
                { label = 'Inside Radius', value = house.inside and 'Yes' or 'No' }
            },
            onSelect = function()
                openSingleTraphouseMenu(house.name, menuId)
            end
        }
    end

    if #options == 0 then
        options[#options + 1] = {
            title = 'No traphouses configured',
            description = 'No traphouses are configured for this gang yet.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = menuId,
        title = (data.gangLabel or gangName) .. ' Traphouses',
        menu = 'creally_gangs_boss_' .. gangName,
        options = options
    })

    lib.showContext(menuId)
end)
