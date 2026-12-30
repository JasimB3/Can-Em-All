--!strict
export type Upgrade = { name: string, description: string, effect: string, amount: number, stat: string? }
local function perk(name: string, description: string, effect: string, amount: number, stat: string?): Upgrade
	return { name = name, description = description, effect = effect, amount = amount, stat = stat }
end
local function reserve(name: string): Upgrade
	return perk(name, "Store a second use. Spent charges refill one at a time.", "charges", 1)
end
local paths = {
	phase_dash = {
		perk("Long Step", "Increase Phase Dash travel speed by 20%.", "power", 0.2),
		perk("Phase Stability", "Extend protection outside boss fights by 0.20 seconds.", "duration", 0.20),
		perk("Slipstream", "Move 2 studs per second faster for three seconds after phasing.", "stat", 2, "WalkSpeed"),
		perk("Quick Exit", "Reduce the base ability cooldown by another 10%.", "recharge", 0.10),
		reserve("Phase Reserve"),
	},
	overdrive = {
		perk("Sustained Drive", "Extend Overdrive by two seconds.", "duration", 2),
		perk("Accelerated Feed", "Increase the Overdrive fire-rate bonus by 25%.", "power", 0.25),
		perk("Precision Feed", "Add 8 percentage points of crit chance during Overdrive.", "stat", 8, "CriticalChance"),
		perk("Impact Feed", "Add 12 percentage points of crit damage during Overdrive.", "stat", 12, "CriticalPower"),
		reserve("Twin Capacitors"),
	},
	shockwave = {
		perk("Wide Impact", "Increase the Shockwave radius by three studs.", "range", 3),
		perk("Heavy Wave", "Add eight Shockwave damage.", "damage", 8),
		perk("Push Plate", "Push eligible slimes another two studs.", "push", 2),
		perk("Rattled Targets", "Slow targets hit by Shockwave for two seconds.", "duration", 2),
		reserve("Dual Pistons"),
	},
	gravity_bomb = {
		perk("Wide Orbit", "Increase the pull radius by three studs.", "range", 3),
		perk("Dense Core", "Pull enemies two studs farther.", "push", 2),
		perk("Compression Burst", "Deal 12 damage to enemies caught in the pull.", "damage", 12),
		perk("Delayed Release", "Slow affected slimes for two seconds.", "duration", 2),
		reserve("Spare Gravity Core"),
	},
	energy_shield = {
		perk("Layered Plating", "Absorb 12 more points of damage per use.", "damage", 12),
		perk("Long Guard", "Extend the shield by two seconds.", "duration", 2),
		perk("Shield Conditioning", "Gain 8 percentage points of damage resistance while shielded.", "stat", 8, "Resistance"),
		perk("Fast Reset", "Reduce the base cooldown by another 10%.", "recharge", 0.10),
		reserve("Reserve Barrier"),
	},
	nano_repair = {
		perk("Concentrated Repair", "Restore eight more health immediately.", "damage", 8),
		perk("Cleanse", "Remove active slows when Nano Repair fires.", "cleanse", 1),
		perk("Repair Cycle", "Continue healing for four seconds.", "duration", 4),
		perk("Repair Insulation", "Gain 8 percentage points of resistance for three seconds or longer after repair.", "stat", 8, "Resistance"),
		reserve("Backup Nanites"),
	},
	time_distortion = {
		perk("Wide Distortion", "Increase the field radius by three studs.", "range", 3),
		perk("Persistent Field", "Slow eligible slimes for two extra seconds.", "duration", 2),
		perk("Stagger Field", "Delay affected slimes another second before their next attack.", "push", 1),
		perk("Temporal Footing", "Move two studs per second faster during your distortion.", "stat", 2, "WalkSpeed"),
		reserve("Reserve Clock"),
	},
	emergency_collection = {
		perk("Sweep Window", "Extend the collection burst by two seconds.", "duration", 2),
		perk("Suction Burst", "Increase the ability's range, speed and collection bonuses by 25%.", "power", 0.25),
		perk("Buffer Pockets", "Carry six extra crystals during the burst.", "stat", 6, "StorageCapacity"),
		perk("Rapid Reset", "Reduce the base cooldown by another 10%.", "recharge", 0.10),
		reserve("Spare Impeller"),
	},
	factory_overclock = {
		perk("Slow Cooldown", "Extend production overclock by three seconds.", "duration", 3),
		perk("High Output", "Increase the ability's processing bonuses by 25%.", "power", 0.25),
		perk("Belt Synchronizer", "Increase the automatic belt's speed by three studs per second during overclock.", "stat", 3, "AutoBeltSpeed"),
		perk("Shiny Cycle", "Boost shiny processing by 20 percentage points during overclock.", "stat", 20, "ShinyProcess"),
		reserve("Reserve Overclock"),
	},
	turret_barrage = {
		perk("Long Barrage", "Extend barrage by two seconds.", "duration", 2),
		perk("Surge Amplifier", "Increase the ability's turret damage and fire-rate bonuses by 25%.", "power", 0.25),
		perk("Tracking Surge", "Add six studs of turret range during barrage.", "stat", 6, "TurretRange"),
		perk("Field Relay", "Increase automated vacuum pickup by two units per second during barrage.", "stat", 2, "AutoVacuumRate"),
		reserve("Backup Barrage"),
	},
}
return table.freeze(paths)
