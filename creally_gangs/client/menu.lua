local function money(amount)
    amount = tonumber(amount) or 0
    local left, num, right = string.match(tostring(math.floor(amount)), '^([^%d]*%d)(%d*)(.-)$')
    return '$' .. left .. (num:reverse():gsub('(%d%d%d)', '%1,'):reverse()) .. right
end

local function notify(title, description, type)
    lib.notify({
        title = title or 'Gang Menu',
        description = description or '',
        type = type or 'inform',
        position = Config.Notifications.position
    })
end

local function getRankLabel(grade)
    grade = tonumber(grade) or 0

    if Config.SharedRanks and Config.SharedRanks[grade] then
        return Config.SharedRanks[grade].label or Config.SharedRanks[grade].name or tostring(grade)
    end

    return tostring(grade)
end

local function openGangLogsMenu(gangName)
    local data, err = lib.callback.await('creally_gangs:server:getGangLogs', false, gangName, 50)

    if not data then
        notify('Gang Logs', err or 'Unable to load gang logs.', 'error')
        return
    end

    local options = {}

    for _, log in ipairs(data.logs or {}) do
        options[#options + 1] = {
            title = tostring(log.action or 'Log'),
            description = log.message or '',
            icon = 'clipboard-list',
            metadata = {
                { label = 'Actor', value = log.actor_citizenid or 'System' },
                { label = 'Time', value = log.created_at or 'Unknown' }
            }
        }
    end

    if #options == 0 then
        options[#options + 1] = {
            title = 'No logs yet',
            description = 'Gang activity will appear here.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_logs_' .. gangName,
        title = (data.gangLabel or gangName) .. ' Logs',
        menu = 'creally_gangs_boss_' .. gangName,
        options = options
    })

    lib.showContext('creally_gangs_logs_' .. gangName)
end

local function openMembersMenu(gangName, members, maxGrade)
    local options = {}

    for _, member in ipairs(members or {}) do
        local grade = tonumber(member.grade) or 0
        local rank = getRankLabel(grade)

        options[#options + 1] = {
            title = member.name or member.citizenid or 'Unknown Member',
            description = ('CitizenID: %s | Rank: %s'):format(member.citizenid or 'Unknown', rank),
            icon = member.online and 'user-check' or 'user',
            metadata = {
                { label = 'Online', value = member.online and 'Yes' or 'No' },
                { label = 'Grade', value = tostring(grade) }
            },
            onSelect = function()
                local actionOptions = {
                    {
                        title = 'Current Rank',
                        description = rank,
                        icon = 'id-badge',
                        disabled = true
                    }
                }

                if grade < maxGrade then
                    actionOptions[#actionOptions + 1] = {
                        title = 'Promote',
                        description = 'Increase member rank by one grade',
                        icon = 'arrow-up',
                        onSelect = function()
                            TriggerServerEvent('creally_gangs:server:promoteMember', gangName, member.citizenid)
                        end
                    }
                end

                if grade > 0 then
                    actionOptions[#actionOptions + 1] = {
                        title = 'Demote',
                        description = 'Decrease member rank by one grade',
                        icon = 'arrow-down',
                        onSelect = function()
                            TriggerServerEvent('creally_gangs:server:demoteMember', gangName, member.citizenid)
                        end
                    }
                end

                actionOptions[#actionOptions + 1] = {
                    title = 'Remove From Gang',
                    description = 'Kick this member from the gang',
                    icon = 'user-xmark',
                    onSelect = function()
                        local alert = lib.alertDialog({
                            header = 'Remove Member',
                            content = ('Remove %s from the gang?'):format(member.name or member.citizenid or 'this member'),
                            centered = true,
                            cancel = true
                        })

                        if alert == 'confirm' then
                            TriggerServerEvent('creally_gangs:server:kickMember', gangName, member.citizenid)
                        end
                    end
                }

                lib.registerContext({
                    id = 'creally_gangs_member_actions_' .. tostring(member.citizenid),
                    title = member.name or member.citizenid or 'Member',
                    menu = 'creally_gangs_members_' .. gangName,
                    options = actionOptions
                })

                lib.showContext('creally_gangs_member_actions_' .. tostring(member.citizenid))
            end
        }
    end

    if #options == 0 then
        options[#options + 1] = {
            title = 'No members found',
            description = 'No roster data is available.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_members_' .. gangName,
        title = 'Gang Members',
        menu = 'creally_gangs_boss_' .. gangName,
        options = options
    })

    lib.showContext('creally_gangs_members_' .. gangName)
