--!strict
export type Ability = { name: string, cooldown: number, duration: number, branch: string, prerequisite: string, effects: { [string]: number }? }
local definitions: { [string]: Ability } = {
	phase_dash = { name = "Phase Dash", cooldown = 14, duration = 0.65, branch = "Survival", prerequisite = "durability_1" },
	overdrive = { name = "Overdrive", cooldown = 32, duration = 7, branch = "Combat", prerequisite = "quick_grip", effects = { AttackSpeed = 30 } },
	shockwave = { name = "Shockwave", cooldown = 19, duration = 0, branch = "Combat", prerequisite = "finishing_cut" },
	gravity_bomb = { name = "Gravity Bomb", cooldown = 28, duration = 0, branch = "Combat", prerequisite = "armory_power_1" },
	energy_shield = { name = "Energy Shield", cooldown = 27, duration = 5, branch = "Survival", prerequisite = "durability_1" },
	nano_repair = { name = "Nano Repair", cooldown = 34, duration = 0, branch = "Survival", prerequisite = "durability_1" },
	time_distortion = { name = "Time Distortion", cooldown = 32, duration = 5, branch = "Combat", prerequisite = "finishing_cut" },
	emergency_collection = { name = "Emergency Collection", cooldown = 20, duration = 5, branch = "Vacuum", prerequisite = "dual_intake", effects = { VacuumRange = 9, CollectionRate = 8, SuctionSpeed = 15 } },
	factory_overclock = { name = "Factory Overclock", cooldown = 38, duration = 10, branch = "Factory", prerequisite = "tuned_press", effects = { ProcessRate = 2, AutoProcessRate = 1.5 } },
	turret_barrage = { name = "Turret Barrage", cooldown = 34, duration = 8, branch = "Automation", prerequisite = "turret_calibration", effects = { TurretRate = 1.4, TurretDamage = 5 } },
}

return table.freeze(definitions)
