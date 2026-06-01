CG = CG or {}
CG.Cache = CG.Cache or {
    gangs = {},
    turfs = {},
    captures = {}
}

local function notify(src, title, description, type)
    TriggerClientEvent('ox_lib:notify', src, {
        title = title or 'Gangs',
        description = description or '',
        type = type or 'inform',
        position = Config.Notifications.position
    })
end

function CG.Notify(src, description, type, title)
    notify(src, title or 'Gangs', description, type)
end

function CG.Debug(...)
    if Config.Debug then
        print(('[%s]'):format(GetCurrentResourceName()), ...)
    end
end

function CG.IsAdmin(src)
    if src == 0 then return true end
    return IsPlayerAceAllowed(src, Config.AdminAce)
end

function CG.GetPlayer(src)
    return exports[Config.CoreResource]:GetPlayer(src)
end

function CG.GetPlayerData(src)
    local player = CG.GetPlayer(src)
    return player and player.PlayerData or nil
end

function CG.GetCitizenId(src)
    local data = CG.GetPlayerData(src)
    return data and data.citizenid or nil
end

function CG.GetPlayerGang(src)
    local groups = exports[Config.CoreResource]:GetGroups(src)
    if type(groups) ~= 'table' then return nil end

    for gangName, gangConfig in pairs(Config.Gangs) do
        local grade = groups[gangName]
        if grade ~= nil then
            grade = tonumber(grade) or 0
            return {
                name = gangName,
                label = gangConfig.label,
                grade = grade,
                gradeName = Config.SharedRanks[grade] and Config.SharedRanks[grade].name or 'unknown',
                isBoss = exports[Config.CoreResource]:IsGradeBoss(gangName, grade) == true
            }
        end
    end

    return nil
end

function CG.HasGang(src, gangName)
    local gang = CG.GetPlayerGang(src)
    if not gang then return false end
    if not gangName then return true end
    return gang.name == gangName
end

function CG.GetRank(grade)
    return Config.SharedRanks[tonumber(grade) or 0]
end

function CG.HasPermission(src, permission)
    local gang = CG.GetPlayerGang(src)
    if not gang then return false end

    local rank = CG.GetRank(gang.grade)
    if not rank then return false end
    if rank.isBoss then return true end
    if rank.permissions and rank.permissions.all then return true end

    return rank.permissions and rank.permissions[permission] == true
end

function CG.GetJob(src)
    local data = CG.GetPlayerData(src)
    if not data or not data.job then return nil end

    local grade = 0
    if type(data.job.grade) == 'table' then
        grade = tonumber(data.job.grade.level or data.job.grade.grade) or 0
    else
        grade = tonumber(data.job.grade) or 0
    end

    return {
        name = data.job.name,
        grade = grade,
        onDuty = data.job.onduty == true
    }
end

function CG.IsPolice(src, allowedJobs)
    local job = CG.GetJob(src)
    if not job then return false end

    local jobs = allowedJobs or Config.Police.jobs
    local minGrade = jobs[job.name]
    if minGrade == nil then return false end

    return job.grade >= minGrade
end


function CG.GetOnlineGangMembers(gangName)
    local players = exports[Config.CoreResource]:GetQBPlayers()
    local members = {}

    for src, player in pairs(players or {}) do
        local groups = exports[Config.CoreResource]:GetGroups(src)
        if type(groups) == 'table' and groups[gangName] ~= nil then
            local grade = tonumber(groups[gangName]) or 0
            local data = player.PlayerData or {}
            local charinfo = data.charinfo or {}
            local first = charinfo.firstname or ''
            local last = charinfo.lastname or ''
            local fullName = (first .. ' ' .. last):gsub('^%s+', ''):gsub('%s+$', '')
            if fullName == '' then fullName = GetPlayerName(src) or ('ID ' .. src) end

            members[#members + 1] = {
                source = tonumber(src),
                citizenid = data.citizenid,
                name = fullName,
                grade = grade,
                gradeLabel = Config.SharedRanks[grade] and Config.SharedRanks[grade].label or tostring(grade),
                isBoss = exports[Config.CoreResource]:IsGradeBoss(gangName, grade) == true
            }
        end
    end

    table.sort(members, function(a, b)
        if a.grade == b.grade then
            return a.name < b.name
        end
        return a.grade > b.grade
    end)

    return members
end

function CG.GetOnlineGangCount(gangName)
    local players = exports[Config.CoreResource]:GetQBPlayers()
    local count = 0

    for src in pairs(players or {}) do
        local groups = exports[Config.CoreResource]:GetGroups(src)
        if type(groups) == 'table' and groups[gangName] ~= nil then
            count = count + 1
        end
    end

    return count
end

function CG.Distance(src, coords)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return 999999.0 end

    local pcoords = GetEntityCoords(ped)
    return #(pcoords - coords)
end

function CG.GiveDirtyMoney(src, amount, reason)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false, 'invalid_amount' end

    if Config.Economy.mode == 'item' then
        local ok, response = exports[Config.InventoryResource]:AddItem(src, Config.Economy.item, amount)
        return ok == true, response
    end

    local ok = exports[Config.CoreResource]:AddMoney(src, Config.Economy.moneyType, amount, reason or 'gang_dirty_payout')
    if ok == true then
        return true
    end

    if Config.Economy.fallbackToItem then
        local itemOk, response = exports[Config.InventoryResource]:AddItem(src, Config.Economy.item, amount)
        return itemOk == true, response
    end

    return false, 'qbx_money_failed'
end

