--!strict

local Paths = require(script.Parent.AbilityPaths)
local Abilities = require(script.Parent.AbilityCatalog)
local RankSeries = require(script.Parent.UpgradeRanks)

export type Rank = { family: string, level: number, maximum: number }

export type Unlock = { weapon: string?, variant: string?, machine: string?, ability: string?, benefit: string?, milestone: { attribute: string, minimum: number, label: string }?, weights: { [string]: number }? }

export type Node = {
	id: string,
	name: string,
	description: string,
	price: number,
	effects: { [string]: number },
	requires: { string },
	position: Vector2,
	branch: string,
	unlock: Unlock?,
	rank: Rank?,
	prestige: number?,
	biome: string?,
	ascension: number?,
}

local branches = {
	{ id = "Pets", color = Color3.fromRGB(185, 121, 247) },
	{ id = "Expeditions", color = Color3.fromRGB(145, 134, 245) },
	{ id = "Mutations", color = Color3.fromRGB(235, 111, 204) },
	{ id = "Bosses", color = Color3.fromRGB(229, 157, 83) },
	{ id = "Survival", color = Color3.fromRGB(156, 217, 139) },
	{ id = "Combat", color = Color3.fromRGB(226, 117, 109) },
	{ id = "Vacuum", color = Color3.fromRGB(94, 195, 225) },
	{ id = "Creatures", color = Color3.fromRGB(126, 208, 141) },
	{ id = "Factory", color = Color3.fromRGB(235, 170, 87) },
	{ id = "Economy", color = Color3.fromRGB(201, 154, 243) },
	{ id = "Automation", color = Color3.fromRGB(122, 216, 197) },
}
type Stat = { label: string, unit: string }
local stats: { [string]: Stat } = table.freeze({
	BossDamage = { label = "Boss damage", unit = "%" },
	BossResistance = { label = "Boss damage resistance", unit = "%" },
	BossResources = { label = "Boss victory crystals", unit = " units" },
	BossTokens = { label = "Boss victory tokens", unit = " tokens" },
	WeaponPower = { label = "All weapon damage", unit = "%" },
	AttackSpeed = { label = "Weapon attack frequency", unit = "%" },
	CriticalChance = { label = "Critical hit chance", unit = "%" },
	CriticalPower = { label = "Critical hit damage", unit = "%" },
	MaxHealth = { label = "Maximum health", unit = " HP" },
	HealthRegen = { label = "Health regeneration", unit = " HP/s" },
	WalkSpeed = { label = "Walk speed", unit = " studs/s" },
	Resistance = { label = "Slime damage resistance", unit = "%" },
	DashCooldown = { label = "Dodge cooldown", unit = " s" },
	ShinyChance = { label = "Shiny spawn chance", unit = "%" },
	ShinyProcess = { label = "Shiny can processing speed", unit = "%" },
	MeleeDamage = { label = "Melee damage", unit = " damage" },
	MeleeRange = { label = "Melee reach", unit = " studs" },
	MeleeCooldown = { label = "Swing cooldown", unit = " s" },
	VacuumRange = { label = "Vacuum range", unit = " studs" },
	SuctionSpeed = { label = "Suction speed", unit = " studs/s" },
	CollectionRate = { label = "Collection rate", unit = " units/s" },
	StorageCapacity = { label = "Storage capacity", unit = " units" },
	SpawnRate = { label = "Plot creature spawn rate", unit = " creatures/s" },
	Population = { label = "Plot creature cap", unit = " creatures" },
	DropUnits = { label = "Drops from your kills", unit = " units" },
	ProcessRate = { label = "Processing rate for your batches", unit = " cans/s" },
	BeltSpeed = { label = "Manual conveyor speed", unit = " studs/s" },
	QueueCapacity = { label = "Manual processor queue", unit = " units" },
	DepositRange = { label = "Deposit reach", unit = " studs" },
	CanValue = { label = "Base sale value", unit = " dollars/can" },
	SaleBonus = { label = "Sale bonus", unit = " percentage points" },
	TurretDamage = { label = "Turret damage", unit = " damage" },
	TurretRange = { label = "Turret range", unit = " studs" },
	TurretRate = { label = "Turret fire rate", unit = " shots/s" },
	AutoVacuumRange = { label = "Field vacuum range", unit = " studs" },
	AutoVacuumSpeed = { label = "Field vacuum suction", unit = " studs/s" },
	AutoVacuumRate = { label = "Field vacuum pickup rate", unit = " units/s" },
	HopperCapacity = { label = "Hopper capacity", unit = " units" },
	TransportSpeed = { label = "Transport speed", unit = " studs/s" },
	TransportRate = { label = "Transport dispatch rate", unit = " parcels/s" },
	AutoProcessRate = { label = "Automatic processing rate", unit = " cans/s per processor" },
	AutoQueueCapacity = { label = "Automatic queue capacity", unit = " units per processor" },
	AutoBeltSpeed = { label = "Automatic belt speed", unit = " studs/s" },
})

