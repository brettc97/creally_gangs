local createdZones = {}

local function addZone(name, data)
    if createdZones[name] then
        exports[Config.TargetResource]:removeZone(createdZones[name])
        createdZones[name] = nil
    end

    createdZones[name] = exports[Config.TargetResource]:addBoxZone(data)
end

CreateThread(function()
    Wait(1000)

    if Config.Modules.stashes then
        for gangName, gang in pairs(Config.Gangs) do
            if gang.stash and gang.stash.enabled then
                addZone(('gang_stash_%s'):format(gangName), {
                    coords = gang.stash.coords,
                    size = gang.stash.size or vec3(1.5, 1.5, 2.0),
                    rotation = gang.stash.rotation or 0.0,
                    debug = Config.Debug,
                    options = {
                        {
                            name = ('open_gang_stash_%s'):format(gangName),
                            icon = 'fa-solid fa-box-open',
                            label = ('Open %s Stash'):format(gang.label),
                            onSelect = function()
                                TriggerServerEvent('creally_gangs:server:openGangStash', gangName)
                            end
                        },
                        {
                            name = ('raid_gang_stash_%s'):format(gangName),
                            icon = 'fa-solid fa-shield-halved',
                            label = ('Raid %s Stash'):format(gang.label),
                            onSelect = function()
                                TriggerServerEvent('creally_gangs:server:requestRaidGangStash', gangName)
                            end
                        }
                    }
                })
            end

            if Config.Modules.bossMenu and gang.bossMenu and gang.bossMenu.enabled then
                addZone(('gang_boss_%s'):format(gangName), {
                    coords = gang.bossMenu.coords,
                    size = gang.bossMenu.size or vec3(1.5, 1.5, 2.0),
                    rotation = gang.bossMenu.rotation or 0.0,
                    debug = Config.Debug,
                    options = {
                        {
                            name = ('open_gang_boss_%s'):format(gangName),
                            icon = 'fa-solid fa-user-tie',
                            label = ('Open %s Boss Menu'):format(gang.label),
                            onSelect = function()
                                TriggerEvent('creally_gangs:client:openBossMenu', gangName)
                            end
                        }
                    }
                })
            end
        end
    end

    if Config.Modules.blocks then
        for turfName, turf in pairs(Config.Turfs or {}) do
            createdZones[('turf_%s'):format(turfName)] = exports[Config.TargetResource]:addSphereZone({
                coords = turf.center,
                radius = turf.radius,
                debug = Config.Debug,
                options = {
                    {
                        name = ('check_turf_%s'):format(turfName),
                        icon = 'fa-solid fa-map',
                        label = ('Check %s'):format(turf.label),
                        onSelect = function()
                            TriggerEvent('creally_gangs:client:checkTurf', turfName)
                        end
                    },
                    {
                        name = ('capture_turf_%s'):format(turfName),
                        icon = 'fa-solid fa-flag',
                        label = ('Capture %s'):format(turf.label),
                        onSelect = function()
                            TriggerServerEvent('creally_gangs:server:startCapture', turfName)
                        end
                    }
                }
            })
        end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    for _, zoneId in pairs(createdZones) do
        exports[Config.TargetResource]:removeZone(zoneId)
    end
end)


-- v10 expansion target zones.
CreateThread(function()
    Wait(1500)

    if Config.Modules.protectionMoney and Config.ProtectionMoney and Config.ProtectionMoney.enabled then
        for spotName, spot in pairs(Config.ProtectionMoney.spots or {}) do
            addZone('creally_protection_' .. spotName, {
                coords = spot.coords,
                size = spot.size or vec3(1.5, 1.5, 2.0),
                rotation = spot.rotation or 0.0,
                debug = Config.Debug,
                options = {
                    {
                        name = 'creally_protection_' .. spotName,
                        icon = 'fa-solid fa-hand-holding-dollar',
                        label = spot.label or 'Collect Protection Money',
                        onSelect = function()
                            TriggerEvent('creally_gangs:client:openProtectionMoneyMenu', spotName)
                        end
                    }
                }
            })
        end
    end

    if Config.Modules.traphouses and Config.Traphouses and Config.Traphouses.enabled then
        for houseName, house in pairs(Config.Traphouses.houses or {}) do
            if house.farm and house.farm.enabled then
                addZone('creally_traphouse_farm_' .. houseName, {
                    coords = house.farm.coords,
                    size = house.farm.size or vec3(2.0, 2.0, 2.0),
                    rotation = house.farm.rotation or 0.0,
                    debug = Config.Debug,
                    options = {
                        {
                            name = 'creally_traphouse_farm_' .. houseName,
                            icon = 'fa-solid fa-seedling',
                            label = 'Harvest Plants',
                            onSelect = function()
                                TriggerEvent('creally_gangs:client:farmTraphouse', houseName)
                            end
                        }
                    }
                })
            end

            if house.processing and house.processing.enabled then
                addZone('creally_traphouse_process_' .. houseName, {
                    coords = house.processing.coords,
                    size = house.processing.size or vec3(2.0, 2.0, 2.0),
                    rotation = house.processing.rotation or 0.0,
                    debug = Config.Debug,
                    options = {
                        {
                            name = 'creally_traphouse_process_' .. houseName,
                            icon = 'fa-solid fa-flask',
                            label = 'Process Drugs',
                            onSelect = function()
                                TriggerEvent('creally_gangs:client:openTraphouseProcessing', houseName)
                            end
                        }
                    }
                })
            end
        end
    end

    if Config.Modules.tagging and Config.Tagging and Config.Tagging.enabled then
        for spotName, spot in pairs(Config.Tagging.spots or {}) do
            addZone('creally_tag_' .. spotName, {
                coords = spot.coords,
                size = spot.size or vec3(2.0, 1.0, 2.0),
                rotation = spot.rotation or 0.0,
                debug = Config.Debug,
                options = {
                    {
                        name = 'creally_tag_' .. spotName,
                        icon = 'fa-solid fa-spray-can',
                        label = spot.label or 'Tag Area',
                        onSelect = function()
                            TriggerEvent('creally_gangs:client:tagSpot', spotName)
                        end
                    }
                }
            })
        end
    end
end)


CreateThread(function()
    Wait(1700)

    if Config.Modules.traphouses and Config.Traphouses and Config.Traphouses.enabled then
        for houseName, house in pairs(Config.Traphouses.houses or {}) do
            local coords = house.center
                or (house.farm and house.farm.coords)
                or (house.processing and house.processing.coords)

            if coords then
                exports[Config.TargetResource]:addBoxZone({
                    coords = coords,
                    size = vec3(1.5, 1.5, 2.0),
                    rotation = 0.0,
                    debug = Config.Debug,
                    options = {
                        {
                            name = 'creally_traphouse_menu_' .. houseName,
                            icon = 'fa-solid fa-house-lock',
                            label = (house.label or 'Traphouse') .. ' Controls',
                            onSelect = function()
                                TriggerEvent('creally_gangs:client:openTraphouseMenu', houseName)
                            end
                        }
                    }
                })
            end
        end
    end
end)
