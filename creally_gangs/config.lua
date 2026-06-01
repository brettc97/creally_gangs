Config = {}

Config.Debug = false

Config.CoreResource = 'qbx_core'
Config.InventoryResource = 'ox_inventory'
Config.TargetResource = 'ox_target'
Config.DispatchResource = 'ps-dispatch'
Config.DoorlockResource = 'ox_doorlock'

-- Recommended server.cfg permission:
-- add_ace group.admin creallygangs.admin allow
Config.AdminAce = 'creallygangs.admin'

Config.Modules = {
    stashes = true,
    bossMenu = true,
    turfs = true,
    passiveIncome = true,
    policeRaids = true,
    stashLogs = true,
    deathInfluence = true,
    dispatch = true,
    doorlocks = true,
    offlineMembers = true,
    blackMarket = true,
    upgrades = true,
    wars = true,
    relations = true,
    leaderboard = true,
    gangCreator = true,
    policeRaidPolish = true,
    garages = false, -- disabled because you said no shared gang garages
}

-- You listed black_money, so this is set as qbx money first.
-- Stock qbx_core only documents cash/bank/crypto; if black_money fails, fallbackToItem will try ox_inventory item black_money.
Config.Economy = {
    mode = 'qbx_money', -- 'qbx_money' or 'item'
    moneyType = 'black_money',
    item = 'black_money',
    fallbackToItem = true
}

Config.SharedRanks = {
    [0] = {
        name = 'recruit',
        label = 'Recruit',
        permissions = {}
    },
    [1] = {
        name = 'soldier',
        label = 'Soldier',
        permissions = {
            stash = true
        }
    },
    [2] = {
        name = 'enforcer',
        label = 'Enforcer',
        permissions = {
            stash = true,
            turf = true
        }
    },
    [3] = {
        name = 'shotcaller',
        label = 'Shot Caller',
        permissions = {
            stash = true,
            turf = true,
            invite = true,
            kick = true,
            promote = true
        }
    },
    [4] = {
        name = 'boss',
        label = 'Boss',
        isBoss = true,
        bankAuth = true,
        permissions = {
            all = true
        }
    }
}

Config.Gangs = {
    kts = {
        label = 'KTS',
        color = '#151515',
        blockColor = 1, -- FiveM/GTA blip color: red for testing
        bossGrade = 4,

        blip = {
            enabled = false,
            sprite = 84,
            color = 40,
            scale = 0.75
        },

        bossMenu = {
            enabled = true,
            coords = vec3(371.15, -2041.11, 21.19),
            size = vec3(1.5, 1.5, 2.0),
            rotation = 0.0,
            minGrade = 4
        },

        stash = {
            enabled = true,
            id = 'gang_kts_stash',
            label = 'KTS Stash',
            coords = vec3(387.79, -2044.77, 22.44),
            size = vec3(1.5, 1.5, 2.0),
            rotation = 0.0,
            slots = 100,
            weight = 500000,
            minGrade = 1,

            policeRaid = {
                enabled = true,
                progressSeconds = 30,
                jobs = {
                    police = 0
                }
            }
        },

        doorlocks = {
            enabled = true,

            -- Add your ox_doorlock door IDs here after you create/identify the KTS doors.
            -- Use /cg_neardoor near a door to print the closest ox_doorlock ID.
            -- Example: ids = { 12, 13 }
            ids = {},

            -- Native ox_doorlock access is still set in /doorlock by adding group kts with this min grade.
            minGrade = 0,

            -- Boss menu lock/unlock controls for configured door IDs.
            allowBossControls = true,

            -- If true, configured gang doors lock when this resource starts.
            lockOnStart = false,

            -- If true, a successful police stash raid unlocks configured doors.
            policeCanRaid = true
        }
    }
}

