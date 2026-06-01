CREATE TABLE IF NOT EXISTS `creally_gang_data` (
    `name` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `color` VARCHAR(32) DEFAULT NULL,
    `rep` INT NOT NULL DEFAULT 0,
    `balance` INT NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `creally_gang_logs` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `gang` VARCHAR(64) NOT NULL,
    `actor_citizenid` VARCHAR(64) DEFAULT NULL,
    `action` VARCHAR(64) NOT NULL,
    `message` TEXT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    INDEX `idx_gang_created` (`gang`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `creally_turfs` (
    `name` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `owner_gang` VARCHAR(64) DEFAULT NULL,
    `influence` LONGTEXT DEFAULT NULL,
    `last_payout` INT UNSIGNED NOT NULL DEFAULT 0,
    `last_capture` INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `creally_turf_events` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `turf` VARCHAR(64) NOT NULL,
    `gang` VARCHAR(64) DEFAULT NULL,
    `actor_citizenid` VARCHAR(64) DEFAULT NULL,
    `event_type` VARCHAR(64) NOT NULL,
    `amount` INT NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    INDEX `idx_turf_created` (`turf`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `creally_gang_upgrades` (
    `gang` VARCHAR(64) NOT NULL,
    `upgrade` VARCHAR(64) NOT NULL,
    `level` INT NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`gang`, `upgrade`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `creally_gang_wars` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `attacker` VARCHAR(64) NOT NULL,
    `defender` VARCHAR(64) NOT NULL,
    `attacker_score` INT NOT NULL DEFAULT 0,
    `defender_score` INT NOT NULL DEFAULT 0,
    `status` VARCHAR(32) NOT NULL DEFAULT 'active',
    `started_at` INT UNSIGNED NOT NULL,
    `ends_at` INT UNSIGNED NOT NULL,
    `ended_at` INT UNSIGNED DEFAULT NULL,
    PRIMARY KEY (`id`),
    INDEX `idx_status_ends` (`status`, `ends_at`),
    INDEX `idx_attacker_defender` (`attacker`, `defender`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `creally_gang_war_events` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `war_id` INT NOT NULL,
    `gang` VARCHAR(64) NOT NULL,
    `actor_citizenid` VARCHAR(64) DEFAULT NULL,
    `event_type` VARCHAR(64) NOT NULL,
    `points` INT NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    INDEX `idx_war_created` (`war_id`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `creally_protection_money` (
    `turf` VARCHAR(64) NOT NULL,
    `gang` VARCHAR(64) NOT NULL,
    `available` INT NOT NULL DEFAULT 0,
    `last_accrual` INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (`turf`, `gang`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `creally_gang_tags` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `tag_spot` VARCHAR(64) NOT NULL,
    `turf` VARCHAR(64) NOT NULL,
    `gang` VARCHAR(64) NOT NULL,
    `actor_citizenid` VARCHAR(64) DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    INDEX `idx_tag_turf_created` (`turf`, `created_at`),
    INDEX `idx_tag_gang_created` (`gang`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `creally_traphouse_logs` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `house` VARCHAR(64) NOT NULL,
    `gang` VARCHAR(64) NOT NULL,
    `actor_citizenid` VARCHAR(64) DEFAULT NULL,
    `action` VARCHAR(64) NOT NULL,
    `message` TEXT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    INDEX `idx_house_created` (`house`, `created_at`),
    INDEX `idx_gang_created` (`gang`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `creally_gang_relations` (
    `gang` VARCHAR(64) NOT NULL,
    `target_gang` VARCHAR(64) NOT NULL,
    `relation` VARCHAR(32) NOT NULL DEFAULT 'neutral',
    `updated_by` VARCHAR(64) DEFAULT NULL,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`gang`, `target_gang`),
    INDEX `idx_target_relation` (`target_gang`, `relation`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `creally_gang_member_stats` (
    `citizenid` VARCHAR(64) NOT NULL,
    `gang` VARCHAR(64) NOT NULL,
    `display_name` VARCHAR(128) DEFAULT NULL,
    `rival_kills` INT NOT NULL DEFAULT 0,
    `drug_sales` INT NOT NULL DEFAULT 0,
    `drugs_sold` INT NOT NULL DEFAULT 0,
    `blocks_taken` INT NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`, `gang`),
    INDEX `idx_gang_score` (`gang`, `rival_kills`, `drugs_sold`, `blocks_taken`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `creally_created_gangs` (
    `name` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `payload` LONGTEXT NOT NULL,
    `created_by` VARCHAR(64) DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
