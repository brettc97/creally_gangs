local function notify(description, type, title)
    lib.notify({
        title = title or 'Gangs',
        description = description,
        type = type or 'inform',
        position = Config.Notifications.position
    })
end

RegisterNetEvent('creally_gangs:client:startCapture', function(token, turfName, turfLabel, duration)
    local ok = lib.progressCircle({
        duration = duration * 1000,
        label = ('Capturing %s'):format(turfLabel),
        position = 'bottom',
        useWhileDead = false,
        canCancel = true,
        disable = {
            move = false,
            car = true,
            combat = false
        }
    })

    TriggerServerEvent('creally_gangs:server:finishCapture', token, ok == true)
end)


RegisterNetEvent('creally_gangs:client:startRaidProgress', function(gangName, duration)
    local ok = lib.progressCircle({
        duration = (duration or 30) * 1000,
        label = 'Raiding gang stash',
        position = 'bottom',
        useWhileDead = false,
        canCancel = true,
        disable = {
            move = true,
            car = true,
            combat = true
        }
    })

    TriggerServerEvent('creally_gangs:server:finishRaidGangStash', gangName, ok == true)
end)

RegisterNetEvent('creally_gangs:client:turfUpdated', function(turfName, owner, influence)
    if Config.Debug then
        print(('[creally_gangs] Turf %s updated. Owner: %s Influence: %s'):format(
            turfName,
            owner or 'none',
            json.encode(influence or {})
        ))
    end
end)

RegisterNetEvent('creally_gangs:client:notify', function(description, type, title)
    notify(description, type, title)
end)