end

local function openInviteMenu(gangName)
    local nearby, err = lib.callback.await('creally_gangs:server:getNearbyPlayers', false, gangName)

    if not nearby then
        notify('Gang Invite', err or 'Unable to load nearby players.', 'error')
        return
    end

    local options = {}

    for _, player in ipairs(nearby or {}) do
        options[#options + 1] = {
            title = player.name or ('Player %s'):format(player.id),
            description = ('Server ID: %s'):format(player.id),
            icon = 'user-plus',
            onSelect = function()
                TriggerServerEvent('creally_gangs:server:inviteMember', gangName, player.id)
            end
        }
    end

    if #options == 0 then
        options[#options + 1] = {
            title = 'No nearby players',
            description = 'Move closer to the player you want to invite.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_invite_' .. gangName,
        title = 'Invite Member',
        menu = 'creally_gangs_boss_' .. gangName,
        options = options
    })

    lib.showContext('creally_gangs_invite_' .. gangName)
end

local function openTurfStatusMenu(gangName)
    local data, err = lib.callback.await('creally_gangs:server:getTurfData', false, gangName)

    if not data then
        notify('Blocks', err or 'Unable to load Block data.', 'error')
        return
    end

    local options = {}

    for _, row in ipairs(data.influence or data.Respect or {}) do
        local owner = row.ownerLabel or row.owner or 'None'
        local description = ('Owner: %s'):format(owner)

        if row.capture then
            if row.capture.ready then
                description = description .. ' | Capture ready'
            else
                description = description .. ' | Cooldown active'
            end
        end

        options[#options + 1] = {
            title = row.label or row.name,
            description = description,
            icon = row.owner and 'map-location-dot' or 'map',
            metadata = {
                { label = 'Your Respect', value = tostring(row.yourInfluence or row.yourRespect or 0) },
                { label = 'Total Respect', value = tostring(row.totalInfluence or row.totalRespect or 0) },
                { label = 'Radius', value = tostring(row.radius or 'Unknown') }
            },
            onSelect = function()
                TriggerEvent('creally_gangs:client:checkTurf', row.name)
            end
        }
    end

    if #options == 0 then
        options[#options + 1] = {
            title = 'No Blocks',
            description = 'This gang does not own or have Respect in any configured Blocks yet.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_turf_status_' .. gangName,
        title = 'Blocks',
        menu = 'creally_gangs_boss_' .. gangName,
        options = options
    })

    lib.showContext('creally_gangs_turf_status_' .. gangName)
end

local function openGangBalanceFallback(gangName)
    TriggerEvent('creally_gangs:client:openGangBalance', gangName, 'creally_gangs_boss_' .. gangName)
end

