CG = CG or {}

local function formatMoney(amount)
    amount = tonumber(amount) or 0
    return tostring(math.floor(amount))
end

local function balanceAccess(src, gangName)
    local gang = CG.GetPlayerGang(src)

    if not gang then
        return false, 'You are not in a gang.'
    end

    if gangName and gang.name ~= gangName then
        return false, 'You are not in this gang.'
    end

    if not Config.Gangs[gang.name] then
        return false, 'Your gang is not configured.'
    end

    return true, gang, Config.Gangs[gang.name]
end

local function bossBalanceAccess(src, gangName)
    local ok, gang, gangConfig = balanceAccess(src, gangName)
    if not ok then return false, gang end

    local minGrade = (gangConfig.bossMenu and gangConfig.bossMenu.minGrade) or gangConfig.bossGrade or 4
    if gang.grade < minGrade then
        return false, 'You are not allowed to withdraw from the gang balance.'
    end

    return true, gang, gangConfig
end

function CG.GetDirtyMoneyAmount(src)
    if Config.Economy.mode == 'item' then
        return exports[Config.InventoryResource]:Search(src, 'count', Config.Economy.item) or 0
    end

    local data = CG.GetPlayerData(src)
    local money = data and data.money

    if type(money) == 'table' then
        return tonumber(money[Config.Economy.moneyType]) or 0
    end

    if Config.Economy.fallbackToItem then
        return exports[Config.InventoryResource]:Search(src, 'count', Config.Economy.item) or 0
    end

    return 0
end

local function getBalanceData(src, gangName)
    local ok, gang, gangConfig = balanceAccess(src, gangName)
    if not ok then return nil, gang end

    local bossMinGrade = (gangConfig.bossMenu and gangConfig.bossMenu.minGrade) or gangConfig.bossGrade or 4

    return {
        gang = gang,
        gangLabel = gangConfig.label or gang.name,
        balance = CG.GetGangBalance(gang.name),
        playerDirty = CG.GetDirtyMoneyAmount(src),
        canDeposit = true,
        canWithdraw = gang.grade >= bossMinGrade,
        bossMinGrade = bossMinGrade,
        economyMode = Config.Economy.mode,
        moneyType = Config.Economy.moneyType,
        item = Config.Economy.item
    }
end

local function depositDirtyMoney(src, gangName, amount)
    amount = math.floor(tonumber(amount) or 0)

    if amount <= 0 then
        return false, 'Invalid amount.'
    end

    local ok, gang = balanceAccess(src, gangName)
    if not ok then return false, gang end

    local removed, reason = CG.RemoveDirtyMoney(src, amount, 'gang_balance_deposit')
    if not removed then
        return false, ('You do not have enough dirty money.'):format(reason or '')
    end

    local added = CG.AddGangBalance(gang.name, amount, 'deposit_dirty_money')
    if not added then
        CG.GiveDirtyMoney(src, amount, 'gang_balance_deposit_refund')
        return false, 'Could not deposit into gang balance. Your money was refunded.'
    end

    CG.Log(gang.name, 'deposit', ('Deposited %s dirty money into gang balance.'):format(formatMoney(amount)), CG.GetCitizenId(src))

    return true, ('Deposited $%s dirty money into gang balance.'):format(formatMoney(amount)), CG.GetGangBalance(gang.name)
end

function CG.WithdrawGangBalance(src, gangName, amount)
    amount = math.floor(tonumber(amount) or 0)

    if amount <= 0 then
        return false, 'Invalid amount.'
    end

    local ok, gang = bossBalanceAccess(src, gangName)
    if not ok then return false, gang end

    local cached = CG.Cache.gangs[gang.name]
    if not cached or (tonumber(cached.balance) or 0) < amount then
        return false, 'The gang does not have enough dirty money.'
    end

    local updated = MySQL.update.await(
        'UPDATE creally_gang_data SET balance = balance - ? WHERE name = ? AND balance >= ?',
        { amount, gang.name, amount }
    )

    if updated < 1 then
        return false, 'Withdrawal failed.'
    end

    cached.balance = (tonumber(cached.balance) or 0) - amount

    local moneyOk, reason = CG.GiveDirtyMoney(src, amount, 'gang_balance_withdraw')
    if not moneyOk then
        MySQL.update.await('UPDATE creally_gang_data SET balance = balance + ? WHERE name = ?', { amount, gang.name })
        cached.balance = cached.balance + amount
        return false, ('Money adapter failed: %s'):format(reason or 'unknown')
    end

    CG.Log(gang.name, 'withdraw', ('Withdrew %s dirty money.'):format(formatMoney(amount)), CG.GetCitizenId(src))

    return true, ('Withdrew $%s dirty money.'):format(formatMoney(amount)), CG.GetGangBalance(gang.name)
end

lib.callback.register('creally_gangs:server:getGangBalanceData', function(src, gangName)
    return getBalanceData(src, gangName)
end)

lib.callback.register('creally_gangs:server:depositDirtyMoneyToGang', function(src, gangName, amount)
    return depositDirtyMoney(src, gangName, amount)
end)

lib.callback.register('creally_gangs:server:withdrawGangBalanceCb', function(src, gangName, amount)
    return CG.WithdrawGangBalance(src, gangName, amount)
end)

RegisterNetEvent('creally_gangs:server:depositDirtyMoneyToGang', function(gangName, amount)
    local src = source
    local ok, message = depositDirtyMoney(src, gangName, amount)
    CG.Notify(src, message or (ok and 'Deposited dirty money.' or 'Could not deposit dirty money.'), ok and 'success' or 'error')
end)
