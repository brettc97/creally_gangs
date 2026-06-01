local function money(amount)
    amount = tonumber(amount) or 0
    local left, num, right = string.match(tostring(math.floor(amount)), '^([^%d]*%d)(%d*)(.-)$')
    return '$' .. left .. (num:reverse():gsub('(%d%d%d)', '%1,'):reverse()) .. right
end

local function notify(description, type)
    lib.notify({
        title = 'Gang Balance',
        description = description,
        type = type or 'inform',
        position = Config.Notifications.position
    })
end

local function openGangBalanceMenu(gangName, parentMenu)
    local data, err = lib.callback.await('creally_gangs:server:getGangBalanceData', false, gangName)

    if not data then
        notify(err or 'Unable to load gang balance.', 'error')
        return
    end

    gangName = data.gang and data.gang.name or gangName

    local options = {
        {
            title = 'Current Gang Balance',
            description = money(data.balance or 0),
            icon = 'sack-dollar',
            disabled = true,
            metadata = {
                { label = 'Your Dirty Money', value = money(data.playerDirty or 0) },
                { label = 'Economy Type', value = data.economyMode == 'item' and (data.item or 'item') or (data.moneyType or 'money') }
            }
        },
        {
            title = 'Deposit Dirty Money',
            description = ('Move your dirty money into %s balance'):format(data.gangLabel or 'gang'),
            icon = 'money-bill-transfer',
            disabled = not data.canDeposit,
            onSelect = function()
                local input = lib.inputDialog('Deposit Dirty Money', {
                    {
                        type = 'number',
                        label = 'Amount',
                        description = ('You have %s dirty money available'):format(money(data.playerDirty or 0)),
                        min = 1,
                        max = math.max(tonumber(data.playerDirty) or 0, 1),
                        required = true
                    }
                })

                if input and input[1] then
                    local ok, message = lib.callback.await('creally_gangs:server:depositDirtyMoneyToGang', false, gangName, input[1])
                    notify(message or (ok and 'Deposited dirty money.' or 'Could not deposit dirty money.'), ok and 'success' or 'error')

                    SetTimeout(300, function()
                        openGangBalanceMenu(gangName, parentMenu)
                    end)
                end
            end
        }
    }

    if data.canWithdraw then
        options[#options + 1] = {
            title = 'Withdraw Dirty Money',
            description = 'Boss-only: take dirty money from the gang balance',
            icon = 'hand-holding-dollar',
            disabled = (tonumber(data.balance) or 0) <= 0,
            onSelect = function()
                local input = lib.inputDialog('Withdraw Dirty Money', {
                    {
                        type = 'number',
                        label = 'Amount',
                        min = 1,
                        max = math.max(tonumber(data.balance) or 0, 1),
                        required = true
                    }
                })

                if input and input[1] then
                    local ok, message = lib.callback.await('creally_gangs:server:withdrawGangBalanceCb', false, gangName, input[1])
                    notify(message or (ok and 'Withdrew dirty money.' or 'Could not withdraw dirty money.'), ok and 'success' or 'error')

                    SetTimeout(300, function()
                        openGangBalanceMenu(gangName, parentMenu)
                    end)
                end
            end
        }
    else
        options[#options + 1] = {
            title = 'Withdraw Dirty Money',
            description = ('Requires boss grade %s.'):format(data.bossMinGrade or 4),
            icon = 'lock',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_balance_' .. tostring(gangName or 'current'),
        title = (data.gangLabel or 'Gang') .. ' Balance',
        menu = parentMenu,
        options = options
    })

    lib.showContext('creally_gangs_balance_' .. tostring(gangName or 'current'))
end

RegisterNetEvent('creally_gangs:client:openGangBalance', function(gangName, parentMenu)
    openGangBalanceMenu(gangName, parentMenu)
end)
