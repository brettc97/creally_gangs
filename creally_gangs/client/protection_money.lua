local function fmtSeconds(seconds)
    seconds = math.max(tonumber(seconds) or 0, 0)

    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)

    if h > 0 then
        return ('%sh %sm'):format(h, m)
    end

    return ('%sm'):format(m)
end

local function money(amount)
    amount = tonumber(amount) or 0
    local left, num, right = string.match(tostring(math.floor(amount)), '^([^%d]*%d)(%d*)(.-)$')
    return '$' .. left .. (num:reverse():gsub('(%d%d%d)', '%1,'):reverse()) .. right
end

local function notify(description, type)
    lib.notify({
        title = 'Protection Money',
        description = description,
        type = type or 'inform',
        position = Config.Notifications.position
    })
end

local function openProtectionMoneyMenu(spotName)
    local data, err = lib.callback.await('creally_gangs:server:getProtectionMoneyData', false, spotName)

    if not data then
        notify(err or 'Could not load Protection Money.', 'error')
        return
    end

    local rows = data.rows or {}
    local resolvedSpotName = data.spotName or spotName
    local options = {}

    if data.spotReason then
        options[#options + 1] = {
            title = 'Collection unavailable',
            description = data.spotReason,
            icon = 'triangle-exclamation',
            disabled = true
        }
    end

    for _, row in ipairs(rows) do
        local available = tonumber(row.available) or 0
        local disabled = not row.canCollect
        local description

        if available > 0 then
            description = ('%s available | %s'):format(
                money(available),
                data.depositToGangBalance and 'Deposits to gang balance' or 'Pays collector'
            )
        else
            description = ('%s available | Next accrual in %s'):format(
                money(available),
                fmtSeconds(row.secondsUntilNext or 0)
            )
        end

        if row.collectDisabledReason and disabled then
            description = description .. ' | ' .. row.collectDisabledReason
        end

        options[#options + 1] = {
            title = row.label,
            description = description,
            icon = 'hand-holding-dollar',
            disabled = disabled,
            metadata = {
                { label = 'Available', value = money(available) },
                { label = 'Accrual Amount', value = money(row.amount or 0) },
                { label = 'Interval', value = fmtSeconds(row.intervalSeconds or 0) },
                { label = 'Next Accrual', value = fmtSeconds(row.secondsUntilNext or 0) }
            },
            onSelect = function()
                local ok, message = lib.callback.await(
                    'creally_gangs:server:collectProtectionMoneyCb',
                    false,
                    resolvedSpotName or row.spotName,
                    row.turf
                )

                notify(message or (ok and 'Protection Money collected.' or 'Could not collect Protection Money.'), ok and 'success' or 'error')

                SetTimeout(350, function()
                    openProtectionMoneyMenu(resolvedSpotName or row.spotName)
                end)
            end
        }
    end

    if #rows == 0 then
        options[#options + 1] = {
            title = 'No owned Blocks',
            description = 'Your gang does not currently own any Blocks with Protection Money.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_protection_money_' .. tostring(resolvedSpotName or 'nearest'),
        title = 'Protection Money',
        options = options
    })

    lib.showContext('creally_gangs_protection_money_' .. tostring(resolvedSpotName or 'nearest'))
end

RegisterNetEvent('creally_gangs:client:openProtectionMoneyMenu', openProtectionMoneyMenu)

RegisterCommand('cg_protection', function()
    openProtectionMoneyMenu(nil)
end, false)