local list: { Node } = {}
local byId: { [string]: Node } = {}
local function add(branch: string, id: string, name: string, description: string, price: number,
	x: number, y: number, requires: { string }, effects: { [string]: number }, unlock: Unlock?, rank: Rank?, prestige: number?, biome: string?, ascension: number?)
	local node = table.freeze({
		branch = branch, id = id, name = name, description = description, price = price, rank = rank, prestige = prestige, biome = biome, ascension = ascension,
		position = Vector2.new(x, y), requires = table.freeze(requires), effects = table.freeze(effects), unlock = if unlock then table.freeze(unlock) else nil,
	})
	assert(not byId[id], "Duplicate upgrade " .. id)
	byId[id] = node
	table.insert(list, node)
end

add("Combat", "honed_edge", "Honed Edge", "Sharpen the starter sword.", 15, 120, 130, {}, { MeleeDamage = 5 })
add("Combat", "quick_grip", "Quick Grip", "Recover faster between swings.", 35, 338, 85, { "honed_edge" }, { MeleeCooldown = -0.07 })
add("Combat", "long_blade", "Long Blade", "Strike creatures from farther away.", 40, 338, 175, { "honed_edge" }, { MeleeRange = 2 })
add("Combat", "tempered_steel", "Tempered Steel", "Hit harder with a reinforced blade.", 85, 556, 85, { "quick_grip" }, { MeleeDamage = 8 })
add("Combat", "finishing_cut", "Finishing Cut", "Combine added reach with quicker strikes.", 155, 774, 130, { "tempered_steel", "long_blade" }, { MeleeRange = 2, MeleeCooldown = -0.06 })

add("Combat", "wood_bat_license", "Wooden Bat", "Unlock a broad wooden bat for close-range attacks.", 10, 990, 85, {}, {}, { weapon = "wood_bat" })
add("Combat", "metal_bat_license", "Metal Bat", "Unlock a heavier bat with a longer reach.", 35, 1208, 85, { "wood_bat_license", "honed_edge" }, {}, { weapon = "metal_bat" })
add("Combat", "pistol_license", "Pistol", "Unlock a pistol that fires visible projectiles.", 45, 990, 175, { "honed_edge" }, {}, { weapon = "pistol" })
add("Combat", "shotgun_license", "Shotgun", "Unlock a wide burst of short-range pellets.", 85, 1208, 175, { "pistol_license" }, {}, { weapon = "shotgun" })
add("Combat", "machine_gun_license", "Machine Gun", "Unlock rapid fire while the trigger is held.", 120, 1426, 175, { "shotgun_license", "quick_grip" }, {}, { weapon = "machine_gun" })
add("Combat", "rocket_license", "Rocket Launcher", "Unlock slow rockets with a circular splash.", 155, 1426, 85, { "metal_bat_license", "shotgun_license" }, {}, { weapon = "rocket_launcher" })
add("Combat", "laser_license", "Laser Cannon", "Unlock a beam that deals damage while held on a target.", 220, 1644, 130, { "rocket_license", "machine_gun_license" }, {}, { weapon = "laser_cannon" })

add("Vacuum", "wide_nozzle", "Wide Nozzle", "Pick up drops across a wider area.", 15, 120, 350, {}, { VacuumRange = 4 })
add("Vacuum", "large_tank", "Large Tank", "Carry more resources each trip.", 35, 338, 305, { "wide_nozzle" }, { StorageCapacity = 12 })
add("Vacuum", "fast_impeller", "Fast Impeller", "Pull resources toward the nozzle faster.", 40, 338, 395, { "wide_nozzle" }, { SuctionSpeed = 12 })
add("Vacuum", "dual_intake", "Dual Intake", "Start collecting more drops per second.", 80, 556, 305, { "large_tank" }, { CollectionRate = 4 })
add("Vacuum", "field_vacuum", "Field Vacuum", "Extend pickup range and storage.", 150, 774, 350, { "dual_intake", "fast_impeller" }, { VacuumRange = 4, StorageCapacity = 18 })

