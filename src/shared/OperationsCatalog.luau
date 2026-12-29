--!strict
local Catalog = {}
Catalog.Difficulties = {
	normal = { label = "Normal", rooms = 5, rank = 1, tokens = 2 },
	hard = { label = "Hard", rooms = 6, rank = 2, tokens = 3 },
	nightmare = { label = "Nightmare", rooms = 8, rank = 3, tokens = 4 },
}
Catalog.DifficultyOrder = { "normal", "hard", "nightmare" }
local themes = {
	factory = { customer = "Sorting Dispatch", first = "common", second = "fast", third = "heavy" },
	frozen = { customer = "Cold Chain Logistics", first = "frozen_1", second = "frozen_2", third = "frozen_3" },
	volcanic = { customer = "Foundry Freight", first = "volcanic_1", second = "volcanic_2", third = "volcanic_3" },
	mutant = { customer = "Lab Sample Services", first = "mutant_1", second = "mutant_2", third = "mutant_3" },
	orbital = { customer = "Orbital Cargo", first = "orbital_1", second = "orbital_2", third = "orbital_3" },
}
export type Order = { name: string, customer: string, needs: { [string]: number }, reward: number, mastery: number }
local orders: { [string]: { [string]: Order } } = {}
for biome, theme in themes do
	local tier = table.find({ "factory", "frozen", "volcanic", "mutant", "orbital" }, biome) or 1
	orders[biome] = {
		standard = { name = "Mixed shipment", customer = theme.customer,
			needs = { [theme.first] = 4, [theme.second] = 3 }, reward = 110 + tier * 25, mastery = 0 },
		bulk = { name = "Bulk shipment", customer = theme.customer,
			needs = { [theme.third] = 8 }, reward = 140 + tier * 38, mastery = 1 },
		premium = { name = "Premium samples", customer = theme.customer,
			needs = { [theme.third] = 3, ["shiny_" .. theme.first] = 2 }, reward = 200 + tier * 55, mastery = 3 },
	}
end
Catalog.Orders = orders
Catalog.OrderKeys = { "standard", "bulk", "premium" }
Catalog.MasteredOrders = 5
return table.freeze(Catalog)
