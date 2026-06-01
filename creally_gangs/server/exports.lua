exports('GetPlayerGang', function(src)
    return CG.GetPlayerGang(src)
end)

exports('HasGang', function(src, gangName)
    return CG.HasGang(src, gangName)
end)

exports('HasGangPermission', function(src, permission)
    return CG.HasPermission(src, permission)
end)

exports('GetTurfOwner', function(turfName)
    return CG.GetTurfOwner(turfName)
end)

exports('IsTurfOwnedBy', function(turfName, gangName)
    return CG.IsTurfOwnedBy(turfName, gangName)
end)

exports('AddTurfInfluence', function(turfName, gangName, amount, eventType, actorCitizenId)
    return CG.AddTurfInfluence(turfName, gangName, amount, eventType, actorCitizenId)
end)

exports('RegisterDrugSale', function(src, amount, turfName)
    return CG.RegisterDrugSale(src, amount, turfName)
end)

exports('RegisterKillDeath', function(killerSrc, victimSrc, turfName)
    return CG.RegisterKillDeath(killerSrc, victimSrc, turfName)
end)

exports('AddGangBalance', function(gangName, amount, reason)
    return CG.AddGangBalance(gangName, amount, reason)
end)


exports('CanAccessGangDoor', function(src, gangName)
    local gangConfig = Config.Gangs[gangName]
    if not gangConfig or not gangConfig.doorlocks or not gangConfig.doorlocks.enabled then
        return false
    end

    local gang = CG.GetPlayerGang(src)
    if gang and gang.name == gangName and gang.grade >= (gangConfig.doorlocks.minGrade or 0) then
        return true
    end

    if gangConfig.doorlocks.policeCanRaid and CG.IsPolice(src) then
        return true
    end

    return false
end)


exports('SetGangDoorState', function(gangName, state, actorSrc, reason)
    if not CG.SetGangDoorState then return false, 'doorlock_module_not_loaded' end
    return CG.SetGangDoorState(gangName, state, actorSrc, reason or 'export')
end)


exports('GetGangUpgrades', function(gangName)
    return CG.GetGangUpgrades and CG.GetGangUpgrades(gangName) or {}
end)

exports('GetGangUpgradeBonuses', function(gangName)
    return CG.GetGangUpgradeBonuses and CG.GetGangUpgradeBonuses(gangName) or {}
end)

exports('GetActiveWarBetween', function(gangA, gangB)
    return CG.GetActiveWarBetween and CG.GetActiveWarBetween(gangA, gangB) or nil
end)


exports('GetDrugSaleMultiplier', function(src)
    if not Config.Modules.drugPriceBonus then return 1.0 end

    local gang = CG.GetPlayerGang(src)
    if not gang then return 1.0 end

    local turfName = CG.FindPlayerTurf(src)
    if not turfName then return 1.0 end

    local turf = CG.Cache.turfs[turfName]
    local turfConfig = Config.Turfs[turfName]
    if not turf or not turfConfig or turf.owner ~= gang.name then return 1.0 end

    local bonus = turfConfig.sellPriceBonus
    if not bonus or not bonus.enabled then return 1.0 end

    return tonumber(bonus.multiplier) or 1.0
end)

exports('ApplyDrugSaleBonus', function(src, price)
    price = tonumber(price) or 0
    local multiplier = exports[GetCurrentResourceName()]:GetDrugSaleMultiplier(src)
    return math.floor(price * multiplier), multiplier
end)


exports('CanUseITDrugs', function(src, action, context)
    return CG.CanUseITDrugs(src, action, context or {})
end)

exports('RegisterITDrugsAction', function(src, action, context)
    return CG.RegisterITDrugsAction(src, action, context or {})
end)

exports('CanUseTraphouse', function(src, houseName, action)
    return CG.CanUseTraphouse(src, houseName, action)
end)


exports('GetGangRelation', function(gangA, gangB)
    return CG.GetGangRelation and CG.GetGangRelation(gangA, gangB) or 'neutral'
end)

exports('AreGangAllies', function(gangA, gangB)
    return CG.AreGangAllies and CG.AreGangAllies(gangA, gangB) or false
end)

exports('AreGangEnemies', function(gangA, gangB)
    return CG.AreGangEnemies and CG.AreGangEnemies(gangA, gangB) or false
end)


exports('CreateGangFromDataSafe', function(src, input)
    if not CG.CreateGangFromData then
        return false, 'gang_creator_not_loaded'
    end

    return CG.CreateGangFromData(src or 0, input or {})
end)
