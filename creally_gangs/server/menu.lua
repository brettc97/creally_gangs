CG = CG or {}

local function bossAccess(src, gangName)
    local gang = CG.GetPlayerGang(src)
    if not gang or gang.name ~= gangName then
        return false, 'You are not in this gang.'
    end

    local gangConfig = Config.Gangs[gangName]
    if not gangConfig or not gangConfig.bossMenu then
        return false, 'Invalid gang boss menu.'
    end

    local minGrade = gangConfig.bossMenu.minGrade or gangConfig.bossGrade or 4
    if gang.grade < minGrade then
        return false, 'You are not allowed to use the boss menu.'
    end

    return true, gang, gangConfig
end

local function getTargetGangInfo(target)
    return CG.GetPlayerGang(target)
end

local function maxSharedGrade()
    local max = 0
    for grade in pairs(Config.SharedRanks) do
        grade = tonumber(grade)
        if grade and grade > max then
            max = grade
        end
    end
    return max
end

lib.callback.register('creally_gangs:server:getBossData', function(src, gangName)
    local ok, result = bossAccess(src, gangName)
    if not ok then
        return nil, result
    end

    local gangData = CG.Cache.gangs[gangName]
    local members = CG.GetOnlineGangMembers(gangName)
return {
        gang = gangData,
        members = members,
        ranks = Config.SharedRanks,
        maxGrade = maxSharedGrade(),
        blocks = CG.GetGangTurfStatuses and CG.GetGangTurfStatuses(gangName) or {}
    }
end)

RegisterNetEvent('creally_gangs:server:invitePlayer', function(gangName, target)
    local src = source
    target = tonumber(target)

    local ok, actorGang = bossAccess(src, gangName)
    if not ok then
        CG.Notify(src, actorGang, 'error')
        return
    end

    if not target or not GetPlayerName(target) then
        CG.Notify(src, 'That player is no longer online.', 'error')
        return
    end

    if target == src then
        CG.Notify(src, 'You cannot invite yourself.', 'error')
        return
    end

    local targetGang = getTargetGangInfo(target)
    if targetGang then
        CG.Notify(src, 'That player is already in a configured gang.', 'error')
        return
    end

    local setOk, setReason = CG.SetPlayerGang(target, gangName, 0)
    if not setOk then
        CG.Notify(src, setReason or 'Failed to invite player.', 'error')
        return
    end

    CG.Log(gangName, 'member_invite', ('Invited player ID %s as grade 0.'):format(target), CG.GetCitizenId(src))
    CG.Notify(src, ('Invited %s to %s.'):format(GetPlayerName(target), Config.Gangs[gangName].label), 'success')
    CG.Notify(target, ('You were invited to %s.'):format(Config.Gangs[gangName].label), 'success')
end)

RegisterNetEvent('creally_gangs:server:kickMember', function(gangName, target)
    local src = source
    target = tonumber(target)

    local ok, actorGang = bossAccess(src, gangName)
    if not ok then
        CG.Notify(src, actorGang, 'error')
        return
    end

    if not target or not GetPlayerName(target) then
        CG.Notify(src, 'That player is no longer online.', 'error')
        return
    end

    if target == src then
        CG.Notify(src, 'You cannot kick yourself.', 'error')
        return
    end

    local targetGang = getTargetGangInfo(target)
    if not targetGang or targetGang.name ~= gangName then
        CG.Notify(src, 'That player is not in your gang.', 'error')
        return
    end

    if targetGang.grade >= actorGang.grade then
        CG.Notify(src, 'You cannot kick someone with an equal or higher rank.', 'error')
        return
    end

    local setOk, setReason = CG.SetPlayerGang(target, 'none', 0)
    if not setOk then
        CG.Notify(src, setReason or 'Failed to kick player.', 'error')
        return
    end

    CG.Log(gangName, 'member_kick', ('Kicked player ID %s.'):format(target), CG.GetCitizenId(src))
    CG.Notify(src, ('Kicked %s from %s.'):format(GetPlayerName(target), Config.Gangs[gangName].label), 'success')
    CG.Notify(target, ('You were removed from %s.'):format(Config.Gangs[gangName].label), 'inform')
end)

RegisterNetEvent('creally_gangs:server:setMemberGrade', function(gangName, target, newGrade)
    local src = source
    target = tonumber(target)
    newGrade = tonumber(newGrade)

    local ok, actorGang = bossAccess(src, gangName)
    if not ok then
        CG.Notify(src, actorGang, 'error')
        return
    end

    if not target or not GetPlayerName(target) then
        CG.Notify(src, 'That player is no longer online.', 'error')
        return
    end

    if target == src then
        CG.Notify(src, 'You cannot change your own rank.', 'error')
        return
    end

    if newGrade == nil or not Config.SharedRanks[newGrade] then
        CG.Notify(src, 'Invalid rank.', 'error')
        return
    end

    local targetGang = getTargetGangInfo(target)
    if not targetGang or targetGang.name ~= gangName then
        CG.Notify(src, 'That player is not in your gang.', 'error')
        return
    end

    if targetGang.grade >= actorGang.grade then
        CG.Notify(src, 'You cannot manage someone with an equal or higher rank.', 'error')
        return
    end

    if newGrade >= actorGang.grade then
        CG.Notify(src, 'You cannot assign an equal or higher rank than your own.', 'error')
        return
    end

    local setOk, setReason = CG.SetPlayerGang(target, gangName, newGrade)
    if not setOk then
        CG.Notify(src, setReason or 'Failed to set member rank.', 'error')
        return
    end

    local rankLabel = Config.SharedRanks[newGrade].label or tostring(newGrade)
    CG.Log(gangName, 'member_grade', ('Set player ID %s to grade %s.'):format(target, newGrade), CG.GetCitizenId(src))
    CG.Notify(src, ('Set %s to %s.'):format(GetPlayerName(target), rankLabel), 'success')
    CG.Notify(target, ('Your %s rank is now %s.'):format(Config.Gangs[gangName].label, rankLabel), 'inform')
end)

RegisterNetEvent('creally_gangs:server:withdrawGangBalance', function(gangName, amount)
    local src = source
    local ok, message = CG.WithdrawGangBalance(src, gangName, amount)
    CG.Notify(src, message or (ok and 'Withdrew dirty money.' or 'Could not withdraw dirty money.'), ok and 'success' or 'error')
end)



lib.callback.register('creally_gangs:server:getGangLogs', function(src, gangName, limit)
    local ok, result = bossAccess(src, gangName)
    if not ok then
        return nil, result
    end

    limit = math.floor(tonumber(limit) or 50)
    if limit < 1 then limit = 50 end
    if limit > 100 then limit = 100 end

    local logs = MySQL.query.await([[
        SELECT action, message, actor_citizenid, created_at
        FROM creally_gang_logs
        WHERE gang = ?
        ORDER BY id DESC
        LIMIT ?
    ]], { gangName, limit })

    return {
        gang = result,
        gangLabel = Config.Gangs[gangName] and Config.Gangs[gangName].label or gangName,
        logs = logs or {}
    }
end)