Config.Turfs = {
    kts_forum_drive = {
        label = 'KTS Turf',
        owner = 'kts',
        center = vec3(346.66, -2050.21, 20.64),
        radius = 10.0,

        -- Visual-only map shape. This does not change capture/selling/protection logic.
        -- Width/height are GTA units. Increase/decrease these to fit the exact city block.
        mapArea = {
            shape = 'square',
            width = 75.0,
            height = 75.0,
            rotation = 0.0
        },

        capture = {
            enabled = true,
            durationSeconds = 600, -- 10 minutes
            cooldownSeconds = 1200, -- 20 minutes
            minGangMembersOnline = 2,
            requiredGrade = 2,
            requireCaptureToFlip = true
        },

        passiveIncome = {
            enabled = true,
            amount = 15000,
            intervalSeconds = 86400 -- 24 hours
        },

        influence = {
            max = 100,
            defaultOwnerValue = 75,
            drugSaleGain = 1,
            killGain = 2,
            deathLoss = 2
        }
    },

    -- Template for later gangs/turfs:
    -- another_turf = {
    --     label = 'Another Turf',
    --     owner = nil,
    --     center = vec3(0.0, 0.0, 0.0),
    --     radius = 75.0,
    --     capture = {
    --         enabled = true,
    --         durationSeconds = 600,
    --         cooldownSeconds = 1200,
    --         minGangMembersOnline = 2,
    --         requiredGrade = 2,
    --         requireCaptureToFlip = true
    --     },
    --     passiveIncome = {
    --         enabled = true,
    --         amount = 15000,
    --         intervalSeconds = 86400
    --     },
    --     influence = {
    --         max = 100,
    --         defaultOwnerValue = 75,
    --         drugSaleGain = 1,
    --         killGain = 2,
    --         deathLoss = 2
    --     }
    -- }
}


Config.OfflineMembers = {
    enabled = true,

    -- Qbox persistent group storage. Most Qbox installs use player_groups.group, not player_groups.name.
    playerGroupsTable = 'player_groups',
    playersTable = 'players',

    -- Column names are configurable so this works across schema variations.
    citizenIdColumn = 'citizenid',
    groupColumn = 'group',
    typeColumn = 'type',
    gradeColumn = 'grade',
    playersCitizenIdColumn = 'citizenid',
    charInfoColumn = 'charinfo',

    -- Set to nil if your player_groups table does not have a type column.
    groupType = 'gang',

    -- Boss menu roster limit.
    maxRosterResults = 100,

    -- Prevent boss menu from promoting members to the boss's own grade.
    allowPromoteToEqualGrade = false,

    -- Keep offline edits limited to members already in the gang.
    allowOfflineInvitesByCitizenId = false
}

Config.Police = {
    jobs = {
        police = 0
    }
}

Config.StashLogs = {
    enabled = true,
    cooldownMs = 750,
    logDeposits = true,
    logWithdrawals = true,
    webhook = ''
}

Config.DeathInfluence = {
    enabled = true,
    useBaseEvents = true,
    ignoreSameGangKills = true,
    requirePlayerKiller = true
}


Config.Dispatch = {
    enabled = true,
    usePsDispatch = true,

    turfCapture = {
        enabled = true,
        message = 'Turf Capture Started',
        code = '10-66',
        codeName = 'turf_capture',
        priority = 2,
        sprite = 437,
        color = 1,
        scale = 1.0,
        length = 4,
        radius = 0,
        jobs = { 'leo' }
    },

    stashRaid = {
        enabled = true,
        message = 'Gang Stash Raid Started',
        code = '10-90',
        codeName = 'gang_stash_raid',
        priority = 2,
        sprite = 487,
        color = 3,
        scale = 1.0,
        length = 4,
        radius = 0,
        jobs = { 'leo' }
    }
}

Config.Notifications = {
    position = 'top'
}


-- v0.9.0 expansion systems
Config.BlackMarket = {
    enabled = true,
    usePlayerDirtyMoney = true,

    locations = {
        kts_blackmarket = {
            label = 'KTS Black Market',
            gang = 'kts',
            coords = vec3(371.15, -2041.11, 21.19),
            size = vec3(1.5, 1.5, 2.0),
            rotation = 0.0,
            minGrade = 1
        }
    },

    turfOwnerDiscount = {
        enabled = true,
        percent = 0.10
    },

    items = {
        { name = 'lockpick', label = 'Lockpick', price = 2500, minGrade = 1, amount = 1 },
        { name = 'advancedlockpick', label = 'Advanced Lockpick', price = 6500, minGrade = 2, amount = 1 },
        { name = 'armor', label = 'Armor', price = 10000, minGrade = 2, amount = 1 },
        { name = 'radio', label = 'Radio', price = 1500, minGrade = 0, amount = 1 }
    }
}

