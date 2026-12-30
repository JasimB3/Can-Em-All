--!strict

local Catalog = require(game:GetService("ReplicatedStorage").FactoryShared.PetCatalog)

export type Stack = { count: number, equipped: number, locked: boolean, favorite: boolean }
export type Data = { stacks: { [string]: Stack }, crates: { [string]: number }, seconds: number, slotLimit: number }

local Data = {}
local maxCount = 1000000
local function validCount(value: any): boolean
	return typeof(value) == "number" and value >= 0 and value <= maxCount and value % 1 == 0
end

function Data.new(): Data
	return { stacks = {}, crates = {}, seconds = 0, slotLimit = Catalog.Slots }
end

function Data.read(raw: any): Data?
	if raw == nil then return Data.new() end
	if typeof(raw) ~= "table" or typeof(raw.stacks) ~= "table" or typeof(raw.crates) ~= "table"
		or typeof(raw.seconds) ~= "number" or not (raw.seconds >= 0 and raw.seconds <= maxCount) then return nil end
	local record = Data.new()
	record.seconds = raw.seconds
	local slots = 0
	for key, stack in raw.stacks do
		if not Catalog.decode(key) or typeof(stack) ~= "table" or not validCount(stack.count)
			or not validCount(stack.equipped) or stack.equipped > stack.count
			or typeof(stack.locked) ~= "boolean" or typeof(stack.favorite) ~= "boolean" then return nil end
		slots += stack.equipped
		record.stacks[key] = { count = stack.count, equipped = stack.equipped, locked = stack.locked, favorite = stack.favorite }
	end
	local limit = raw.slotLimit or Catalog.Slots
	if not validCount(limit) or limit < Catalog.Slots or limit > Catalog.Slots + 2 or slots > limit then return nil end
	record.slotLimit = limit
	for key, count in raw.crates do
		local tier = if typeof(key) == "string" then tonumber(key) else nil
		if not tier or tostring(tier) ~= key or not Catalog.Tiers[tier]
			or not validCount(count) then return nil end
		record.crates[key] = count
	end
	return record
end

return Data
