CG = CG or {}

local function shouldIgnoreKill(killerSrc, victimSrc)
    killerSrc = tonumber(killerSrc)
    victimSrc = tonumber(victimSrc)

    if not Config.Modules.deathInfluence or not Config.DeathInfluence.enabled then
        return true, 'disabled'
    end

    if not killerSrc or not victimSrc or killerSrc <= 0 or victimSrc <= 0 then
        return true, 'invalid_players'
    end

    if killerSrc == victimSrc then
        return true, 'suicide'
    end

    if not GetPlayerName(killerSrc) or not GetPlayerName(victimSrc) then
        return true, 'player_not_online'
    end

    if Config.DeathInfluence.ignoreSameGangKills then
        local killerGang = CG.GetPlayerGang(killerSrc)
        local victimGang = CG.GetPlayerGang(victimSrc)

        if killerGang and victimGang and killerGang.name == victimGang.name then
            return true, 'same_gang'
        end
    end

    return false
end

function CG.HandlePlayerKill(killerSrc, victimSrc, turfName, reason)
    local ignore, why = shouldIgnoreKill(killerSrc, victimSrc)
    if ignore then
        if Config.Debug then
            CG.Debug(('Ignored kill/death influence: %s'):format(why or 'unknown'))
        end
        return false, why
    end

    local ok, result = CG.RegisterKillDeath(killerSrc, victimSrc, turfName)
    if CG.AddWarKill then CG.AddWarKill(killerSrc, victimSrc) end

    if ok then
        local killerGang = CG.GetPlayerGang(killerSrc)
        local victimGang = CG.GetPlayerGang(victimSrc)

        if killerGang then
            CG.Log(killerGang.name, 'turf_kill', ('Killed player ID %s. Reason: %s'):format(victimSrc, reason or 'unknown'), CG.GetCitizenId(killerSrc))
        end

        if victimGang then
            CG.Log(victimGang.name, 'turf_death', ('Died to player ID %s. Reason: %s'):format(killerSrc, reason or 'unknown'), CG.GetCitizenId(victimSrc))
        end
    end

    return ok, result
end

AddEventHandler('creally_gangs:server:registerKillDeath', function(killerSrc, victimSrc, turfName, reason)
    CG.HandlePlayerKill(killerSrc, victimSrc, turfName, reason or 'external_event')
end)

AddEventHandler('baseevents:onPlayerKilled', function(killerId, data)
    if not Config.Modules.deathInfluence or not Config.DeathInfluence.enabled then return end
    if not Config.DeathInfluence.useBaseEvents then return end

    local victimSrc = source
    local killerSrc = tonumber(killerId)

    if Config.DeathInfluence.requirePlayerKiller and (not killerSrc or killerSrc <= 0) then
        return
    end

    CG.HandlePlayerKill(killerSrc, victimSrc, nil, 'baseevents:onPlayerKilled')
end)

RegisterCommand('cg_testkill', function(src, args)
    if not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    local killerSrc = tonumber(args[1])
    local victimSrc = tonumber(args[2])

    if not killerSrc or not victimSrc then
        CG.Notify(src, 'Usage: /cg_testkill [killerId] [victimId]', 'error')
        return
    end

    local ok, reason = CG.HandlePlayerKill(killerSrc, victimSrc, nil, 'admin_test')
    if not ok then
        CG.Notify(src, ('Kill test failed: %s'):format(reason or 'unknown'), 'error')
        return
    end

    CG.Notify(src, 'Kill/death influence test succeeded.', 'success')
end, false)