add("Creatures", "lure", "Creature Lure", "Refill your arena faster.", 20, 120, 570, {}, { SpawnRate = 0.5 })
add("Creatures", "habitat", "Expanded Habitat", "Allow more creatures in your arena.", 45, 338, 525, { "lure" }, { Population = 4 })
add("Creatures", "rich_drops", "Rich Drops", "Creatures you defeat drop extra resources.", 55, 338, 615, { "lure" }, { DropUnits = 1 })
add("Creatures", "strong_lure", "Strong Lure", "Increase your arena refill rate again.", 90, 556, 525, { "habitat" }, { SpawnRate = 1 })
add("Creatures", "thriving_arena", "Thriving Arena", "Increase your plot cap and drop yield.", 175, 774, 570, { "strong_lure", "rich_drops" }, { Population = 6, DropUnits = 1 })

add("Creatures", "fast_sightings", "Fast Sightings", "Add fast creatures to your plot.", 30, 990, 525, { "lure" }, {}, { variant = "fast" })
add("Creatures", "heavy_sightings", "Heavy Sightings", "Add heavy creatures to your plot.", 55, 1208, 525, { "fast_sightings", "habitat" }, {}, { variant = "heavy" })
add("Creatures", "rare_sightings", "Rare Sightings", "Add rare creatures with richer drops.", 70, 990, 615, { "rich_drops" }, {}, { variant = "rare" })
add("Creatures", "giant_sightings", "Giant Sightings", "Add giant creatures with larger resource drops.", 100, 1426, 525, { "heavy_sightings" }, {}, { variant = "giant" })
add("Creatures", "golden_sightings", "Golden Sightings", "Add golden creatures, the highest-yield variant.", 150, 1426, 615, { "rare_sightings", "giant_sightings" }, {}, { variant = "golden" })
add("Creatures", "prismatic_lures", "Prismatic Lures", "Improve the odds of seeing rare and golden creatures.", 190, 1644, 570, { "golden_sightings" }, {}, {
	weights = table.freeze({ rare = 8, golden = 5 }),
})

add("Factory", "tuned_press", "Tuned Press", "Process your batches faster.", 20, 120, 790, {}, { ProcessRate = 1 })
add("Factory", "fast_belt", "Fast Belt", "Move cans faster on your manual belt.", 45, 338, 745, { "tuned_press" }, { BeltSpeed = 3 })
add("Factory", "loading_chute", "Loading Chute", "Reach the intake from farther away.", 35, 338, 835, { "tuned_press" }, { DepositRange = 3 })
add("Factory", "buffer_hopper", "Buffer Hopper", "Increase your manual processor queue limit.", 70, 556, 745, { "fast_belt" }, { QueueCapacity = 60 })
add("Factory", "production_line", "Production Line", "Accelerate your manual processing and conveyor.", 155, 774, 790, { "buffer_hopper", "loading_chute" }, { ProcessRate = 2, BeltSpeed = 4 })

add("Economy", "better_labels", "Better Labels", "Raise the base price of your cans.", 15, 120, 1010, {}, { CanValue = 1 })
add("Economy", "sales_contract", "Sales Contract", "Add a percentage bonus to your sales.", 40, 338, 965, { "better_labels" }, { SaleBonus = 20 })
add("Economy", "premium_stock", "Premium Stock", "Earn a higher base price per can.", 50, 338, 1055, { "better_labels" }, { CanValue = 2 })
add("Economy", "regional_deal", "Regional Deal", "Increase your percentage sale bonus.", 90, 556, 965, { "sales_contract" }, { SaleBonus = 25 })
add("Economy", "market_leader", "Market Leader", "Increase both base price and the percentage bonus.", 180, 774, 1010, { "regional_deal", "premium_stock" }, { CanValue = 2, SaleBonus = 30 })

