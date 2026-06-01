CG = CG or {}

local function dispatchFromSource(src, alertConfig, coords, extraMessage)
    if not Config.Modules.dispatch or not Config.Dispatch.enabled or not alertConfig or not alertConfig.enabled then
        return
    end

    TriggerClientEvent('creally_gangs:client:dispatchAlert', src, {
        coords = coords,
        message = extraMessage or alertConfig.message,
        code = alertConfig.code,
        codeName = alertConfig.codeName,
        priority = alertConfig.priority,
        sprite = alertConfig.sprite,
        color = alertConfig.color,
        scale = alertConfig.scale,
        length = alertConfig.length,
        radius = alertConfig.radius,
        jobs = alertConfig.jobs
    })
end

function CG.DispatchTurfCapture(src, turfName)
    local turf = Config.Turfs[turfName]
    if not turf then return end

    dispatchFromSource(
        src,
        Config.Dispatch.turfCapture,
        turf.center,
        ('%s: %s'):format(Config.Dispatch.turfCapture.message, turf.label)
    )
end

function CG.DispatchStashRaid(src, gangName)
    local gang = Config.Gangs[gangName]
    if not gang or not gang.stash then return end

    dispatchFromSource(
        src,
        Config.Dispatch.stashRaid,
        gang.stash.coords,
        ('%s: %s'):format(Config.Dispatch.stashRaid.message, gang.label)
    )
end
