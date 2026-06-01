local function openGangUpgrades(gangName)
    local data, err = lib.callback.await('creally_gangs:server:getUpgradeData', false, gangName)

    if not data then
        lib.notify({
            title = 'Gang Upgrades',
            description = err or 'Unable to load upgrades.',
            type = 'error',
            position = Config.Notifications.position
        })
        return
    end

    local options = {
        {
            title = 'Gang Balance',
            description = ('$%s available'):format(data.gang and data.gang.balance or 0),
            icon = 'sack-dollar',
            disabled = true
        }
    }

    for _, upgrade in ipairs(data.options or {}) do
        local desc
        if upgrade.level >= upgrade.maxLevel then
            desc = ('Level %s/%s | Maxed'):format(upgrade.level, upgrade.maxLevel)
        else
            desc = ('Level %s/%s | Next: $%s'):format(upgrade.level, upgrade.maxLevel, upgrade.nextCost or 0)
        end

        if upgrade.description then
            desc = desc .. ' | ' .. upgrade.description
        end

        options[#options + 1] = {
            title = upgrade.label,
            description = desc,
            icon = upgrade.level >= upgrade.maxLevel and 'circle-check' or 'arrow-up',
            disabled = upgrade.level >= upgrade.maxLevel,
            onSelect = function()
                local confirm = lib.alertDialog({
                    header = upgrade.label,
                    content = ('Buy next level for $%s from gang balance?'):format(upgrade.nextCost or 0),
                    centered = true,
                    cancel = true
                })

                if confirm == 'confirm' then
                    TriggerServerEvent('creally_gangs:server:buyUpgrade', gangName, upgrade.name)
                end
            end
        }
    end

    lib.registerContext({
        id = 'creally_gangs_upgrades_' .. gangName,
        title = 'Gang Upgrades',
        options = options
    })

    lib.showContext('creally_gangs_upgrades_' .. gangName)
end

RegisterNetEvent('creally_gangs:client:openGangUpgrades', openGangUpgrades)