add("Automation", "auto_turret", "Automatic Turret", "Deploy a turret in the arena that attacks creatures for you.", 45, 120, 1230, {}, {}, { machine = "turret" })
add("Automation", "auto_vacuum", "Field Vacuum", "Collect nearby drops into your automation hopper.", 70, 338, 1185, { "auto_turret" }, {}, { machine = "vacuum" })
add("Automation", "turret_calibration", "Turret Calibration", "Improve your turret's damage, range, and fire rate.", 100, 338, 1275, { "auto_turret" }, { TurretDamage = 7, TurretRange = 6, TurretRate = 0.8 })
add("Automation", "auto_transport", "Resource Transport", "Send hopper resources to unlocked automatic processors.", 90, 556, 1185, { "auto_vacuum" }, {}, { machine = "transport" })
add("Automation", "larger_hopper", "Larger Hopper", "Expand hopper space and improve field suction.", 110, 556, 1275, { "auto_vacuum" }, { HopperCapacity = 18, AutoVacuumRange = 6, AutoVacuumSpeed = 12, AutoVacuumRate = 1.5 })
add("Automation", "auto_processor", "Automatic Processor", "Open the first processor and sell its cans automatically.", 125, 774, 1185, { "auto_transport" }, {}, { machine = "processor" })
add("Automation", "fast_dispatch", "Fast Dispatch", "Move more parcels through the transport lanes.", 160, 774, 1275, { "auto_transport", "larger_hopper" }, { TransportSpeed = 8, TransportRate = 1.2 })
add("Automation", "parallel_processor", "Parallel Processors", "Install a second processor with its own conveyor.", 195, 992, 1185, { "auto_processor" }, {}, { machine = "parallel" })
add("Automation", "auto_press_tuning", "Press Tuning", "Increase each automatic line's production, queue, and belt speed.", 230, 1210, 1230, { "parallel_processor", "fast_dispatch" }, { AutoProcessRate = 1.6, AutoQueueCapacity = 12, AutoBeltSpeed = 4 })

add("Creatures", "shiny_lure", "Shiny Lure", "Increase the chance of shiny slimes in your plot.", 240, 1880, 570, { "prismatic_lures" }, { ShinyChance = 2 })
add("Factory", "shiny_press", "Shiny Press", "Process shiny crystals faster while keeping their variant.", 265, 990, 790, { "production_line", "shiny_lure" }, { ShinyProcess = 35 })

add("Economy", "prestige_trade", "Veteran Trade", "Increase the base sale value of every can.", 550, 990, 1010, { "market_leader" }, { CanValue = 2 }, nil, nil, 1)

add("Bosses", "boss_training", "Boss Training", "Deal more boss damage within your contribution cap.", 175, 120, 1990, { "armory_power_1" }, { BossDamage = 12 })
add("Bosses", "boss_guard", "Boss Guard", "Reduce damage taken from boss abilities.", 220, 338, 1950, { "boss_training", "durability_1" }, { BossResistance = 12 })
add("Bosses", "boss_salvage", "Boss Salvage", "Earn extra crystals for qualifying victories.", 240, 338, 2040, { "boss_training" }, { BossResources = 4 })
add("Bosses", "boss_contract", "Boss Contract", "Earn one more token for qualifying victories.", 385, 556, 1990, { "boss_guard", "boss_salvage" }, { BossTokens = 1 })

add("Combat", "cryogenic_temper", "Cryogenic Temper", "Improve weapon damage with Frozen Facility research.", 620, 3194, 130, { "finishing_cut" }, { WeaponPower = 12 }, nil, nil, nil, "frozen")
add("Factory", "foundry_press", "Foundry Press", "Process and buffer more materials on the manual line.", 900, 1210, 790, { "production_line" }, { ProcessRate = 2, QueueCapacity = 20 }, nil, nil, nil, "volcanic")
add("Vacuum", "lab_intake", "Lab Intake", "Collect samples from farther away and carry a larger load.", 1200, 3194, 350, { "field_vacuum" }, { VacuumRange = 4, StorageCapacity = 12 }, nil, nil, nil, "mutant")
add("Automation", "orbital_dispatch", "Orbital Dispatch", "Speed up parcel transport and automated belts.", 1700, 1430, 1230, { "auto_press_tuning" }, { TransportSpeed = 8, TransportRate = 1, AutoBeltSpeed = 3 }, nil, nil, nil, "orbital")
add("Economy", "ascended_exports", "Ascended Exports", "Increase revenue from all sold cans.", 2400, 3194, 1010, { "market_leader" }, { SaleBonus = 18 }, nil, nil, nil, nil, 1)