Config.Upgrades = {
    enabled = true,
    maxLevel = 5,

    options = {
        stash = {
            label = 'Stash Expansion',
            description = 'Adds slots and weight to the gang stash.',
            maxLevel = 5,
            costs = { 25000, 50000, 85000, 125000, 175000 },
            perLevel = { slots = 20, weight = 100000 }
        },

        passiveIncome = {
            label = 'Turf Income',
            description = 'Increases passive turf payout.',
            maxLevel = 5,
            costs = { 30000, 60000, 100000, 150000, 225000 },
            perLevel = { amount = 2500 }
        },

        captureSpeed = {
            label = 'Capture Crew',
            description = 'Reduces turf capture duration.',
            maxLevel = 5,
            costs = { 20000, 45000, 75000, 110000, 160000 },
            perLevel = { seconds = 30 },
            minDurationSeconds = 180
        },

        security = {
            label = 'Hideout Security',
            description = 'Increases police stash raid duration.',
            maxLevel = 5,
            costs = { 20000, 45000, 80000, 120000, 180000 },
            perLevel = { raidSeconds = 10 }
        }
    }
}

Config.Wars = {
    enabled = true,
    minBossGrade = 4,
    minGangMembersOnline = 1,

    declareCost = 25000,
    durationMinutes = 60,
    cooldownMinutes = 120,

    points = {
        kill = 1
    },

    rewards = {
        winnerGangBalance = 50000,
        loserGangBalance = 0
    }
}

Config.RaidPolish = {
    enabled = true,

    requireItem = false,
    item = 'police_stormram',
    removeItem = false,

    minPoliceOnline = 1,

    raidProgressSeconds = 30,
    dispatchCooldownSeconds = 300,

    unlockDoorsOnRaid = true,
    relockDoorsAfterSeconds = 600
}


-- v10 expansion toggles.
-- Legacy passiveIncome auto-deposit is disabled so money can be collected manually as Protection Money.
Config.Modules.passiveIncome = false
Config.Modules.protectionMoney = true
Config.Modules.traphouses = true
Config.Modules.tagging = true
Config.Modules.drugPriceBonus = true

-- Backwards-compatible turf aliases.
-- The database still stores the JSON field as "influence", but all player-facing text now calls it Respect.
for turfName, turf in pairs(Config.Turfs) do
    turf.respect = turf.respect or turf.influence or {
        max = 100,
        defaultOwnerValue = 75,
        drugSaleGain = 1,
        killGain = 2,
        deathLoss = 2,
        tagGain = 5
    }

    turf.respect.tagGain = turf.respect.tagGain or 5
    turf.protectionMoney = turf.protectionMoney or turf.passiveIncome
    turf.sellPriceBonus = turf.sellPriceBonus or {
        enabled = true,
        multiplier = 1.15
    }
end

if Config.Upgrades and Config.Upgrades.options and Config.Upgrades.options.passiveIncome then
    Config.Upgrades.options.passiveIncome.label = 'Protection Money'
    Config.Upgrades.options.passiveIncome.description = 'Increases money generated by owned turfs before collection.'
end

Config.ProtectionMoney = {
    enabled = true,

    -- Default collection rank. Individual spots can override this.
    minGrade = 3,

    -- If true, collection deposits into the gang balance ledger.
    -- If false, collection pays the collecting player directly.
    depositToGangBalance = false,

    -- Collection spots can be anywhere. Set gang = 'kts' to restrict to KTS,
    -- or gang = nil to allow any gang to collect owned turf money at that spot.
    spots = {
        kts_protection = {
            label = 'Collect Protection Money',
            gang = 'kts',
            coords = vec3(371.88, -2044.10, 21.19),
            size = vec3(1.5, 1.5, 2.0),
            rotation = 0.0,
            minGrade = 3
        }
    }
}

Config.Traphouses = {
    enabled = true,

    houses = {
        kts_traphouse = {
            label = 'KTS Trap House',
            gang = 'kts',
            center = vec3(384.00, -2045.00, 22.44),

            -- Use /cg_neardoor after creating ox_doorlock doors and put IDs here.
            doorlocks = {
                enabled = true,
                ids = {},
                minGrade = 0,
                bossControls = true,
                policeCanRaid = true
            },

            farm = {
                enabled = false,
                coords = vec3(383.60, -2042.80, 22.44),
                size = vec3(2.0, 2.0, 2.0),
                rotation = 0.0,
                minGrade = 0,
                durationSeconds = 8,
                cooldownSeconds = 60,
                reward = {
                    item = 'weed_leaf',
                    min = 1,
                    max = 3
                }
            },

            processing = {
                enabled = false,
                coords = vec3(384.70, -2047.70, 22.44),
                size = vec3(2.0, 2.0, 2.0),
                rotation = 0.0,
                minGrade = 1,
                durationSeconds = 10,

                recipes = {
                    weed_baggy = {
                        label = 'Package Weed',
                        inputs = {
                            weed_leaf = 3,
                            plasticbag = 1
                        },
                        outputs = {
                            weed_baggy = 1
                        }
                    }
                }
            }
        }
    }
}

