CG = CG or {}

local function cfg()
    return Config.OfflineMembers or {}
end

local function decodeJson(value, fallback)
    if type(value) ~= 'string' or value == '' then return fallback end
    local ok, decoded = pcall(json.decode, value)
    if ok and decoded ~= nil then return decoded end
    return fallback
end

local function safeIdentifier(name, fallback)
    name = tostring(name or fallback or '')
    if not name:match('^[%w_]+$') then
        return fallback
    end
    return name
end

local function qi(identifier)
    return ('`%s`'):format(safeIdentifier(identifier, identifier))
end

local function getSchema()
    local settings = cfg()

    return {
        playerGroupsTable = safeIdentifier(settings.playerGroupsTable, 'player_groups'),
        playersTable = safeIdentifier(settings.playersTable, 'players'),
        citizenIdColumn = safeIdentifier(settings.citizenIdColumn, 'citizenid'),
        groupColumn = safeIdentifier(settings.groupColumn, 'group'),
        typeColumn = settings.typeColumn and safeIdentifier(settings.typeColumn, 'type') or nil,
        gradeColumn = safeIdentifier(settings.gradeColumn, 'grade'),
        playersCitizenIdColumn = safeIdentifier(settings.playersCitizenIdColumn, 'citizenid'),
        charInfoColumn = safeIdentifier(settings.charInfoColumn, 'charinfo'),
        groupType = settings.groupType
    }
end

local function makeNameFromCharInfo(charinfo, citizenid)
    charinfo = charinfo or {}
    local first = charinfo.firstname or charinfo.firstName or ''
    local last = charinfo.lastname or charinfo.lastName or ''
    local fullName = (first .. ' ' .. last):gsub('^%s+', ''):gsub('%s+$', '')

    if fullName == '' then
        fullName = citizenid or 'Unknown'
    end

    return fullName
end

local function getOnlineByCitizenId(gangName)
    local online = {}
    local members = CG.GetOnlineGangMembers(gangName) or {}

    for _, member in ipairs(members) do
        if member.citizenid then
            online[member.citizenid] = member
        end
    end

    return online
end

local function normalizeRosterRow(row, onlineMap)
    local citizenid = row.citizenid
    local grade = tonumber(row.grade) or 0
    local charinfo = decodeJson(row.charinfo, {})
    local online = onlineMap[citizenid]
    local actualGrade = online and online.grade or grade

    return {
        citizenid = citizenid,
        name = online and online.name or makeNameFromCharInfo(charinfo, citizenid),
        grade = actualGrade,
        gradeLabel = Config.SharedRanks[actualGrade] and Config.SharedRanks[actualGrade].label or tostring(actualGrade),
        source = online and online.source or nil,
        online = online ~= nil,
        isBoss = online and online.isBoss or (Config.SharedRanks[grade] and Config.SharedRanks[grade].isBoss == true)
    }
end

