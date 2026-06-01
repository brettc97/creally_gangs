CG = CG or {}
CG.RaidDispatchCooldowns = CG.RaidDispatchCooldowns or {}

local function policeCount()
    local players = exports[Config.CoreResource]:GetQBPlayers()
    local count = 0

    for src in pairs(players or {}) do
        if CG.IsPolice(src) then
            count = count + 1
        end
    end

    return count
end

function CG.CanStartPolishedRaid(src, gangName)
    if not Config.Modules.policeRaidPolish or not Config.RaidPolish.enabled then
        return true
    end

    if policeCount() < (Config.RaidPolish.minPoliceOnline or 0) then
        return false, 'Not enough police are online for a raid.'
    end

    if Config.RaidPolish.requireItem then
        local count = exports[Config.InventoryResource]:Search(src, 'count', Config.RaidPolish.item) or 0
        if count < 1 then
            return false, ('You need %s to raid this stash.'):format(Config.RaidPolish.item)
        end

        if Config.RaidPolish.removeItem then
            exports[Config.InventoryResource]:RemoveItem(src, Config.RaidPolish.item, 1)
        end
    end

    return true
end

function CG.GetRaidDuration(gangName)
    local gangConfig = Config.Gangs[gangName]
    local stashBase = gangConfig and gangConfig.stash and gangConfig.stash.policeRaid and gangConfig.stash.policeRaid.progressSeconds or Config.RaidPolish.raidProgressSeconds or 30
    local bonus = 0

    if CG.GetGangUpgradeBonuses then
        bonus = CG.GetGangUpgradeBonuses(gangName).raidSecondsIncrease or 0
    end

    return math.max(Config.RaidPolish.raidProgressSeconds or 30, stashBase + bonus)
end

function CG.DispatchRaidPolished(src, gangName)
    if not Config.Modules.policeRaidPolish or not Config.RaidPolish.enabled then
        if CG.DispatchStashRaid then CG.DispatchStashRaid(src, gangName) end
        return
    end

    local now = os.time()
    local last = CG.RaidDispatchCooldowns[gangName] or 0
    local cooldown = Config.RaidPolish.dispatchCooldownSeconds or 300

    if now - last < cooldown then
        return
    end

    CG.RaidDispatchCooldowns[gangName] = now

    if CG.DispatchStashRaid then
        CG.DispatchStashRaid(src, gangName)
    end
end

function CG.HandleRaidDoors(gangName)
    if not Config.Modules.policeRaidPolish or not Config.RaidPolish.enabled then return end
    if not Config.RaidPolish.unlockDoorsOnRaid then return end
    if not CG.SetGangDoorState then return end

    CG.SetGangDoorState(gangName, 0, nil, 'police_raid_unlock')

    local relock = tonumber(Config.RaidPolish.relockDoorsAfterSeconds) or 0
    if relock > 0 then
        SetTimeout(relock * 1000, function()
            CG.SetGangDoorState(gangName, 1, nil, 'police_raid_relock')
        end)
    end
end
