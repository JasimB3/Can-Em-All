--!strict

local Biomes = require(script.Parent.BiomeCatalog)
local Creatures = require(script.Parent.CreatureVariants)
local Pets = require(script.Parent.PetCatalog)
local Products = require(script.Parent.ProductVariants)

export type Entry = { id: string, name: string, color: Color3 }
export type Category = { id: string, name: string, entries: { Entry } }

local categories: { Category } = {}
local known: { [string]: boolean } = {}
for _, kind in { "slime", "can", "crystal" } do
	for _, shiny in { false, true } do
		local entries: { Entry } = {}
		for _, variant in Creatures.AllOrder do
			local definition = Creatures.ById[variant]
			local id = kind .. "_" .. (if shiny then Products.shiny(variant) else variant)
			known[id] = true
			table.insert(entries, table.freeze({
				id = id,
				name = (if shiny then "Shiny " else "") .. definition.name .. (if kind == "slime" then " Slime" elseif kind == "can" then " Can" else " Crystal"),
				color = definition.color or Color3.fromRGB(93, 202, 91),
			}))
		end
		table.insert(categories, table.freeze({
			id = kind .. (if shiny then "_shiny" else ""),
			name = (if shiny then "Shiny " else "") .. (if kind == "slime" then "Slimes" elseif kind == "can" then "Cans" else "Crystals"),
			entries = table.freeze(entries),
		}))
	end
end

for tier in Pets.Tiers do
	local entries: { Entry } = {}
	for rarity, definition in Pets.Rarities do
		for level = 0, #Pets.EvolutionCosts do
			local id = "pet_" .. Pets.key(tier, rarity, level)
			known[id] = true
			table.insert(entries, table.freeze({ id = id, name = Pets.name(tier, rarity) .. " · E" .. level, color = definition.color }))
		end
	end
	table.insert(categories, table.freeze({ id = "pets_" .. tier, name = Pets.crateName(tier), entries = table.freeze(entries) }))
end

local facilities: { Entry } = {}
for _, id in Biomes.Order do
	local biome = Biomes.ById[id]
	known["biome_" .. id] = true
	table.insert(facilities, { id = "biome_" .. id, name = biome.name, color = biome.accent })
end
table.insert(categories, { id = "biomes", name = "Facilities", entries = facilities })

local Encounters = require(script.Parent.EncounterCatalog)
local bossEntries: { Entry } = {}
for _, id in Encounters.BossOrder do
	local boss = Encounters.Bosses[id]
	known["boss_" .. id] = true
	table.insert(bossEntries, { id = "boss_" .. id, name = boss.name, color = boss.color })
end
table.insert(categories, { id = "bosses", name = "Shared Bosses", entries = bossEntries })

local achievements: { Entry } = {
	{ id = "achievement_factory_shift", name = "First Factory Shift", color = Color3.fromRGB(121, 220, 170) },
	{ id = "achievement_ascension", name = "First Ascension", color = Color3.fromRGB(134, 208, 251) },
}
table.insert(achievements, { id = "achievement_elite", name = "Defeated an Elite", color = Color3.fromRGB(241, 139, 255) })
for _, id in Biomes.Order do
	local biome = Biomes.ById[id]
	table.insert(achievements, { id = "expedition_" .. id, name = biome.name .. " Expedition Clear", color = biome.accent })
	table.insert(achievements, { id = "factory_order_" .. id, name = biome.name .. " First Shipment", color = biome.accent })
end
for _, entry in achievements do known[entry.id] = true end
table.insert(categories, { id = "achievements", name = "Achievements", entries = achievements })

return table.freeze({
	Categories = table.freeze(categories),
	Known = table.freeze(known),
	Rewards = table.freeze({
		{ id = "discover_6", count = 6, money = 75 },
		{ id = "discover_12", count = 12, money = 180 },
		{ id = "discover_24", count = 24, money = 450 },
		{ id = "discover_48", count = 48, money = 800 },
		{ id = "discover_96", count = 96, money = 1600 },
	}),
})