function CG.Log(gangName, action, message, actor)
    if not gangName then return end

    MySQL.insert.await(
        'INSERT INTO creally_gang_logs (gang, actor_citizenid, action, message) VALUES (?, ?, ?, ?)',
        { gangName, actor, action, message }
    )
end

function CG.AddGangBalance(gangName, amount, reason)
    amount = tonumber(amount) or 0
    if amount == 0 or not gangName then return false end

    MySQL.update.await(
        'UPDATE creally_gang_data SET balance = GREATEST(balance + ?, 0) WHERE name = ?',
        { amount, gangName }
    )

    CG.Cache.gangs[gangName] = CG.Cache.gangs[gangName] or {}
    CG.Cache.gangs[gangName].balance = math.max((CG.Cache.gangs[gangName].balance or 0) + amount, 0)

    CG.Log(gangName, reason or 'balance', ('Gang balance changed by %s.'):format(amount), nil)
    return true
end


function CG.SetPlayerGang(target, gangName, grade)
    target = tonumber(target)
    grade = tonumber(grade) or 0

    if not target then
        return false, 'Invalid player ID.'
    end

    local player = exports[Config.CoreResource]:GetPlayer(target)
    if not player then
        return false, ('Player ID %s is not online.'):format(target)
    end

    if gangName ~= 'none' and not Config.Gangs[gangName] then
        return false, ('Invalid gang: %s'):format(tostring(gangName))
    end

    if gangName ~= 'none' and not Config.SharedRanks[grade] then
        return false, ('Invalid gang grade: %s'):format(tostring(grade))
    end

    if player.Functions and player.Functions.SetGang then
        local success, errorResult = player.Functions.SetGang(gangName, grade)
        if success then
            return true
        end

        if type(errorResult) == 'table' then
            return false, json.encode(errorResult)
        end

        return false, tostring(errorResult or 'QBX SetGang failed.')
    end

    local ok, success, errorResult = pcall(function()
        return exports[Config.CoreResource]:SetGang(target, gangName, grade)
    end)

    if not ok then
        return false, tostring(success)
    end

    if success == true or success == nil then
        return true
    end

    if type(errorResult) == 'table' then
        return false, json.encode(errorResult)
    end

    return false, tostring(errorResult or 'QBX SetGang failed.')
end



function CG.RemoveDirtyMoney(src, amount, reason)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false, 'invalid_amount' end

    if Config.Economy.mode == 'item' then
        local count = exports[Config.InventoryResource]:Search(src, 'count', Config.Economy.item) or 0
        if count < amount then return false, 'not_enough_dirty_money' end
        local ok, response = exports[Config.InventoryResource]:RemoveItem(src, Config.Economy.item, amount)
        return ok == true, response
    end

    local player = CG.GetPlayer(src)
    if player and player.Functions and player.Functions.RemoveMoney then
        local ok, result = pcall(function()
            return player.Functions.RemoveMoney(Config.Economy.moneyType, amount, reason or 'gang_dirty_purchase')
        end)

        if ok and result ~= false then
            return true
        end
    end

    local exportOk, exportResult = pcall(function()
        return exports[Config.CoreResource]:RemoveMoney(src, Config.Economy.moneyType, amount, reason or 'gang_dirty_purchase')
    end)

    if exportOk and exportResult == true then
        return true
    end

    if Config.Economy.fallbackToItem then
        local count = exports[Config.InventoryResource]:Search(src, 'count', Config.Economy.item) or 0
        if count < amount then return false, 'not_enough_dirty_money' end
        local ok, response = exports[Config.InventoryResource]:RemoveItem(src, Config.Economy.item, amount)
        return ok == true, response
    end

    return false, 'remove_dirty_money_failed'
end

function CG.GetGangBalance(gangName)
    local gang = CG.Cache.gangs[gangName]
    return gang and tonumber(gang.balance) or 0
end

function CG.TryRemoveGangBalance(gangName, amount, reason, actorCitizenId)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false, 'invalid_amount' end

    local cached = CG.Cache.gangs[gangName]
    if not cached or (tonumber(cached.balance) or 0) < amount then
        return false, 'not_enough_gang_balance'
    end

    local updated = MySQL.update.await(
        'UPDATE creally_gang_data SET balance = balance - ? WHERE name = ? AND balance >= ?',
        { amount, gangName, amount }
    )

    if updated < 1 then
        return false, 'db_update_failed'
    end

    cached.balance = (tonumber(cached.balance) or 0) - amount
    CG.Log(gangName, reason or 'gang_balance_spend', ('Gang balance spent: %s.'):format(amount), actorCitizenId)

    return true
end

function CG.SafePlayerName(src)
    return GetPlayerName(src) or ('ID ' .. tostring(src))
end


function CG.GetTurfRespectConfig(turfName)
    local turfConfig = Config.Turfs[turfName]
    if not turfConfig then return nil end
    return turfConfig.respect or turfConfig.influence or {
        max = 100,
        defaultOwnerValue = 75,
        drugSaleGain = 1,
        killGain = 2,
        deathLoss = 2,
        tagGain = 5
    }
end

function CG.GetTurfProtectionConfig(turfName)
    local turfConfig = Config.Turfs[turfName]
    if not turfConfig then return nil end
    return turfConfig.protectionMoney or turfConfig.passiveIncome
end

function CG.RequireGangGrade(src, gangName, minGrade)
    local gang = CG.GetPlayerGang(src)
    if not gang then return false, 'You are not in a gang.' end
    if gangName and gang.name ~= gangName then return false, 'You are not in this gang.' end
    if gang.grade < (minGrade or 0) then return false, 'Your rank cannot do this.' end
    return true, gang
end
