RegisterNetEvent('creally_gangs:client:dispatchAlert', function(data)
    if not Config.Modules.dispatch or not Config.Dispatch.enabled then return end

    local coords = data.coords or GetEntityCoords(cache.ped)

    if Config.Dispatch.usePsDispatch and GetResourceState(Config.DispatchResource) == 'started' then
        local ok = pcall(function()
            exports[Config.DispatchResource]:CustomAlert({
                coords = coords,
                message = data.message or 'Gang Activity',
                dispatchCode = data.code or '10-66',
                description = data.message or 'Gang Activity',
                radius = data.radius or 0,
                sprite = data.sprite or 437,
                color = data.color or 1,
                scale = data.scale or 1.0,
                length = data.length or 4,
                codeName = data.codeName or 'gang_activity',
                priority = data.priority or 2,
                jobs = data.jobs or { 'leo' }
            })
        end)

        if ok then return end
    end

    TriggerServerEvent('police:server:policeAlert', data.message or 'Gang Activity')
end)
