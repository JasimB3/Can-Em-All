--!strict

local Creatures = require(script.Parent.CreatureVariants)

local Product = {}
local prefix = "shiny_"
local order = {}
local bases: { [string]: string } = {}
for _, variant in Creatures.Order do
	local shiny = prefix .. variant
	table.insert(order, variant)
	table.insert(order, shiny)
	bases[variant], bases[shiny] = variant, variant
end

Product.Order = table.freeze(order)

function Product.shiny(base: string): string
	return prefix .. base
end

function Product.isShiny(id: string): boolean
	return bases[id] ~= nil and bases[id] ~= id
end

function Product.base(id: string): string
	return bases[id] or "common"
end

function Product.valid(value: unknown): boolean
	return typeof(value) == "string" and bases[value] ~= nil
end

return table.freeze(Product)
