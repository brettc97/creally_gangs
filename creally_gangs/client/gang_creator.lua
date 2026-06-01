local createdCreatorZones = {}

local function notify(description, type)
    lib.notify({
        title = 'Gang Creator',
        description = description,
        type = type or 'inform',
        position = Config.Notifications.position
    })
end

local function toVec3(coords)
    if type(coords) == 'vector3' then return coords end
    coords = coords or {}

    return vec3(
        tonumber(coords.x or coords[1]) or 0.0,
        tonumber(coords.y or coords[2]) or 0.0,
        tonumber(coords.z or coords[3]) or 0.0
    )
end

local function coordString(coords)
    coords = toVec3(coords)
    return ('%.2f, %.2f, %.2f'):format(coords.x, coords.y, coords.z)
end

local function removeZone(name)
    if createdCreatorZones[name] then
        pcall(function()
            exports[Config.TargetResource]:removeZone(createdCreatorZones[name])
        end)
        createdCreatorZones[name] = nil
    end
end

local function addZone(name, data)
    removeZone(name)
    createdCreatorZones[name] = exports[Config.TargetResource]:addBoxZone(data)
end

local function addSphereZone(name, data)
    removeZone(name)
    createdCreatorZones[name] = exports[Config.TargetResource]:addSphereZone(data)
end

