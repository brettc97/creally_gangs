RegisterCommand('cg_setgang', function(src, args)
    if not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    local target = tonumber(args[1])
    local gangName = args[2]
    local grade = tonumber(args[3]) or 0

    if not target or not gangName or not Config.Gangs[gangName] then
        if src == 0 then
            print('Usage: cg_setgang [id] [gang] [grade]')
        else
            CG.Notify(src, 'Usage: /cg_setgang [id] [gang] [grade]', 'error')
        end
        return
    end

    local ok, reason = CG.SetPlayerGang(target, gangName, grade)
    if not ok then
        CG.Notify(src, reason or 'Failed to set gang.', 'error')
        return
    end

    CG.Notify(target, ('You were added to %s.'):format(Config.Gangs[gangName].label), 'success')
    if src ~= 0 then CG.Notify(src, 'Gang updated.', 'success') end
end, false)

RegisterCommand('cg_removegang', function(src, args)
    if not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    local target = tonumber(args[1])
    if not target then
        if src == 0 then
            print('Usage: cg_removegang [id]')
        else
            CG.Notify(src, 'Usage: /cg_removegang [id]', 'error')
        end
        return
    end

    local ok, reason = CG.SetPlayerGang(target, 'none', 0)
    if not ok then
        CG.Notify(src, reason or 'Failed to remove gang.', 'error')
        return
    end

    CG.Notify(target, 'You were removed from your gang.', 'inform')
    if src ~= 0 then CG.Notify(src, 'Gang removed.', 'success') end
end, false)

RegisterCommand('cg_turfowner', function(src, args)
    if not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    local turfName = args[1]
    local gangName = args[2]

    if not turfName or not Config.Turfs[turfName] or (gangName and gangName ~= 'none' and not Config.Gangs[gangName]) then
        if src == 0 then
            print('Usage: cg_turfowner [turf] [gang|none]')
        else
            CG.Notify(src, 'Usage: /cg_turfowner [turf] [gang|none]', 'error')
        end
        return
    end

    local turf = CG.Cache.turfs[turfName]
    if not turf then return end

    turf.owner = gangName == 'none' and nil or gangName
    turf.influence = {}
    if turf.owner then
        turf.influence[turf.owner] = Config.Turfs[turfName].influence.defaultOwnerValue or 75
    end

    MySQL.update.await(
        'UPDATE creally_turfs SET owner_gang = ?, influence = ? WHERE name = ?',
        { turf.owner, json.encode(turf.influence), turfName }
    )

    TriggerClientEvent('creally_gangs:client:turfUpdated', -1, turfName, turf.owner, turf.influence)
    if src ~= 0 then CG.Notify(src, 'Turf owner updated.', 'success') end
end, false)

RegisterCommand('cg_info', function(src)
    if src == 0 then return end

    local gang = CG.GetPlayerGang(src)
    if not gang then
        CG.Notify(src, 'You are not in a gang.', 'inform')
        return
    end

    local gangData = CG.Cache.gangs[gang.name]
    CG.Notify(src, ('%s | Rank: %s | Balance: $%s'):format(gang.label, gang.grade, gangData and gangData.balance or 0), 'inform')
end, false)


-- Debug/testing command: manually add influence to a turf.
-- Usage: /cg_addinfluence [turf] [gang] [amount] [reason]
RegisterCommand('cg_addinfluence', function(src, args)
    if not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    local turfName = args[1]
    local gangName = args[2]
    local amount = tonumber(args[3])
    local reason = args[4] or 'admin_test'

    if not turfName or not Config.Turfs[turfName] or not gangName or not Config.Gangs[gangName] or not amount then
        CG.Notify(src, 'Usage: /cg_addinfluence [turf] [gang] [amount] [reason]', 'error')
        return
    end

    local actor = src ~= 0 and CG.GetCitizenId(src) or nil
    local ok = CG.AddTurfInfluence(turfName, gangName, amount, reason, actor)
    if not ok then
        CG.Notify(src, 'Failed to add turf influence.', 'error')
        return
    end

    CG.Notify(src, ('Added %s influence to %s for %s.'):format(amount, gangName, turfName), 'success')
end, false)

-- Debug/testing command: simulate a qbx_drugs sale for the current player.
-- Usage: /cg_testdrugsale [amount]
-- Must be in a configured gang and physically inside a configured turf.
RegisterCommand('cg_testdrugsale', function(src, args)
    if src == 0 then
        print('This command must be used in-game.')
        return
    end

    if not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    local amount = tonumber(args[1])
    local ok, reason = CG.RegisterDrugSale(src, amount)

    if not ok then
        CG.Notify(src, ('Drug-sale test failed: %s'):format(reason or 'unknown'), 'error')
        return
    end

    CG.Notify(src, 'Drug-sale influence test succeeded.', 'success')
end, false)




RegisterCommand('cg_refreshblocks', function(src)
    if src ~= 0 and not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    TriggerClientEvent('creally_gangs:client:refreshBlocks', -1)

    if src == 0 then
        print('[creally_gangs] Refreshed block blips for all players.')
    else
        CG.Notify(src, 'Refreshed block blips.', 'success')
    end
end, false)
