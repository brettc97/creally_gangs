local function formatRemaining(seconds)
    seconds = math.max(tonumber(seconds) or 0, 0)

    local hours = math.floor(seconds / 3600)
    seconds = seconds % 3600
    local minutes = math.floor(seconds / 60)
    local secs = seconds % 60

    if hours > 0 then
        return ('%sh %sm'):format(hours, minutes)
    end

    return ('%sm %ss'):format(minutes, secs)
end

local function openGangWars()
    local data, err = lib.callback.await('creally_gangs:server:getWarData', false)

    if not data then
        lib.notify({
            title = 'Gang Wars',
            description = err or 'Unable to load wars.',
            type = 'error',
            position = Config.Notifications.position
        })
        return
    end

    local options = {
        {
            title = 'Declare War',
            description = ('$%s gang balance | Duration: %s minutes'):format(data.declareCost or 0, data.durationMinutes or 0),
            icon = 'skull-crossbones',
            disabled = #(data.available or {}) == 0,
            onSelect = function()
                local values = {}
                for _, gang in ipairs(data.available or {}) do
                    values[#values + 1] = {
                        label = ('%s%s'):format(gang.label, gang.relationLabel and (' | ' .. gang.relationLabel) or ''),
                        value = gang.name
                    }
                end

                local input = lib.inputDialog('Declare Gang War', {
                    {
                        type = 'select',
                        label = 'Enemy Gang',
                        options = values,
                        required = true
                    }
                })

                if input and input[1] then
                    TriggerServerEvent('creally_gangs:server:declareWar', input[1])
                end
            end
        }
    }

    if #data.active > 0 then
        options[#options + 1] = {
            title = 'Active Wars',
            description = 'Current gang wars',
            icon = 'fire',
            disabled = true
        }

        for _, war in ipairs(data.active or {}) do
            options[#options + 1] = {
                title = ('%s vs %s'):format(
                    Config.Gangs[war.attacker] and Config.Gangs[war.attacker].label or war.attacker,
                    Config.Gangs[war.defender] and Config.Gangs[war.defender].label or war.defender
                ),
                description = ('Score: %s - %s | Ends in %s'):format(
                    war.attackerScore or 0,
                    war.defenderScore or 0,
                    formatRemaining(war.remainingSeconds or 0)
                ),
                icon = 'crosshairs'
            }
        end
    end

    lib.registerContext({
        id = 'creally_gangs_wars',
        title = 'Gang Wars',
        menu = data.gang and ('creally_gangs_boss_' .. data.gang.name) or nil,
        options = options
    })

    lib.showContext('creally_gangs_wars')
end

RegisterNetEvent('creally_gangs:client:openGangWars', openGangWars)