RegisterNetEvent('creally_gangs:client:openBossMenu', function(gangName)
    local data, err = lib.callback.await('creally_gangs:server:getBossData', false, gangName)

    if not data then
        notify('Boss Menu', err or 'Unable to open boss menu.', 'error')
        return
    end

    local gang = data.gang or {}
    local members = data.members or {}
    local maxGrade = data.maxGrade or 4
    local memberCount = #members

    local options = {
        {
            title = data.gangLabel or Config.Gangs[gangName] and Config.Gangs[gangName].label or gangName,
            description = ('Balance: %s | Online Members: %s'):format(money(gang.balance or 0), memberCount),
            icon = 'users',
            disabled = true
        },
        {
            title = 'Invite Nearby Player',
            description = 'Invite a nearby player into the gang',
            icon = 'user-plus',
            onSelect = function()
                openInviteMenu(gangName)
            end
        },
        {
            title = 'Online / Offline Members',
            description = ('%s member(s) available'):format(memberCount),
            icon = 'users',
            onSelect = function()
                openMembersMenu(gangName, members, maxGrade)
            end
        },
        {
            title = 'Stats / Leaderboard',
            description = 'View your stats and gang leaderboard',
            icon = 'ranking-star',
            onSelect = function()
                TriggerEvent('creally_gangs:client:openGangLeaderboard')
            end
        },
        {
            title = 'Blocks',
            description = 'View owned, contested, and capturable Blocks',
            icon = 'map-location-dot',
            onSelect = function()
                openTurfStatusMenu(gangName)
            end
        },
        {
            title = 'Gang Traphouses',
            description = 'View traphouses and door controls',
            icon = 'house-lock',
            onSelect = function()
                TriggerEvent('creally_gangs:client:openGangTraphouses', gangName)
            end
        },
        {
            title = 'Allies / Enemies',
            description = 'View and manage gang relations',
            icon = 'handshake',
            onSelect = function()
                TriggerEvent('creally_gangs:client:openGangRelations', gangName)
            end
        },
        {
            title = 'Gang Upgrades',
            description = 'View and purchase gang upgrades',
            icon = 'angles-up',
            onSelect = function()
                TriggerEvent('creally_gangs:client:openGangUpgrades')
            end
        },
        {
            title = 'Gang Wars',
            description = 'Declare wars and view active scores',
            icon = 'skull-crossbones',
            onSelect = function()
                TriggerEvent('creally_gangs:client:openGangWars')
            end
        },
        {
            title = 'Gang Logs',
            description = 'View recent gang activity',
            icon = 'clipboard-list',
            onSelect = function()
                openGangLogsMenu(gangName)
            end
        },
        {
            title = 'Gang Balance',
            description = ('%s dirty money available'):format(money(gang.balance or 0)),
            icon = 'sack-dollar',
            onSelect = function()
                openGangBalanceFallback(gangName)
            end
        }
    }

    lib.registerContext({
        id = 'creally_gangs_boss_' .. gangName,
        title = (data.gangLabel or gangName) .. ' Boss Menu',
        options = options
    })

    lib.showContext('creally_gangs_boss_' .. gangName)
end)

RegisterNetEvent('creally_gangs:client:checkTurf', function(turfName)
    local data, err = lib.callback.await('creally_gangs:server:getSingleTurfData', false, turfName)

    if not data then
        notify('Block', err or 'Unable to load Block.', 'error')
        return
    end

    local options = {
        {
            title = data.label or turfName,
            description = ('Owner: %s'):format(data.ownerLabel or data.owner or 'None'),
            icon = 'map-location-dot',
            disabled = true,
            metadata = {
                { label = 'Your Respect', value = tostring(data.yourInfluence or data.yourRespect or 0) },
                { label = 'Total Respect', value = tostring(data.totalInfluence or data.totalRespect or 0) },
                { label = 'Radius', value = tostring(data.radius or 'Unknown') }
            }
        }
    }

    if data.capture and data.capture.enabled then
        options[#options + 1] = {
            title = 'Capture Block',
            description = data.capture.ready and 'Start a Block capture' or (data.capture.reason or 'Capture unavailable'),
            icon = 'flag',
            disabled = not data.capture.ready,
            onSelect = function()
                TriggerServerEvent('creally_gangs:server:startCapture', turfName)
            end
        }
    end

    if data.events and #data.events > 0 then
        options[#options + 1] = {
            title = 'Recent Block Events',
            description = 'Latest activity in this Block',
            icon = 'clock',
            disabled = true
        }

        for _, event in ipairs(data.events) do
            options[#options + 1] = {
                title = tostring(event.reason or event.action or 'Event'),
                description = event.message or '',
                icon = 'circle-info',
                disabled = true
            }
        end
    end

    lib.registerContext({
        id = 'creally_gangs_turf_' .. turfName,
        title = data.label or turfName,
        options = options
    })

    lib.showContext('creally_gangs_turf_' .. turfName)
end)

RegisterNetEvent('creally_gangs:client:openGangMenuFromBoss', function(gangName)
    TriggerEvent('creally_gangs:client:openBossMenu', gangName)
end)
