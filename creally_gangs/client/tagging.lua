RegisterNetEvent('creally_gangs:client:tagSpot', function(spotName)
    local ok = lib.progressCircle({
        duration = (Config.Tagging.durationSeconds or 12) * 1000,
        label = 'Tagging area',
        position = 'bottom',
        canCancel = true,
        disable = { move = true, car = true, combat = true }
    })

    if ok then
        TriggerServerEvent('creally_gangs:server:tagSpot', spotName)
    end
end)
