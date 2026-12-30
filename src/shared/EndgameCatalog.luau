--!strict

export type Perk = { name: string, cost: number, effects: { [string]: number }, startingMoney: number, requires: string?, description: string? }
local perks: { [string]: Perk } = {
	legacy_harness = { name = "Legacy Harness", description = "Permanently equip one extra pet.", cost = 2, effects = {}, startingMoney = 0, requires = "resilience" },
	expedition_supply = { name = "Expedition Supply", cost = 2, effects = { StorageCapacity = 15, CollectionRate = 2 }, startingMoney = 350, requires = "expedition" },
	rank_foundry = { name = "Ascendant Foundry", cost = 2, effects = { ProcessRate = 1.2, AutoProcessRate = 0.65, ShinyProcess = 12 }, startingMoney = 0, requires = "engineering" },

	expedition = { name = "Expedition Fund", cost = 1, effects = {}, startingMoney = 850 },
	armory = { name = "Ascendant Armory", cost = 1, effects = { WeaponPower = 8 }, startingMoney = 0 },
	resilience = { name = "Resilience", cost = 1, effects = { MaxHealth = 14, HealthRegen = 1 }, startingMoney = 0 },
	dispatch = { name = "Orbital Dispatch", cost = 2, effects = { SaleBonus = 12, BeltSpeed = 2 }, startingMoney = 0, requires = "expedition" },
	engineering = { name = "Engineering", cost = 2, effects = { AutoProcessRate = 0.35, HopperCapacity = 6 }, startingMoney = 0, requires = "dispatch" },
	field_surgeon = { name = "Field Surgeon", cost = 2, effects = { Resistance = 8, DashCooldown = -0.20 }, startingMoney = 0, requires = "resilience" },
	logistics_legacy = { name = "Logistics Legacy", cost = 2, effects = { AutoVacuumRange = 5, AutoQueueCapacity = 14, AutoBeltSpeed = 2 }, startingMoney = 0, requires = "engineering" },
	prism = { name = "Prismatic Legacy", cost = 2, effects = { ShinyChance = 1.5, ShinyProcess = 20 }, startingMoney = 0, requires = "armory" },
}
export type Research = { name: string, description: string, resource: string, amount: number, biome: string, requires: string?, effects: { [string]: number } }
local research: { [string]: Research } = {
	separator = { name = "Crystal Separation", description = "Increase storage and collection rate.", resource = "common", amount = 20, biome = "factory", effects = { StorageCapacity = 6, CollectionRate = 0.5 } },
	cooling = { name = "Refrigerated Processing", description = "Improve both manual and automatic throughput.", resource = "frozen_1", amount = 12, biome = "frozen", requires = "separator", effects = { ProcessRate = 0.4, AutoProcessRate = 0.25 } },
	alloy = { name = "Heat-resistant Drive", description = "Move cans and parcels faster.", resource = "volcanic_1", amount = 15, biome = "volcanic", requires = "cooling", effects = { BeltSpeed = 2, AutoBeltSpeed = 2, TransportSpeed = 3 } },
	isotope = { name = "Mutation Assay", description = "Improve shiny spawn odds and shiny processing.", resource = "mutant_1", amount = 18, biome = "mutant", requires = "alloy", effects = { ShinyChance = 1, ShinyProcess = 15 } },
	precision_filter = { name = "Precision Filter", description = "Increases collection and improves resistance.", resource = "shiny_frozen_1", amount = 5, biome = "frozen", requires = "cooling", effects = { CollectionRate = 1, Resistance = 4 } },
	foundry_pump = { name = "Foundry Pump", description = "Accelerates automatic collection and transport.", resource = "volcanic_3", amount = 18, biome = "volcanic", requires = "alloy", effects = { AutoVacuumRate = 1, TransportRate = 0.4 } },
	plasma_cooling = { name = "Plasma Cooling", description = "Improves shiny processing and the automatic queue.", resource = "orbital_2", amount = 15, biome = "orbital", requires = "reactor", effects = { ShinyProcess = 18, AutoQueueCapacity = 6 } },
	reactor = { name = "Orbital Reactor", description = "Increase hopper space and boost the value of sales.", resource = "orbital_1", amount = 20, biome = "orbital", requires = "isotope", effects = { HopperCapacity = 8, SaleBonus = 10 } },
}
local contracts = {
	first_slime = { name = "First Shift", metric = "kill", amount = 1, money = 25 },
	first_crystal = { name = "Crystal Pickup", metric = "collect", amount = 1, money = 20 },
	first_can = { name = "Off the Line", metric = "sell", amount = 1, money = 35 },
	shiny_run = { name = "Prismatic Run", metric = "shiny_can", amount = 5, money = 125 },
	frozen_batch = { name = "Cold Chain", metric = "frozen_can", amount = 12, money = 180 },
	auto_run = { name = "Second Shift", metric = "auto_can", amount = 25, money = 150 },
	guardian = { name = "Guardian", metric = "boss", amount = 1, money = 225 },
	assist = { name = "Team Player", metric = "event", amount = 1, money = 150 },
}
local paths = {
	balanced = { name = "Balanced", description = "Standard settings.", effects = {} },
	mass = { name = "Mass Production", description = "Faster processing and more storage, with lower sale bonuses.", effects = { ProcessRate = 0.75, StorageCapacity = 8, SaleBonus = -8 } },
	premium = { name = "Premium Manufacturing", description = "Better sale value and shiny processing, with slower standard production.", effects = { SaleBonus = 16, ShinyProcess = 25, ProcessRate = -0.30 } },
	automation = { name = "Automation Engineering", description = "Better turret and automatic collection, with less handheld storage.", effects = { TurretRate = 0.25, AutoVacuumRate = 0.8, StorageCapacity = -4 } },
	manual = { name = "Manual Collection", description = "Stronger handheld vacuum, with slower automatic processing.", effects = { VacuumRange = 3, SuctionSpeed = 5, AutoProcessRate = -0.25 } },
}
return table.freeze({
	Ascension = table.freeze({ Prestige = 4, Biome = "orbital", Upgrades = 12, Perks = 2, Bosses = 1, Reward = 2 }),
	Perks = table.freeze(perks), Research = table.freeze(research), Contracts = table.freeze(contracts), Paths = table.freeze(paths),
	SwitchCost = 125,
})
