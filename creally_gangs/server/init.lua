CG = CG or {}

local function upsertQbxGangs()
    for gangName, data in pairs(Config.Gangs) do
        exports[Config.CoreResource]:UpsertGangData(gangName, {
            label = data.label
        })

        for grade, rank in pairs(Config.SharedRanks) do
            exports[Config.CoreResource]:UpsertGangGrade(gangName, grade, {
                name = rank.name,
                isboss = rank.isBoss == true,
                bankAuth = rank.bankAuth == true
            })
        end
    end
end

local function seedDatabase()
    for gangName, data in pairs(Config.Gangs) do
        MySQL.insert.await([[
            INSERT INTO creally_gang_data (name, label, color)
            VALUES (?, ?, ?)
            ON DUPLICATE KEY UPDATE label = VALUES(label), color = VALUES(color)
        ]], { gangName, data.label, data.color })
    end

    for turfName, data in pairs(Config.Turfs) do
        local influence = {}

        if data.owner then
            influence[data.owner] = data.influence.defaultOwnerValue or 75
        end

        MySQL.insert.await([[
            INSERT INTO creally_turfs (name, label, owner_gang, influence, last_payout)
            VALUES (?, ?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE label = VALUES(label)
        ]], {
            turfName,
            data.label,
            data.owner,
            json.encode(influence),
            os.time()
        })
    end
end

local function loadCache()

    if Config.Modules.upgrades and CG.LoadGangUpgrades then
        CG.LoadGangUpgrades()
    end

    if Config.Modules.relations and CG.LoadGangRelations then
        CG.LoadGangRelations()
    end

    if Config.Modules.wars and CG.LoadActiveWars then
        CG.LoadActiveWars()
    end

    CG.Cache.gangs = {}
    CG.Cache.turfs = {}

    local gangs = MySQL.query.await('SELECT * FROM creally_gang_data', {})
    for _, row in ipairs(gangs or {}) do
        CG.Cache.gangs[row.name] = {
            name = row.name,
            label = row.label,
            color = row.color,
            rep = tonumber(row.rep) or 0,
            balance = tonumber(row.balance) or 0
        }
    end

    local turfs = MySQL.query.await('SELECT * FROM creally_turfs', {})
    for _, row in ipairs(turfs or {}) do
        local ok, influence = pcall(json.decode, row.influence or '{}')
        if not ok or type(influence) ~= 'table' then influence = {} end

        CG.Cache.turfs[row.name] = {
            name = row.name,
            label = row.label,
            owner = row.owner_gang,
            influence = influence,
            lastPayout = tonumber(row.last_payout) or os.time(),
            lastCapture = tonumber(row.last_capture) or 0
        }
    end
end

function CG.Init()
    if Config.Modules.gangCreator and CG.LoadCreatedGangs then
        CG.LoadCreatedGangs()
    end

    upsertQbxGangs()
    seedDatabase()
    loadCache()

    if Config.Modules.upgrades and CG.LoadGangUpgrades then
        CG.LoadGangUpgrades()
    end

    if Config.Modules.wars and CG.LoadActiveWars then
        CG.LoadActiveWars()
    end

    if Config.Modules.relations and CG.LoadGangRelations then
        CG.LoadGangRelations()
    end

    if Config.Modules.stashes then
        CG.RegisterStashes()
    end

    if Config.Modules.stashLogs then
        CG.RegisterStashLogs()
    end

    if Config.Modules.passiveIncome then
        CG.StartPassiveIncomeLoop()
    end

    if Config.Modules.protectionMoney then
        CG.StartProtectionMoneyLoop()
    end

    if Config.Modules.wars and CG.StartWarLoop then
        CG.StartWarLoop()
    end

    if Config.Modules.doorlocks and CG.LockGangDoorsOnStart then
        CG.LockGangDoorsOnStart()
    end

    CG.Debug('Initialized.')
end

MySQL.ready(function()
    CG.Init()
end)

AddEventHandler('onServerResourceStart', function(resourceName)
    if resourceName == Config.InventoryResource and Config.Modules.stashes then
        CG.RegisterStashes()
    end

    if resourceName == Config.InventoryResource and Config.Modules.stashLogs then
        CG.RegisterStashLogs()
    end
end)
