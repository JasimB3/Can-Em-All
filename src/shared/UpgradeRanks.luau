--!strict

export type Series = {
	id: string, branch: string, name: string, description: string, stat: string,
	price: number, growth: number, increment: number, ranks: number,
	x: number, y: number, requires: { string },
}

local series: { Series } = {
	{ id = "collection_reach", branch = "Vacuum", name = "Collection Reach", description = "Extend the hand vacuum pickup range.", stat = "VacuumRange", price = 170, growth = 1.8, increment = 2, ranks = 2, x = 990, y = 305, requires = { "field_vacuum" } },
	{ id = "intake_motor", branch = "Vacuum", name = "Intake Motor", description = "Draw crystals in more quickly.", stat = "SuctionSpeed", price = 145, growth = 1.8, increment = 8, ranks = 2, x = 990, y = 395, requires = { "fast_impeller" } },
	{ id = "storage_bank", branch = "Vacuum", name = "Storage Bank", description = "Increase handheld storage capacity.", stat = "StorageCapacity", price = 155, growth = 1.8, increment = 8, ranks = 2, x = 1426, y = 350, requires = { "field_vacuum" } },
	{ id = "arena_refill", branch = "Creatures", name = "Arena Refill", description = "Increase the slime spawn rate.", stat = "SpawnRate", price = 190, growth = 1.8, increment = 0.6, ranks = 2, x = 1880, y = 655, requires = { "thriving_arena" } },
	{ id = "press_drive", branch = "Factory", name = "Press Drive", description = "Increase manual press output.", stat = "ProcessRate", price = 185, growth = 1.8, increment = 0.65, ranks = 2, x = 1208, y = 745, requires = { "production_line" } },
	{ id = "belt_drive", branch = "Factory", name = "Belt Drive", description = "Move cans faster on the manual conveyor.", stat = "BeltSpeed", price = 185, growth = 1.8, increment = 1.5, ranks = 2, x = 1208, y = 835, requires = { "production_line" } },
	{ id = "dispatch_contract", branch = "Economy", name = "Dispatch Contract", description = "Raise the base sale value per can.", stat = "CanValue", price = 275, growth = 1.8, increment = 1, ranks = 2, x = 1208, y = 1010, requires = { "market_leader" } },
	{ id = "turret_power", branch = "Automation", name = "Turret Power", description = "Increase the turret damage per shot.", stat = "TurretDamage", price = 165, growth = 1.8, increment = 4, ranks = 2, x = 1426, y = 1185, requires = { "turret_calibration" } },
	{ id = "turret_cycle", branch = "Automation", name = "Turret Cycle", description = "Increase the turret fire rate.", stat = "TurretRate", price = 180, growth = 1.8, increment = 0.35, ranks = 2, x = 1426, y = 1275, requires = { "turret_calibration" } },
	{ id = "auto_buffer", branch = "Automation", name = "Auto Buffer", description = "Increase each automatic press queue capacity.", stat = "AutoQueueCapacity", price = 260, growth = 1.8, increment = 6, ranks = 2, x = 1862, y = 1230, requires = { "auto_press_tuning" } },
	{ id = "armory_power", branch = "Combat", name = "Armory Power", description = "Increase damage with every equipped weapon.", stat = "WeaponPower", price = 85, growth = 1.7, increment = 10, ranks = 3, x = 1880, y = 85, requires = { "honed_edge" } },
	{ id = "weapon_cycle", branch = "Combat", name = "Weapon Cycle", description = "Increase weapon attack frequency.", stat = "AttackSpeed", price = 100, growth = 1.7, increment = 8, ranks = 3, x = 1880, y = 175, requires = { "quick_grip" } },
	{ id = "precision", branch = "Combat", name = "Precision", description = "Improve the chance of a critical weapon hit.", stat = "CriticalChance", price = 115, growth = 1.7, increment = 5, ranks = 3, x = 2540, y = 85, requires = { "armory_power_1" } },
	{ id = "critical_force", branch = "Combat", name = "Critical Force", description = "Increase damage from critical weapon hits.", stat = "CriticalPower", price = 130, growth = 1.7, increment = 15, ranks = 3, x = 2540, y = 175, requires = { "precision_1" } },
	{ id = "durability", branch = "Survival", name = "Durability", description = "Increase maximum health.", stat = "MaxHealth", price = 45, growth = 1.65, increment = 15, ranks = 3, x = 120, y = 1430, requires = {} },
	{ id = "recovery", branch = "Survival", name = "Recovery", description = "Recover health more quickly after avoiding damage.", stat = "HealthRegen", price = 55, growth = 1.65, increment = 2, ranks = 3, x = 120, y = 1520, requires = { "durability_1" } },
	{ id = "stride", branch = "Survival", name = "Stride", description = "Increase walking speed.", stat = "WalkSpeed", price = 60, growth = 1.65, increment = 1.5, ranks = 3, x = 120, y = 1610, requires = { "durability_1" } },
	{ id = "resistance", branch = "Survival", name = "Resistance", description = "Reduce damage from slime attacks.", stat = "Resistance", price = 85, growth = 1.65, increment = 7, ranks = 3, x = 120, y = 1700, requires = { "recovery_1" } },
	{ id = "dodge_recovery", branch = "Survival", name = "Dodge Recovery", description = "Shorten the wait between dodges.", stat = "DashCooldown", price = 90, growth = 1.65, increment = -0.25, ranks = 3, x = 120, y = 1790, requires = { "stride_1", "quick_grip" } },
}

return table.freeze(series)
