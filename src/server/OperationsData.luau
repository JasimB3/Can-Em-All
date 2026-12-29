--!strict
local Shared = game:GetService("ReplicatedStorage").FactoryShared
local Catalog = require(Shared.OperationsCatalog)
local Abilities = require(Shared.AbilityCatalog)
export type Work = { id: string, counts: { [string]: number } }
export type Record = { turns: number, rank: number, best: number }
export type Data = {
	tokens: number, fragments: number, elites: number, bosses: number, mastery: { [string]: number },
	equipped: { [string]: string }, bossRank: { [string]: number }, orders: { [string]: Work }, expeditions: { [string]: Record }, research: boolean,
}
local Data = {}
function Data.new(): Data
	return { tokens = 0, fragments = 0, elites = 0, bosses = 0, mastery = {}, equipped = {}, bossRank = {}, orders = {}, expeditions = {}, research = false }
end
local function valid(value: any, limit: number?): boolean
	return typeof(value) == "number" and value >= 0 and value <= (limit or 1000000) and value % 1 == 0
end
function Data.read(raw: any): Data?
	if raw == nil then return Data.new() end
	if typeof(raw) ~= "table" or not valid(raw.tokens) or not valid(raw.fragments) or not valid(raw.elites)
		or not valid(raw.bosses) or typeof(raw.research) ~= "boolean" or typeof(raw.mastery) ~= "table"
		or typeof(raw.orders) ~= "table" or typeof(raw.expeditions) ~= "table" then return nil end
	local clean = Data.new()
	if raw.equipped ~= nil then
		if typeof(raw.equipped) ~= "table" then return nil end
		for slot, id in raw.equipped do
			if (slot ~= "1" and slot ~= "2") or typeof(id) ~= "string" or not Abilities[id] then return nil end
			clean.equipped[slot] = id
		end
		if clean.equipped["1"] and clean.equipped["1"] == clean.equipped["2"] then return nil end
	end
	if raw.bossRank ~= nil then
		if typeof(raw.bossRank) ~= "table" then return nil end
		for id, level in raw.bossRank do
			if typeof(id) ~= "string" or #id > 25 or not valid(level, 3) then return nil end
			clean.bossRank[id] = level
		end
	end
	clean.tokens, clean.fragments, clean.elites, clean.bosses, clean.research = raw.tokens, raw.fragments, raw.elites, raw.bosses, raw.research
	for biome, points in raw.mastery do
		if not Catalog.Orders[biome] or not valid(points) then return nil end
		clean.mastery[biome] = points
	end
	for biome, order in raw.orders do
		local board = Catalog.Orders[biome]
		if not board or typeof(order) ~= "table" or typeof(order.id) ~= "string" or typeof(order.counts) ~= "table" then return nil end
		local definition = board[order.id]
		if not definition then return nil end
		local counts = {}
		for variant, amount in order.counts do
			local limit = definition.needs[variant]
			if not limit or not valid(amount, limit) then return nil end
			counts[variant] = amount
		end
		clean.orders[biome] = { id = order.id, counts = counts }
	end
	for biome, record in raw.expeditions do
		if not Catalog.Orders[biome] or typeof(record) ~= "table" or not valid(record.turns)
			or not valid(record.rank, 3) or not valid(record.best) then return nil end
		clean.expeditions[biome] = { turns = record.turns, rank = record.rank, best = record.best }
	end
	return clean
end
return Data
