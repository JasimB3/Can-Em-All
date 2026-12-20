--!strict

local Catalog = require(game:GetService("ReplicatedStorage").FactoryShared.CreatureVariants)
local Product = require(game:GetService("ReplicatedStorage").FactoryShared.ProductVariants)
local Common = require(script.Parent.Config.Creatures)

export type Counts = { [string]: number }
local Variants = {}
Variants.order = Product.Order

function Variants.id(value: unknown): string
	return if typeof(value) == "string" and Product.valid(value) then value else "common"
end

function Variants.color(id: string): Color3
	local variant = Catalog.ById[Product.base(id)]
	local color = if variant and variant.color then variant.color else Common.Color
	return if Product.isShiny(id) then color:Lerp(Color3.fromRGB(255, 240, 181), 0.35) else color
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

function Variants.nextId(counts: Counts): string
	for _, id in Variants.order do
		if (counts[id] or 0) > 0 then return id end
	end
	error("Missing variant for queued resource")
end

function Variants.takeOne(counts: Counts): string
	local id = Variants.nextId(counts)
	local count = counts[id]
	counts[id] = if count > 1 then count - 1 else nil
	return id
end

function Variants.legacy(amount: number, counts: Counts?): Counts
	return if counts then table.clone(counts) else if amount > 0 then { common = amount } else {}
end

return Variants
