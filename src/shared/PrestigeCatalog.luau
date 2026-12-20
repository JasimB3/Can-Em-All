--!strict

type Perk = { name: string, cost: number, description: string, startingMoney: number, effects: { [string]: number } }
local perks: { [string]: Perk } = {
	starting_funds = table.freeze({ name = "Starting Funds", cost = 1, description = "Start future factories with $150.", startingMoney = 150, effects = {} }),
	sale_dividend = table.freeze({ name = "Sale Dividend", cost = 2, description = "Permanently add 10 percentage points to the can sale bonus.", startingMoney = 0, effects = { SaleBonus = 10 } }),
}

return table.freeze({
	FirstRequirement = 3500,
	RequirementGrowth = 1.6,
	Reward = 1,
	MaxPrestiges = 30,
	Perks = table.freeze(perks),
})