local function applyCreatedGangClient(payload)
    if type(payload) ~= 'table' or not payload.name then return end

    local gangName = payload.name

    Config.Gangs[gangName] = payload.gang or Config.Gangs[gangName]
    if Config.Gangs[gangName] then
        if Config.Gangs[gangName].bossMenu then
            Config.Gangs[gangName].bossMenu.coords = toVec3(Config.Gangs[gangName].bossMenu.coords)
            Config.Gangs[gangName].bossMenu.size = toVec3(Config.Gangs[gangName].bossMenu.size)
        end

        if Config.Gangs[gangName].stash then
            Config.Gangs[gangName].stash.coords = toVec3(Config.Gangs[gangName].stash.coords)
            Config.Gangs[gangName].stash.size = toVec3(Config.Gangs[gangName].stash.size)
        end
    end

    if payload.turfName and payload.turf then
        Config.Turfs[payload.turfName] = payload.turf
        Config.Turfs[payload.turfName].center = toVec3(Config.Turfs[payload.turfName].center)
    end

    if payload.protectionSpotName and payload.protectionSpot then
        Config.ProtectionMoney = Config.ProtectionMoney or { enabled = true, spots = {} }
        Config.ProtectionMoney.spots = Config.ProtectionMoney.spots or {}
        Config.ProtectionMoney.spots[payload.protectionSpotName] = payload.protectionSpot
        Config.ProtectionMoney.spots[payload.protectionSpotName].coords = toVec3(Config.ProtectionMoney.spots[payload.protectionSpotName].coords)
        Config.ProtectionMoney.spots[payload.protectionSpotName].size = toVec3(Config.ProtectionMoney.spots[payload.protectionSpotName].size)
    end

    if payload.traphouseName and payload.traphouse then
        Config.Traphouses = Config.Traphouses or { enabled = true, houses = {} }
        Config.Traphouses.houses = Config.Traphouses.houses or {}
        Config.Traphouses.houses[payload.traphouseName] = payload.traphouse
        Config.Traphouses.houses[payload.traphouseName].center = toVec3(Config.Traphouses.houses[payload.traphouseName].center)
    end

    if Config.BlockMap and Config.BlockMap.gangColors then
        Config.BlockMap.gangColors[gangName] = tonumber(payload.blockColor) or tonumber(Config.Gangs[gangName] and Config.Gangs[gangName].blockColor) or 40
    end

    local gang = Config.Gangs[gangName]
    if gang and gang.stash and gang.stash.enabled then
        addZone(('creator_gang_stash_%s'):format(gangName), {
            coords = gang.stash.coords,
            size = gang.stash.size or vec3(1.5, 1.5, 2.0),
            rotation = gang.stash.rotation or 0.0,
            debug = Config.Debug,
            options = {
                {
                    name = ('creator_open_gang_stash_%s'):format(gangName),
                    icon = 'fa-solid fa-box-open',
                    label = ('Open %s Stash'):format(gang.label),
                    onSelect = function()
                        TriggerServerEvent('creally_gangs:server:openGangStash', gangName)
                    end
                },
                {
                    name = ('creator_raid_gang_stash_%s'):format(gangName),
                    icon = 'fa-solid fa-shield-halved',
                    label = ('Raid %s Stash'):format(gang.label),
                    onSelect = function()
                        TriggerServerEvent('creally_gangs:server:requestRaidGangStash', gangName)
                    end
                }
            }
        })
    end

    if gang and gang.bossMenu and gang.bossMenu.enabled then
        addZone(('creator_gang_boss_%s'):format(gangName), {
            coords = gang.bossMenu.coords,
            size = gang.bossMenu.size or vec3(1.5, 1.5, 2.0),
            rotation = gang.bossMenu.rotation or 0.0,
            debug = Config.Debug,
            options = {
                {
                    name = ('creator_open_gang_boss_%s'):format(gangName),
                    icon = 'fa-solid fa-user-tie',
                    label = ('Open %s Boss Menu'):format(gang.label),
                    onSelect = function()
                        TriggerEvent('creally_gangs:client:openBossMenu', gangName)
                    end
                }
            }
        })
    end

    if payload.turfName and Config.Turfs[payload.turfName] then
        local turf = Config.Turfs[payload.turfName]

        addSphereZone(('creator_turf_%s'):format(payload.turfName), {
            coords = turf.center,
            radius = turf.radius or 75.0,
            debug = Config.Debug,
            options = {
                {
                    name = ('creator_check_turf_%s'):format(payload.turfName),
                    icon = 'fa-solid fa-map',
                    label = ('Check %s'):format(turf.label),
                    onSelect = function()
                        TriggerEvent('creally_gangs:client:checkTurf', payload.turfName)
                    end
                },
                {
                    name = ('creator_capture_turf_%s'):format(payload.turfName),
                    icon = 'fa-solid fa-flag',
                    label = ('Capture %s'):format(turf.label),
                    onSelect = function()
                        TriggerServerEvent('creally_gangs:server:startCapture', payload.turfName)
                    end
                }
            }
        })
    end

    if payload.protectionSpotName and Config.ProtectionMoney and Config.ProtectionMoney.spots[payload.protectionSpotName] then
        local spot = Config.ProtectionMoney.spots[payload.protectionSpotName]

        addZone(('creator_protection_%s'):format(payload.protectionSpotName), {
            coords = spot.coords,
            size = spot.size or vec3(1.5, 1.5, 2.0),
            rotation = spot.rotation or 0.0,
            debug = Config.Debug,
            options = {
                {
                    name = ('creator_protection_%s'):format(payload.protectionSpotName),
                    icon = 'fa-solid fa-hand-holding-dollar',
                    label = spot.label or 'Collect Protection Money',
                    onSelect = function()
                        TriggerEvent('creally_gangs:client:openProtectionMoneyMenu', payload.protectionSpotName)
                    end
                }
            }
        })
    end

    if payload.traphouseName and Config.Traphouses and Config.Traphouses.houses[payload.traphouseName] then
        local house = Config.Traphouses.houses[payload.traphouseName]

        addZone(('creator_traphouse_%s'):format(payload.traphouseName), {
            coords = house.center,
            size = vec3(1.5, 1.5, 2.0),
            rotation = 0.0,
            debug = Config.Debug,
            options = {
                {
                    name = ('creator_traphouse_menu_%s'):format(payload.traphouseName),
                    icon = 'fa-solid fa-house-lock',
                    label = (house.label or 'Traphouse') .. ' Controls',
                    onSelect = function()
                        TriggerEvent('creally_gangs:client:openTraphouseMenu', payload.traphouseName)
                    end
                }
            }
        })
    end
