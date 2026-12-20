--!strict

local Catalog = require(game:GetService("ReplicatedStorage").FactoryShared.CreatureVariants)
local Common = require(script.Parent.Config.Creatures)

export type Counts = { [string]: number }
local Variants = {}
Variants.order = Catalog.Order

function Variants.id(value: unknown): string
	return if typeof(value) == "string" and Catalog.ById[value] then value else "common"
end

function Variants.color(id: string): Color3
	local variant = Catalog.ById[id]
	return if variant and variant.color then variant.color else Common.Color
end

function Variants.credit(counts: Counts, id: string, amount: number)
	if amount > 0 then counts[id] = (counts[id] or 0) + amount end
end

function Variants.merge(target: Counts, source: Counts)
	for id, amount in source do Variants.credit(target, id, amount) end
end

function Variants.take(counts: Counts, amount: number): Counts
	local taken: Counts = {}
	for _, id in Variants.order do
		local available = counts[id] or 0
		local count = math.min(available, amount)
		if count > 0 then
			taken[id] = count
			counts[id] = if available > count then available - count else nil
			amount -= count
			if amount == 0 then break end
		end
	end
	assert(amount == 0, "Variant counts must cover the resource total")
	return taken
end

function Variants.takeOne(counts: Counts): string
	for _, id in Variants.order do
		local count = counts[id]
		if count and count > 0 then
			counts[id] = if count > 1 then count - 1 else nil
			return id
		end
	end
	error("Missing variant for queued resource")
end

function Variants.legacy(amount: number, counts: Counts?): Counts
	return if counts then table.clone(counts) else if amount > 0 then { common = amount } else {}
end

return Variants