Config.Tagging = {
    enabled = true,

    requireItem = true,
    item = 'spraycan',
    removeItem = false,

    durationSeconds = 12,
    cooldownSeconds = 300,
    respectGain = 5,

    spots = {
        kts_tag_wall = {
            label = 'Tag Wall',
            turf = 'kts_forum_drive',
            coords = vec3(350.20, -2050.00, 20.64),
            size = vec3(2.0, 1.0, 2.0),
            rotation = 0.0
        }
    }
}



-- it-drugs integration.
-- Your farming/processing is handled by the it-drugs resource.
-- creally_gangs only provides gang/traphouse access checks, Respect hooks, logs, and sale multipliers.
Config.ITDrugs = {
    enabled = true,
    resource = 'it-drugs',

    -- Require gang/traphouse permissions for actions when you patch it-drugs to call these exports.
    requireGangForPlanting = false,
    requireGangForHarvesting = false,
    requireGangForProcessing = true,
    requireGangForSellingBonus = false,

    -- If true, player must be inside one of the configured traphouse zones to process.
    requireTraphouseForProcessing = true,

    -- Distance around the traphouse center that counts as inside for integration checks.
    traphouseRadius = 35.0,

    -- Respect rewards for it-drugs actions.
    respect = {
        plant = 0,
        harvest = 1,
        process = 1,
        sell = 1
    },

    -- Optional log spam control.
    logPlanting = false,
    logHarvesting = true,
    logProcessing = true,
    logSelling = true
}


-- Blocks are the player-facing name for gang turfs.
-- Internal code may still use "turf" for backwards compatibility.
Config.BlockMap = {
    enabled = true,

    -- Square/rectangle block overlays. This replaces the old circular radius look.
    -- Uses GTA/FiveM AddBlipForArea.
    areaBlips = true,

    -- Keep this false unless you want the old circular overlays back.
    radiusBlips = false,

    -- 'square', 'rectangle', or 'circle'. Individual turfs can override with turf.mapArea.shape.
    shape = 'square',

    -- Used when a turf does not define mapArea.width/height.
    -- nil means radius * 2.
    defaultWidth = nil,
    defaultHeight = nil,

    -- Alpha controls how transparent the block color is.
    areaAlpha = 95,
    radiusAlpha = 95,

    -- Center blips add a label/icon in the middle of each block.
    centerBlips = true,

    -- 4 = map and minimap. 2 = main map only.
    display = 4,

    -- Center icon settings.
    centerSprite = 310,
    centerScale = 0.72,
    centerAlpha = 255,

    -- Neutral/unowned color.
    neutralColor = 40,

    -- Explicit gang colors. KTS is red for testing.
    gangColors = {
        kts = 1
    },

    -- Label style.
    labelPrefix = 'Block',
    showOwnerInLabel = true,

    -- If true, players see all blocks. If false, only owned blocks are shown.
    showUnownedBlocks = true
}


Config.GangCreator = {
    enabled = true,

    -- Uses the existing admin ACE from Config.AdminAce.
    command = 'creategang',
    alias = 'gangcreator',

    -- Defaults used by quick creation and the NUI form.
    defaults = {
        bossGrade = 4,
        bossMinGrade = 4,
        stashMinGrade = 1,
        stashSlots = 100,
        stashWeight = 500000,
        captureDurationSeconds = 600,
        captureCooldownSeconds = 1200,
        captureMinGangMembersOnline = 2,
        captureRequiredGrade = 2,
        blockRadius = 75.0,
        blockMapWidth = 100.0,
        blockMapHeight = 100.0,
        protectionMinGrade = 3,
        protectionAmount = 15000,
        protectionIntervalSeconds = 86400,
        traphouseRadius = 35.0
    }
}