end

local function openGangCreator()
    local allowed = lib.callback.await('creally_gangs:server:canUseGangCreator', false)

    if not allowed then
        notify('You are not allowed to use the gang creator.', 'error')
        return
    end

    local coords = GetEntityCoords(PlayerPedId())

    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        coords = {
            x = coords.x,
            y = coords.y,
            z = coords.z
        },
        defaults = Config.GangCreator and Config.GangCreator.defaults or {}
    })
end

local function quickCreate(args)
    local rawName = args[1]
    local labelParts = {}

    for i = 2, #args do
        labelParts[#labelParts + 1] = args[i]
    end

    local label = table.concat(labelParts, ' ')
    if label == '' then label = rawName end

    local coords = GetEntityCoords(PlayerPedId())

    local ok, message, payload = lib.callback.await('creally_gangs:server:quickCreateGang', false, {
        name = rawName,
        label = label,
        bossCoords = { x = coords.x, y = coords.y, z = coords.z },
        stashCoords = { x = coords.x + 1.5, y = coords.y, z = coords.z },
        blockCoords = { x = coords.x, y = coords.y, z = coords.z },
        protectionCoords = { x = coords.x + 2.5, y = coords.y, z = coords.z },
        traphouseCoords = { x = coords.x + 4.0, y = coords.y, z = coords.z }
    })

    notify(message or (ok and 'Gang created.' or 'Could not create gang.'), ok and 'success' or 'error')

    if ok and payload then
        applyCreatedGangClient(payload)
        TriggerEvent('creally_gangs:client:refreshBlocks')
    end
end

local function handleCreateGangCommand(_, args)
    if args[1] and args[1]:lower() ~= 'ui' then
        if args[1]:lower() == 'quick' then
            table.remove(args, 1)
        end

        if not args[1] then
            notify('Usage: /creategang [gang_id] [Label]', 'error')
            return
        end

        quickCreate(args)
        return
    end

    openGangCreator()
end

RegisterCommand(Config.GangCreator and Config.GangCreator.command or 'creategang', handleCreateGangCommand, false)
RegisterCommand(Config.GangCreator and Config.GangCreator.alias or 'gangcreator', function()
    openGangCreator()
end, false)

RegisterNUICallback('close', function(_, cb)
    SetNuiFocus(false, false)
    cb({ ok = true })
end)

RegisterNUICallback('getCoords', function(_, cb)
    local coords = GetEntityCoords(PlayerPedId())
    cb({
        ok = true,
        coords = {
            x = coords.x,
            y = coords.y,
            z = coords.z,
            text = coordString(coords)
        }
    })
end)

RegisterNUICallback('createGang', function(data, cb)
    local ok, message, payload = lib.callback.await('creally_gangs:server:createGangFromNui', false, data or {})

    cb({
        ok = ok == true,
        message = message or (ok and 'Gang created.' or 'Could not create gang.')
    })

    notify(message or (ok and 'Gang created.' or 'Could not create gang.'), ok and 'success' or 'error')

    if ok and payload then
        applyCreatedGangClient(payload)
        TriggerEvent('creally_gangs:client:refreshBlocks')
        SetNuiFocus(false, false)
        SendNUIMessage({ action = 'close' })
    end
end)

RegisterNetEvent('creally_gangs:client:syncCreatedGang', function(payload)
    applyCreatedGangClient(payload)
end)

CreateThread(function()
    Wait(2500)

    local payloads = lib.callback.await('creally_gangs:server:getCreatedGangClientData', false)

    for _, payload in ipairs(payloads or {}) do
        applyCreatedGangClient(payload)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    for _, zoneId in pairs(createdCreatorZones) do
        pcall(function()
            exports[Config.TargetResource]:removeZone(zoneId)
        end)
    end

    SetNuiFocus(false, false)
end)