local abilityCoordinates = {
	phase_dash = Vector2.new(3650, 1765), energy_shield = Vector2.new(3870, 1765), nano_repair = Vector2.new(4090, 1765),
	overdrive = Vector2.new(3650, 85), shockwave = Vector2.new(3870, 85), gravity_bomb = Vector2.new(4090, 85),
	time_distortion = Vector2.new(4310, 85), emergency_collection = Vector2.new(3650, 350),
	factory_overclock = Vector2.new(3650, 790), turret_barrage = Vector2.new(3650, 1230),
}
for id, ability in Abilities do
	local position = abilityCoordinates[id]
	local key = "ability_" .. id
	add(ability.branch, key, ability.name, "Unlock and equip this active ability from the Facility Console.", 320,
		position.X, position.Y, { ability.prerequisite }, {}, { ability = id })
	add(ability.branch, key .. "_tuning", ability.name .. " Tuning", "Reduce this ability's cooldown by 20%.", 620,
		position.X, position.Y + 84, { key }, {}, { ability = id })
end
for id, path in Paths do
	local ability = Abilities[id]
	local base = "ability_" .. id
	local position = abilityCoordinates[id]
	for index, perk in path do
		local prerequisite = if index == 5 then { base .. "_path_3", base .. "_path_4" }
			elseif index >= 3 then { base .. "_path_" .. (index - 2) } else { base .. "_tuning" }
		add(ability.branch, base .. "_path_" .. index, perk.name, perk.description, 510 + index * 180,
			position.X + (index % 2) * 48, position.Y + 180 + index * 76, prerequisite, {}, { ability = id })
	end
end
add("Survival", "ability_second_slot", "Second Ability Slot", "Equip an additional active ability.", 900, 4310, 1765,
	{ "ability_phase_dash", "ability_overdrive" }, {}, { ability = "second_slot" }, nil, 1)

add("Expeditions", "expedition_field_kit", "Field Kit", "Improve weapon reach and health recovery after your first expedition.", 450,
	120, 2240, { "ability_phase_dash" }, { MeleeRange = 1.5, HealthRegen = 0.5 },
	{ milestone = { attribute = "ExpeditionRank", minimum = 1, label = "Clear a Normal expedition" } })
add("Expeditions", "expedition_hardened", "Hardened Explorer", "Increase resistance after a Hard clear.", 850,
	338, 2240, { "expedition_field_kit" }, { Resistance = 7 },
	{ milestone = { attribute = "ExpeditionRank", minimum = 2, label = "Clear a Hard expedition" } })
add("Bosses", "challenge_specialist", "Challenge Specialist", "Earn more boss tokens after completing a Hard boss challenge.", 1100,
	775, 1990, { "boss_contract" }, { BossTokens = 1, BossResistance = 6 },
	{ milestone = { attribute = "BossChallengeRank", minimum = 2, label = "Clear a Hard boss challenge" } })
add("Economy", "shipment_foreman", "Shipment Foreman", "Increase your sale bonus after finishing five shipments at the current facility.", 850,
	3650, 1010, { "market_leader" }, { SaleBonus = 7 },
	{ milestone = { attribute = "FactoryMastery", minimum = 5, label = "Complete five shipments at this facility" } })
add("Mutations", "reactive_vessel", "Reactive Vessel", "Strengthen your health and resource capacity after researching Reactive Plating.", 680,
	120, 2440, { "durability_1", "large_tank" }, { MaxHealth = 9, StorageCapacity = 7 },
	{ milestone = { attribute = "MutationResearchComplete", minimum = 1, label = "Research Reactive Plating" } })

-- Each upgrade below feeds an existing production, survival or reward consumer.
add("Survival", "ability_third_slot", "Third Ability Slot", "Equip a third active ability.", 2400, 4530, 1765,
	{ "ability_second_slot", "ability_energy_shield_path_5" }, {}, { ability = "third_slot" }, nil, nil, nil, 1)

