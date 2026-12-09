--!strict

export type Node = {
	id: string,
	name: string,
	description: string,
	price: number,
	effects: { [string]: number },
	requires: { string },
	position: Vector2,
	branch: string,
}

local branches = {
	{ id = "Combat", color = Color3.fromRGB(226, 117, 109) },
	{ id = "Vacuum", color = Color3.fromRGB(94, 195, 225) },
	{ id = "Creatures", color = Color3.fromRGB(126, 208, 141) },
	{ id = "Factory", color = Color3.fromRGB(235, 170, 87) },
	{ id = "Economy", color = Color3.fromRGB(201, 154, 243) },
}
type Stat = { label: string, unit: string, shared: boolean? }
local stats: { [string]: Stat } = table.freeze({
	MeleeDamage = { label = "Melee damage", unit = " damage" },
	MeleeRange = { label = "Melee reach", unit = " studs" },
	MeleeCooldown = { label = "Swing cooldown", unit = " s" },
	VacuumRange = { label = "Vacuum range", unit = " studs" },
	SuctionSpeed = { label = "Suction speed", unit = " studs/s" },
	CollectionRate = { label = "Collection rate", unit = " units/s" },
	StorageCapacity = { label = "Storage capacity", unit = " units" },
	SpawnRate = { label = "Shared creature spawn rate", unit = " creatures/s", shared = true },
	Population = { label = "Shared creature cap", unit = " creatures", shared = true },
	DropUnits = { label = "Drops from your kills", unit = " units" },
	ProcessRate = { label = "Processing rate for your batches", unit = " cans/s" },
	BeltSpeed = { label = "Shared conveyor speed", unit = " studs/s", shared = true },
	QueueCapacity = { label = "Shared processor queue", unit = " units", shared = true },
	DepositRange = { label = "Deposit reach", unit = " studs" },
	CanValue = { label = "Base sale value", unit = " dollars/can" },
	SaleBonus = { label = "Sale bonus", unit = " percentage points" },
})

local list: { Node } = {}
local byId: { [string]: Node } = {}
local function add(branch: string, id: string, name: string, description: string, price: number,
	x: number, y: number, requires: { string }, effects: { [string]: number })
	local node = table.freeze({
		branch = branch, id = id, name = name, description = description, price = price,
		position = Vector2.new(x, y), requires = table.freeze(requires), effects = table.freeze(effects),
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

add("Vacuum", "wide_nozzle", "Wide Nozzle", "Pick up drops across a wider area.", 15, 120, 350, {}, { VacuumRange = 4 })
add("Vacuum", "large_tank", "Large Tank", "Carry more resources each trip.", 35, 338, 305, { "wide_nozzle" }, { StorageCapacity = 12 })
add("Vacuum", "fast_impeller", "Fast Impeller", "Pull resources toward the nozzle faster.", 40, 338, 395, { "wide_nozzle" }, { SuctionSpeed = 12 })
add("Vacuum", "dual_intake", "Dual Intake", "Start collecting more drops per second.", 80, 556, 305, { "large_tank" }, { CollectionRate = 4 })
add("Vacuum", "field_vacuum", "Field Vacuum", "Extend pickup range and storage.", 150, 774, 350, { "dual_intake", "fast_impeller" }, { VacuumRange = 4, StorageCapacity = 18 })

add("Creatures", "lure", "Creature Lure", "Refill the shared arena faster.", 20, 120, 570, {}, { SpawnRate = 1 })
add("Creatures", "habitat", "Expanded Habitat", "Allow more creatures in the shared arena.", 45, 338, 525, { "lure" }, { Population = 12 })
add("Creatures", "rich_drops", "Rich Drops", "Creatures you defeat drop extra resources.", 55, 338, 615, { "lure" }, { DropUnits = 1 })
add("Creatures", "strong_lure", "Strong Lure", "Increase the shared refill rate again.", 90, 556, 525, { "habitat" }, { SpawnRate = 2 })
add("Creatures", "thriving_arena", "Thriving Arena", "Increase the shared cap and your drop yield.", 175, 774, 570, { "strong_lure", "rich_drops" }, { Population = 18, DropUnits = 1 })

add("Factory", "tuned_press", "Tuned Press", "Process your batches faster.", 20, 120, 790, {}, { ProcessRate = 1 })
add("Factory", "fast_belt", "Fast Belt", "Move every can faster on the shared belt.", 45, 338, 745, { "tuned_press" }, { BeltSpeed = 3 })
add("Factory", "loading_chute", "Loading Chute", "Reach the intake from farther away.", 35, 338, 835, { "tuned_press" }, { DepositRange = 3 })
add("Factory", "buffer_hopper", "Buffer Hopper", "Increase the shared processor queue limit.", 70, 556, 745, { "fast_belt" }, { QueueCapacity = 60 })
add("Factory", "production_line", "Production Line", "Accelerate your processing and the shared belt.", 155, 774, 790, { "buffer_hopper", "loading_chute" }, { ProcessRate = 2, BeltSpeed = 4 })

add("Economy", "better_labels", "Better Labels", "Raise the base price of your cans.", 15, 120, 1010, {}, { CanValue = 1 })
add("Economy", "sales_contract", "Sales Contract", "Add a percentage bonus to your sales.", 40, 338, 965, { "better_labels" }, { SaleBonus = 20 })
add("Economy", "premium_stock", "Premium Stock", "Earn a higher base price per can.", 50, 338, 1055, { "better_labels" }, { CanValue = 2 })
add("Economy", "regional_deal", "Regional Deal", "Increase your percentage sale bonus.", 90, 556, 965, { "sales_contract" }, { SaleBonus = 25 })
add("Economy", "market_leader", "Market Leader", "Increase both base price and the percentage bonus.", 180, 774, 1010, { "regional_deal", "premium_stock" }, { CanValue = 2, SaleBonus = 30 })

return table.freeze({
	Branches = table.freeze(branches),
	Stats = stats,
	List = table.freeze(list),
	ById = table.freeze(byId),
})