local function buildWhere(schema)
    local clauses = { ('pg.%s = ?'):format(qi(schema.groupColumn)) }
    local params = {}

    if schema.typeColumn and schema.groupType then
        clauses[#clauses + 1] = ('pg.%s = ?'):format(qi(schema.typeColumn))
    end

    return table.concat(clauses, ' AND ')
end

local function printRosterError(context, query, params, err)
    print(('^1[creally_gangs] Offline roster %s failed.^7'):format(context or 'query'))
    print(('^3[creally_gangs] Query:^7 %s'):format(query or 'nil'))
    print(('^3[creally_gangs] Params:^7 %s'):format(json.encode(params or {})))
    print(('^1[creally_gangs] Error:^7 %s'):format(err or 'unknown'))
    print('^3[creally_gangs] Run /cg_rosterschema in-game and send the server-console output if this continues.^7')
end

function CG.GetGangRoster(gangName)
    if not Config.Modules.offlineMembers or not cfg().enabled then
        return {}, nil
    end

    if not Config.Gangs[gangName] then
        return {}, 'Invalid gang.'
    end

    local schema = getSchema()
    local limit = tonumber(cfg().maxRosterResults) or 100
    local onlineMap = getOnlineByCitizenId(gangName)

    local where = buildWhere(schema)
    local params = { gangName }
    if schema.typeColumn and schema.groupType then
        params[#params + 1] = schema.groupType
    end
    params[#params + 1] = limit

    local query = ([[
        SELECT pg.%s AS citizenid, pg.%s AS grade, p.%s AS charinfo
        FROM %s pg
        LEFT JOIN %s p ON p.%s = pg.%s
        WHERE %s
        ORDER BY pg.%s DESC, pg.%s ASC
        LIMIT ?
    ]]):format(
        qi(schema.citizenIdColumn),
        qi(schema.gradeColumn),
        qi(schema.charInfoColumn),
        qi(schema.playerGroupsTable),
        qi(schema.playersTable),
        qi(schema.playersCitizenIdColumn),
        qi(schema.citizenIdColumn),
        where,
        qi(schema.gradeColumn),
        qi(schema.citizenIdColumn)
    )

    local ok, rows = pcall(function()
        return MySQL.query.await(query, params)
    end)

    if not ok then
        printRosterError('list', query, params, rows)
        return {}, 'Roster query failed. Full SQL error was printed to your server console.'
    end

    local roster = {}
    local seen = {}

    for _, row in ipairs(rows or {}) do
        if row.citizenid then
            roster[#roster + 1] = normalizeRosterRow(row, onlineMap)
            seen[row.citizenid] = true
        end
    end

    for citizenid, member in pairs(onlineMap) do
        if not seen[citizenid] then
            roster[#roster + 1] = {
                citizenid = citizenid,
                name = member.name,
                grade = member.grade,
                gradeLabel = member.gradeLabel,
                source = member.source,
                online = true,
                isBoss = member.isBoss
            }
        end
    end

    table.sort(roster, function(a, b)
        if a.grade == b.grade then
            if a.online ~= b.online then return a.online end
            return tostring(a.name) < tostring(b.name)
        end
        return a.grade > b.grade
    end)

    return roster, nil
end

function CG.GetGangMemberRecord(gangName, citizenid)
    if not citizenid or citizenid == '' then
        return nil, 'Invalid citizenid.'
    end

    local onlineMap = getOnlineByCitizenId(gangName)
    if onlineMap[citizenid] then
        return onlineMap[citizenid], nil
    end

    local schema = getSchema()
    local where = buildWhere(schema) .. (' AND pg.%s = ?'):format(qi(schema.citizenIdColumn))
    local params = { gangName }
    if schema.typeColumn and schema.groupType then
        params[#params + 1] = schema.groupType
    end
    params[#params + 1] = citizenid

    local query = ([[
        SELECT pg.%s AS citizenid, pg.%s AS grade, p.%s AS charinfo
        FROM %s pg
        LEFT JOIN %s p ON p.%s = pg.%s
        WHERE %s
        LIMIT 1
    ]]):format(
        qi(schema.citizenIdColumn),
        qi(schema.gradeColumn),
        qi(schema.charInfoColumn),
        qi(schema.playerGroupsTable),
        qi(schema.playersTable),
        qi(schema.playersCitizenIdColumn),
        qi(schema.citizenIdColumn),
        where
    )

    local ok, rows = pcall(function()
        return MySQL.query.await(query, params)
    end)

    if not ok then
        printRosterError('member lookup', query, params, rows)
        return nil, 'Member query failed. Full SQL error was printed to your server console.'
    end

    local row = rows and rows[1]
    if not row then
        return nil, 'That citizen is not in this gang.'
    end

    return normalizeRosterRow(row, onlineMap), nil
end

function CG.SetOfflineGangGrade(citizenid, gangName, grade)
    grade = tonumber(grade)
    if not citizenid or citizenid == '' then return false, 'Invalid citizenid.' end
    if not Config.Gangs[gangName] then return false, 'Invalid gang.' end
    if grade == nil or not Config.SharedRanks[grade] then return false, 'Invalid rank.' end

    local schema = getSchema()
    local clauses = {
        ('%s = ?'):format(qi(schema.citizenIdColumn)),
        ('%s = ?'):format(qi(schema.groupColumn))
    }
    local params = { grade, citizenid, gangName }

    if schema.typeColumn and schema.groupType then
        clauses[#clauses + 1] = ('%s = ?'):format(qi(schema.typeColumn))
        params[#params + 1] = schema.groupType
    end

    local query = ([[
        UPDATE %s
        SET %s = ?
        WHERE %s
    ]]):format(qi(schema.playerGroupsTable), qi(schema.gradeColumn), table.concat(clauses, ' AND '))

    local ok, affected = pcall(function()
        return MySQL.update.await(query, params)
    end)

    if not ok then
        printRosterError('offline rank update', query, params, affected)
        return false, 'Offline rank update failed. Full SQL error was printed to server console.'
    end
    if (tonumber(affected) or 0) < 1 then return false, 'No offline member row was updated.' end

    return true
end

function CG.RemoveOfflineGangMember(citizenid, gangName)
    if not citizenid or citizenid == '' then return false, 'Invalid citizenid.' end
    if not Config.Gangs[gangName] then return false, 'Invalid gang.' end

    local schema = getSchema()
    local clauses = {
        ('%s = ?'):format(qi(schema.citizenIdColumn)),
        ('%s = ?'):format(qi(schema.groupColumn))
    }
    local params = { citizenid, gangName }

    if schema.typeColumn and schema.groupType then
        clauses[#clauses + 1] = ('%s = ?'):format(qi(schema.typeColumn))
        params[#params + 1] = schema.groupType
    end

    local query = ([[
        DELETE FROM %s
        WHERE %s
    ]]):format(qi(schema.playerGroupsTable), table.concat(clauses, ' AND '))

    local ok, affected = pcall(function()
        return MySQL.update.await(query, params)
    end)

    if not ok then
        printRosterError('offline kick', query, params, affected)
        return false, 'Offline kick failed. Full SQL error was printed to server console.'
    end
    if (tonumber(affected) or 0) < 1 then return false, 'No offline member row was removed.' end

    return true
end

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

local function maxSharedGrade()
    local max = 0
    for grade in pairs(Config.SharedRanks) do
        grade = tonumber(grade)
        if grade and grade > max then max = grade end
    end
    return max
end

lib.callback.register('creally_gangs:server:getGangRoster', function(src, gangName)
    local ok, gangOrReason = bossAccess(src, gangName)
    if not ok then return nil, gangOrReason end

    local roster, err = CG.GetGangRoster(gangName)
    if err then return nil, err end

    return {
        gangName = gangName,
        gangLabel = Config.Gangs[gangName].label,
        actorCitizenId = CG.GetCitizenId(src),
        actorGrade = gangOrReason.grade,
        maxGrade = maxSharedGrade(),
        members = roster
    }
end)

RegisterNetEvent('creally_gangs:server:setOfflineMemberGrade', function(gangName, citizenid, newGrade)
    local src = source
    newGrade = tonumber(newGrade)

    local ok, actorGang = bossAccess(src, gangName)
    if not ok then
        CG.Notify(src, actorGang, 'error')
        return
    end

    if not citizenid or citizenid == '' then
        CG.Notify(src, 'Invalid member.', 'error')
        return
    end

    if citizenid == CG.GetCitizenId(src) then
        CG.Notify(src, 'You cannot change your own rank.', 'error')
        return
    end

    if newGrade == nil or not Config.SharedRanks[newGrade] then
        CG.Notify(src, 'Invalid rank.', 'error')
        return
    end

    local target, targetErr = CG.GetGangMemberRecord(gangName, citizenid)
    if not target then
        CG.Notify(src, targetErr or 'Member not found.', 'error')
        return
    end

    if target.grade >= actorGang.grade then
        CG.Notify(src, 'You cannot manage someone with an equal or higher rank.', 'error')
        return
    end

    if newGrade >= actorGang.grade and not cfg().allowPromoteToEqualGrade then
        CG.Notify(src, 'You cannot assign an equal or higher rank than your own.', 'error')
        return
    end

    local setOk, setReason
    if target.online and target.source then
        setOk, setReason = CG.SetPlayerGang(target.source, gangName, newGrade)
        if setOk then
            CG.Notify(target.source, ('Your %s rank is now %s.'):format(Config.Gangs[gangName].label, Config.SharedRanks[newGrade].label), 'inform')
        end
    else
        setOk, setReason = CG.SetOfflineGangGrade(citizenid, gangName, newGrade)
    end

    if not setOk then
        CG.Notify(src, setReason or 'Failed to update member rank.', 'error')
        return
    end

    CG.Log(gangName, 'member_grade', ('Set %s (%s) to grade %s.'):format(target.name or citizenid, citizenid, newGrade), CG.GetCitizenId(src))
    CG.Notify(src, ('Set %s to %s.'):format(target.name or citizenid, Config.SharedRanks[newGrade].label), 'success')
end)

RegisterNetEvent('creally_gangs:server:kickOfflineMember', function(gangName, citizenid)
    local src = source

    local ok, actorGang = bossAccess(src, gangName)
    if not ok then
        CG.Notify(src, actorGang, 'error')
        return
    end

    if not citizenid or citizenid == '' then
        CG.Notify(src, 'Invalid member.', 'error')
        return
    end

    if citizenid == CG.GetCitizenId(src) then
        CG.Notify(src, 'You cannot kick yourself.', 'error')
        return
    end

    local target, targetErr = CG.GetGangMemberRecord(gangName, citizenid)
    if not target then
        CG.Notify(src, targetErr or 'Member not found.', 'error')
        return
    end

    if target.grade >= actorGang.grade then
        CG.Notify(src, 'You cannot kick someone with an equal or higher rank.', 'error')
        return
    end

    local setOk, setReason
    if target.online and target.source then
        setOk, setReason = CG.SetPlayerGang(target.source, 'none', 0)
        if setOk then
            CG.Notify(target.source, ('You were removed from %s.'):format(Config.Gangs[gangName].label), 'inform')
        end
    else
        setOk, setReason = CG.RemoveOfflineGangMember(citizenid, gangName)
    end

    if not setOk then
        CG.Notify(src, setReason or 'Failed to kick member.', 'error')
        return
    end

    CG.Log(gangName, 'member_kick', ('Kicked %s (%s).'):format(target.name or citizenid, citizenid), CG.GetCitizenId(src))
    CG.Notify(src, ('Kicked %s from %s.'):format(target.name or citizenid, Config.Gangs[gangName].label), 'success')
end)

RegisterCommand('cg_rosterschema', function(src)
    if src ~= 0 and not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    local schema = getSchema()
    print('^2[creally_gangs] ===== Offline roster schema debug =====^7')
    print(('[creally_gangs] Config: %s'):format(json.encode(schema)))

    local function printColumns(tableName)
        local query = ('SHOW COLUMNS FROM %s'):format(qi(tableName))
        local ok, rows = pcall(function()
            return MySQL.query.await(query, {})
        end)

        if not ok then
            print(('^1[creally_gangs] Could not inspect %s: %s^7'):format(tableName, rows))
            return
        end

        print(('^3[creally_gangs] Columns for %s:^7'):format(tableName))
        for _, row in ipairs(rows or {}) do
            print(('[creally_gangs] - %s %s'):format(row.Field or row.field or 'unknown', row.Type or row.type or ''))
        end
    end

    printColumns(schema.playerGroupsTable)
    printColumns(schema.playersTable)
    print('^2[creally_gangs] =======================================^7')

    if src ~= 0 then
        CG.Notify(src, 'Roster schema printed to server console.', 'success')
    end
end, false)
