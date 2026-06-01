CG = CG or {}

function CG.RegisterStashes()
    for gangName, gang in pairs(Config.Gangs) do
        if gang.stash and gang.stash.enabled then
            local slots = gang.stash.slots
            local weight = gang.stash.weight

            if CG.GetGangUpgradeBonuses then
                local bonuses = CG.GetGangUpgradeBonuses(gangName)
                slots = slots + (bonuses.stashSlots or 0)
                weight = weight + (bonuses.stashWeight or 0)
            end

            exports[Config.InventoryResource]:RegisterStash(
                gang.stash.id,
                gang.stash.label,
                slots,
                weight,
                false,
                nil,
                gang.stash.coords
            )

            CG.Debug(('Registered stash %s for %s | slots=%s weight=%s'):format(gang.stash.id, gangName, slots, weight))
        end
    end
end

local function canOpenGangStash(src, gangName)
    local gangConfig = Config.Gangs[gangName]
    if not gangConfig or not gangConfig.stash then return false, 'Invalid gang stash.' end

    if CG.Distance(src, gangConfig.stash.coords) > 5.0 then
        return false, 'You are too far away from the stash.'
    end

    local gang = CG.GetPlayerGang(src)
    if not gang or gang.name ~= gangName then
        return false, 'You are not in this gang.'
    end

    if gang.grade < (gangConfig.stash.minGrade or 0) then
        return false, 'Your rank cannot access this stash.'
    end

    if not CG.HasPermission(src, 'stash') then
        return false, 'Your rank cannot access this stash.'
    end

    return true
end

local function canRaidStash(src, gangName)
    if not Config.Modules.policeRaids then return false, 'Police raids are disabled.' end

    local gangConfig = Config.Gangs[gangName]
    if not gangConfig or not gangConfig.stash or not gangConfig.stash.policeRaid.enabled then
        return false, 'This stash cannot be raided.'
    end

    if CG.Distance(src, gangConfig.stash.coords) > 5.0 then
        return false, 'You are too far away from the stash.'
    end

    if not CG.IsPolice(src, gangConfig.stash.policeRaid.jobs) then
        return false, 'You are not authorized to raid this stash.'
    end

    return true
end

RegisterNetEvent('creally_gangs:server:openGangStash', function(gangName)
    local src = source
    local ok, reason = canOpenGangStash(src, gangName)
    if not ok then
        CG.Notify(src, reason, 'error')
        return
    end

    local stash = Config.Gangs[gangName].stash
    TriggerClientEvent('ox_inventory:openInventory', src, 'stash', { id = stash.id })
    CG.Log(gangName, 'stash_open', 'Opened gang stash.', CG.GetCitizenId(src))
end)

RegisterNetEvent('creally_gangs:server:requestRaidGangStash', function(gangName)
    local src = source
    local ok, reason = canRaidStash(src, gangName)
    if not ok then
        CG.Notify(src, reason, 'error')
        return
    end

    if CG.CanStartPolishedRaid then
        local polishedOk, polishedReason = CG.CanStartPolishedRaid(src, gangName)
        if not polishedOk then
            CG.Notify(src, polishedReason, 'error')
            return
        end
    end

    if CG.DispatchRaidPolished then
        CG.DispatchRaidPolished(src, gangName)
    elseif CG.DispatchStashRaid then
        CG.DispatchStashRaid(src, gangName)
    end

    local duration = Config.Gangs[gangName].stash.policeRaid.progressSeconds or 30
    if CG.GetRaidDuration then
        duration = CG.GetRaidDuration(gangName)
    end

    TriggerClientEvent('creally_gangs:client:startRaidProgress', src, gangName, duration)
end)

RegisterNetEvent('creally_gangs:server:finishRaidGangStash', function(gangName, success)
    local src = source
    local ok, reason = canRaidStash(src, gangName)
    if not ok then
        CG.Notify(src, reason, 'error')
        return
    end

    if not success then
        CG.Notify(src, 'Raid cancelled.', 'error')
        return
    end

    if CG.HandleRaidDoors then
        CG.HandleRaidDoors(gangName)
    end

    local stash = Config.Gangs[gangName].stash
    TriggerClientEvent('ox_inventory:openInventory', src, 'stash', { id = stash.id })
    CG.Log(gangName, 'stash_raid', 'Police opened gang stash for raid.', CG.GetCitizenId(src))
end)
