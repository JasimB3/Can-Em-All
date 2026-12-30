--!strict

type Perk = { name: string, cost: number, description: string, startingMoney: number, requires: string?, prestige: number?, effects: { [string]: number } }
local perks: { [string]: Perk } = {
	starting_funds = table.freeze({ name = "Starting Funds", cost = 1, description = "Start future factories with $150.", startingMoney = 150, effects = {} }),
	sale_dividend = table.freeze({ name = "Sale Dividend", cost = 2, description = "Permanently add 10 percentage points to the can sale bonus.", startingMoney = 0, effects = { SaleBonus = 10 } }),
	veteran_armory = { name = "Veteran Armory", cost = 1, description = "+6% weapon damage.", startingMoney = 0, effects = { WeaponPower = 6 } },
	recovery = { name = "Recovery Training", cost = 1, description = "+10 maximum health and +0.5 health regeneration per second.", startingMoney = 0, effects = { MaxHealth = 10, HealthRegen = 0.5 } },
	field_storage = { name = "Field Storage", cost = 1, description = "+8 handheld storage capacity.", startingMoney = 0, effects = { StorageCapacity = 8 } },
	press_operator = { name = "Press Operator", cost = 2, description = "+0.4 manual cans per second.", startingMoney = 0, requires = "starting_funds", prestige = 2, effects = { ProcessRate = 0.4 } },
	dispatch_tech = { name = "Dispatch Tech", cost = 2, description = "Faster automated transport and processing.", startingMoney = 0, requires = "press_operator", prestige = 3, effects = { TransportRate = 0.5, AutoProcessRate = 0.4 } },
	prism_license = { name = "Prism License", cost = 2, description = "Improve shiny odds and shiny production speed.", startingMoney = 0, requires = "sale_dividend", prestige = 3, effects = { ShinyChance = 1, ShinyProcess = 18 } },
	contingency = { name = "Contingency Stock", cost = 2, description = "Begin future factories with an additional $320 and a larger processor queue.", startingMoney = 320, requires = "starting_funds", prestige = 3, effects = { QueueCapacity = 25 } },
	freight_buffer = { name = "Freight Buffer", cost = 2, description = "Store more hopper stock and buffer more work on automatic lines.", startingMoney = 0, requires = "dispatch_tech", prestige = 4, effects = { HopperCapacity = 12, AutoQueueCapacity = 10 } },
	starter_route = { name = "Starter Dispatch", cost = 2, description = "Start with $220 and move manual belts faster.", startingMoney = 220, requires = "starting_funds", prestige = 2, effects = { BeltSpeed = 2 } },
	recovery_drills = { name = "Recovery Drills", cost = 2, description = "Reduce dash cooldown and strengthen health regeneration.", startingMoney = 0, requires = "recovery", prestige = 3, effects = { DashCooldown = -0.15, HealthRegen = 0.8 } },
	insulated_vacuum = { name = "Insulated Vacuum", cost = 2, description = "Collect crystals from farther away and carry more.", startingMoney = 0, requires = "field_storage", prestige = 3, effects = { VacuumRange = 3, StorageCapacity = 6 } },
	boss_certification = { name = "Boss Certification", cost = 2, description = "+8% boss damage and +8% boss resistance.", startingMoney = 0, requires = "veteran_armory", prestige = 2, effects = { BossDamage = 8, BossResistance = 8 } },
}
for _, perk in perks do if not table.isfrozen(perk) then table.freeze(perk) end end

return table.freeze({
	FirstRequirement = 3500,
	RequirementGrowth = 1.6,
	Reward = 1,
	MaxPrestiges = 30,
	Order = table.freeze({ "starting_funds", "sale_dividend", "veteran_armory", "recovery", "field_storage", "press_operator", "dispatch_tech", "prism_license", "boss_certification", "contingency", "freight_buffer", "starter_route", "recovery_drills", "insulated_vacuum" }),
	Perks = table.freeze(perks),
})
