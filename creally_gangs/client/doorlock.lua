local function doorNotify(description, type)
    lib.notify({
        title = 'Gang Doors',
        description = description,
        type = type or 'inform',
        position = Config.Notifications.position
    })
end

RegisterCommand('cg_neardoor', function()
    if GetResourceState(Config.DoorlockResource) ~= 'started' then
        doorNotify('ox_doorlock is not started.', 'error')
        return
    end

    local ok, doorId = pcall(function()
        return exports[Config.DoorlockResource]:getClosestDoor()
    end)

    if not ok then
        doorNotify(('Failed to read closest door: %s'):format(doorId), 'error')
        return
    end

    if not doorId then
        doorNotify('No ox_doorlock door found nearby.', 'error')
        return
    end

    print(('[creally_gangs] Closest ox_doorlock door ID: %s'):format(doorId))
    doorNotify(('Closest ox_doorlock door ID: %s'):format(doorId), 'success')
end, false)
