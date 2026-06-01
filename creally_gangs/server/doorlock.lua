CG = CG or {}

local function getDoorlockConfig(gangName)
    local gang = Config.Gangs[gangName]
    if not gang or not gang.doorlocks or not gang.doorlocks.enabled then
        return nil
    end

    return gang.doorlocks
end

local function hasDoorIds(doorlocks)
    return doorlocks and type(doorlocks.ids) == 'table' and #doorlocks.ids > 0
end

local function canControlDoors(src, gangName)
    local gang = CG.GetPlayerGang(src)
    if not gang or gang.name ~= gangName then
        return false, 'You are not in this gang.'
    end

    local gangConfig = Config.Gangs[gangName]
    local bossMinGrade = gangConfig and gangConfig.bossMenu and gangConfig.bossMenu.minGrade or gangConfig and gangConfig.bossGrade or 4

    if gang.grade < bossMinGrade then
        return false, 'You are not allowed to control gang doors.'
    end

    return true
end

function CG.SetGangDoorState(gangName, state, actorSrc, reason)
    if not Config.Modules.doorlocks then
        return false, 'Doorlocks module is disabled.'
    end

    if GetResourceState(Config.DoorlockResource) ~= 'started' then
        return false, 'ox_doorlock is not started.'
    end

    local doorlocks = getDoorlockConfig(gangName)
    if not doorlocks then
        return false, 'This gang has no doorlock config.'
    end

    if not hasDoorIds(doorlocks) then
        return false, 'No ox_doorlock IDs are configured for this gang.'
    end

    state = tonumber(state)
    if state ~= 0 and state ~= 1 then
        return false, 'Invalid door state. Use 0 unlocked or 1 locked.'
    end

    for _, doorId in ipairs(doorlocks.ids) do
        TriggerEvent('ox_doorlock:setState', doorId, state)
    end

    local stateText = state == 1 and 'locked' or 'unlocked'
    CG.Log(gangName, 'door_' .. stateText, ('%s gang doors. Reason: %s'):format(stateText:gsub('^%l', string.upper), reason or 'manual'), actorSrc and CG.GetCitizenId(actorSrc) or nil)

    return true
end

function CG.LockGangDoorsOnStart()
    if not Config.Modules.doorlocks then return end
    if GetResourceState(Config.DoorlockResource) ~= 'started' then return end

    for gangName, gang in pairs(Config.Gangs) do
        local doorlocks = gang.doorlocks
        if doorlocks and doorlocks.enabled and doorlocks.lockOnStart and hasDoorIds(doorlocks) then
            CG.SetGangDoorState(gangName, 1, nil, 'resource_start')
        end
    end
end

RegisterNetEvent('creally_gangs:server:setGangDoorState', function(gangName, state)
    local src = source

    local doorlocks = getDoorlockConfig(gangName)
    if not doorlocks or not doorlocks.allowBossControls then
        CG.Notify(src, 'Gang door controls are disabled.', 'error')
        return
    end

    local ok, reason = canControlDoors(src, gangName)
    if not ok then
        CG.Notify(src, reason, 'error')
        return
    end

    local setOk, setReason = CG.SetGangDoorState(gangName, state, src, 'boss_menu')
    if not setOk then
        CG.Notify(src, setReason, 'error')
        return
    end

    CG.Notify(src, state == 1 and 'Gang doors locked.' or 'Gang doors unlocked.', 'success')
end)

RegisterCommand('cg_doorstate', function(src, args)
    if not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    local gangName = args[1]
    local state = tonumber(args[2])

    if not gangName or not Config.Gangs[gangName] or (state ~= 0 and state ~= 1) then
        CG.Notify(src, 'Usage: /cg_doorstate [gang] [0 unlocked | 1 locked]', 'error')
        return
    end

    local ok, reason = CG.SetGangDoorState(gangName, state, src, 'admin_command')
    if not ok then
        CG.Notify(src, reason, 'error')
        return
    end

    CG.Notify(src, state == 1 and 'Gang doors locked.' or 'Gang doors unlocked.', 'success')
end, false)