local support = {
	{ "Survival", "emergency_padding", "Emergency Padding", "durability_1", "Resistance", 4 },
	{ "Survival", "recovery_station", "Recovery Station", "recovery_2", "HealthRegen", 1 },
	{ "Survival", "quickstep_kit", "Quickstep Kit", "stride_2", "DashCooldown", -0.12 },
	{ "Survival", "pressure_suit", "Pressure Suit", "durability_2", "MaxHealth", 12 },
	{ "Vacuum", "field_intake", "Field Intake", "field_vacuum", "VacuumRange", 3 },
	{ "Vacuum", "pressure_buffer", "Pressure Buffer", "large_tank", "StorageCapacity", 10 },
	{ "Vacuum", "rapid_separation", "Rapid Separation", "dual_intake", "CollectionRate", 2 },
	{ "Creatures", "shiny_sampler", "Shiny Sampler", "shiny_lure", "ShinyChance", 0.7 },
	{ "Factory", "crystal_die", "Crystal Die", "shiny_press", "ShinyProcess", 12 },
	{ "Bosses", "salvage_rig", "Salvage Rig", "boss_salvage", "BossResources", 3 },
	{ "Bosses", "strike_certificate", "Strike Certificate", "boss_contract", "BossDamage", 7 },
	{ "Bosses", "reinforced_suit", "Reinforced Suit", "boss_guard", "BossResistance", 7 },
	{ "Expeditions", "field_vitals", "Field Vitals", "expedition_field_kit", "MaxHealth", 11 },
	{ "Expeditions", "field_pack", "Field Pack", "expedition_field_kit", "StorageCapacity", 8 },
	{ "Expeditions", "vanguard", "Vanguard Training", "expedition_hardened", "WeaponPower", 7 },
	{ "Mutations", "filtered_air", "Filtered Air", "reactive_vessel", "Resistance", 5 },
	{ "Mutations", "mutation_press", "Mutation Press", "reactive_vessel", "ProcessRate", 0.5 },
	{ "Economy", "export_bonus", "Export Bonus", "shipment_foreman", "SaleBonus", 6 },
	{ "Automation", "buffer_control", "Buffer Control", "auto_press_tuning", "AutoQueueCapacity", 10 },
	{ "Automation", "turret_tracking", "Turret Tracking", "turret_calibration", "TurretRange", 4 },
}
for index, entry in support do
	local stat = entry[5] :: string
	local amount = entry[6] :: number
	add(entry[1] :: string, entry[2] :: string, entry[3] :: string,
		string.format("%+.2g %s.", amount, stats[stat].label), 410 + index * 22, 5200 + index * 20, 2000 + index * 40,
		{ entry[4] :: string }, { [stat] = amount })
end
local petProgression = {
	{ "pet_harness", "Companion Harness", "Equip an extra pet.", "rich_drops", 750 },
	{ "pet_combat_bond", "Combat Bond", "Increase buffs from combat pets by 16%.", "pet_harness", 900 },
	{ "pet_factory_bond", "Workshop Bond", "Increase buffs from factory pets by 16%.", "pet_harness", 900 },
	{ "pet_collection_bond", "Collector Bond", "Increase buffs from collection pets by 16%.", "pet_harness", 900 },
	{ "pet_evolution_four", "Evolution Lab IV", "Unlock the fourth pet evolution stage.", "pet_harness", 1200 },
	{ "pet_evolved_bond", "Evolved Bond", "Increase buffs from evolved pets by 12%.", "pet_evolution_four", 1500 },
	{ "pet_evolution_five", "Evolution Lab V", "Unlock the fifth pet evolution stage.", "pet_evolution_four", 2200 },
}
for index, entry in petProgression do
	add("Pets", entry[1] :: string, entry[2] :: string, entry[3] :: string, entry[5] :: number,
		120 + index * 80, 2700, { entry[4] :: string }, {}, { benefit = entry[1] :: string })
end
add("Economy", "parallel_orders", "Parallel Shipments", "Accept a second shipment at the same facility.", 1300, 6450, 1010,
	{ "shipment_foreman" }, {}, { benefit = "parallel_orders" })
add("Economy", "contract_bonus", "Contract bonus", "Increase cash rewards for completed production orders by 12%.", 1600, 6630, 1010,
	{ "parallel_orders" }, {}, { benefit = "contract_bonus" })

for _, series in RankSeries do
	for level = 1, series.ranks do
		local id = series.id .. "_" .. level
		local requirements = if level == 1 then table.clone(series.requires) else { series.id .. "_" .. (level - 1) }
		add(series.branch, id, series.name .. " " .. level, series.description,
			math.floor(series.price * series.growth ^ (level - 1) + 0.5),
			series.x + (level - 1) * 218, series.y, requirements,
			{ [series.stat] = series.increment }, nil,
			table.freeze({ family = series.id, level = level, maximum = series.ranks }))
	end
end

return table.freeze({
	Branches = table.freeze(branches),
	Stats = stats,
	List = table.freeze(list),
	ById = table.freeze(byId),
})
