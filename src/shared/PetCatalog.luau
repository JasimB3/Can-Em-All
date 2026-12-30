--!strict

local Slimes = require(script.Parent.CreatureVariants)

local Catalog = {}
Catalog.Slots = 3
Catalog.EvolutionCosts = table.freeze({3, 3, 3, 4, 5})
Catalog.EvolutionScale = 0.65
Catalog.EncounterSeconds = 1800
Catalog.EncounterHealth = 3
Catalog.EncounterSize = 1.35
local regionalTiers: { [string]: number } = { frozen = 11, volcanic = 12, mutant = 13, orbital = 14 }
local specialTiers: { [number]: number } = { [11] = 5, [12] = 1, [13] = 6, [14] = 4 }
local bossTiers: { [number]: { name: string, specialty: number, variant: string? } } = {
	[7] = { name = "Slime King", specialty = 5 },
	[8] = { name = "Crystal Behemoth", specialty = 3 },
	[9] = { name = "Toxic Mutant", specialty = 2 },
	[10] = { name = "Golden Titan", specialty = 4 },
	[15] = { name = "Frozen Colossus", specialty = 5, variant = "frozen_5" },
	[16] = { name = "Magma Overlord", specialty = 1, variant = "volcanic_5" },
	[17] = { name = "Mutant Abomination", specialty = 6, variant = "mutant_5" },
	[18] = { name = "Cosmic Leviathan", specialty = 4, variant = "orbital_5" },
}
local tiers = table.clone(Slimes.Order)
for _, id in { "slimeking", "crystal", "toxic", "goldentitan", "frozen_3", "volcanic_3", "mutant_4", "orbital_2",
	"frozen", "magma", "mutant", "cosmic" } do table.insert(tiers, id) end
local expeditionTiers: { [string]: number } = {}
for _, reward in {
	{ "factory", "Sorting Scout", "common", 2 }, { "frozen", "Glacier Scout", "frozen_2", 5 },
	{ "volcanic", "Foundry Scout", "volcanic_2", 1 }, { "mutant", "Mutation Scout", "mutant_2", 6 },
	{ "orbital", "Orbital Scout", "orbital_2", 4 },
} do
	local tier = #tiers + 1
	table.insert(tiers, "expedition_" .. reward[1])
	expeditionTiers[reward[1] :: string] = tier
	bossTiers[tier] = { name = reward[2] :: string, variant = reward[3] :: string, specialty = reward[4] :: number }
end
local nightmareTiers: { [number]: number } = {}
local nightmareVariants = { [7] = "common", [8] = "heavy", [9] = "fast", [10] = "golden" }
for _, original in { 7, 8, 9, 10, 15, 16, 17, 18 } do
	local source = bossTiers[original]
	local tier = #tiers + 1
	table.insert(tiers, "nightmare_" .. tiers[original])
	nightmareTiers[original] = tier
	bossTiers[tier] = { name = "Nightmare " .. source.name, variant = source.variant or nightmareVariants[original], specialty = source.specialty }
end
Catalog.ExpeditionTiers = table.freeze(expeditionTiers)
Catalog.NightmareTiers = table.freeze(nightmareTiers)
Catalog.RegionalTiers = table.freeze(regionalTiers)
Catalog.Tiers = table.freeze(tiers)

function Catalog.specialty(tier: number): number
	local boss = bossTiers[tier]
	return if boss then boss.specialty else specialTiers[tier] or tier
end
Catalog.Rarities = table.freeze({
	{ name = "Common", weight = 500, color = Color3.fromRGB(173, 181, 194) },
	{ name = "Uncommon", weight = 280, color = Color3.fromRGB(97, 204, 115) },
	{ name = "Rare", weight = 150, color = Color3.fromRGB(81, 157, 250) },
	{ name = "Epic", weight = 50, color = Color3.fromRGB(172, 113, 244) },
	{ name = "Legendary", weight = 18, color = Color3.fromRGB(249, 192, 78) },
	{ name = "Mythic", weight = 2, color = Color3.fromRGB(250, 100, 126) },
})
Catalog.Specialties = table.freeze({
	{ name = "Combat", buffs = { WeaponPower = 2, AttackSpeed = 1, CriticalChance = 0.5, CriticalPower = 2 } },
	{ name = "Collection", buffs = { VacuumRange = 0.35, SuctionSpeed = 1.5, CollectionRate = 0.25, StorageCapacity = 1 } },
	{ name = "Factory", buffs = { ProcessRate = 0.12, CanValue = 0.25, ShinyProcess = 1 } },
	{ name = "Automation", buffs = { TurretDamage = 0.8, TurretRate = 0.06, AutoVacuumRate = 0.10 } },
	{ name = "Survival", buffs = { MaxHealth = 3, HealthRegen = 0.25, Resistance = 0.4 } },
	{ name = "Special", buffs = { ShinyChance = 0.10 } },
})

function Catalog.key(tier: number, rarity: number, level: number): string
	return string.format("%d_%d_%d", tier, rarity, level)
end

function Catalog.decode(key: unknown): (number?, number?, number?)
	if typeof(key) ~= "string" or (#key < 5 or #key > 6) then return nil end
	local a, b, c = key:match("^(%d%d?)_(%d)_(%d)$")
	local tier, rarity, level = tonumber(a), tonumber(b), tonumber(c)
	if not tier or not rarity or not level or not Catalog.Tiers[tier] or not Catalog.Rarities[rarity]
		or level > #Catalog.EvolutionCosts or key ~= Catalog.key(tier, rarity, level) then return nil end
	return tier, rarity, level
end

function Catalog.bodyColor(tier: number): Color3?
	local boss = bossTiers[tier]
	local def = Slimes.ById[if boss and boss.variant then boss.variant else Catalog.Tiers[tier]]
	return if tier >= 11 and def then def.color else nil
end

function Catalog.name(tier: number, rarity: number): string
	local boss = bossTiers[tier]
	return (if boss then boss.name else Slimes.ById[Catalog.Tiers[tier]].name) .. " " .. ({ "Buddy", "Scout", "Sprite", "Warden", "Regent", "Nova" })[rarity]
end

function Catalog.crateName(tier: number): string
	local boss = bossTiers[tier]
	return if boss then boss.name .. " Crate" else Slimes.ById[Catalog.Tiers[tier]].name .. " Slime Crate"
end

function Catalog.buffs(tier: number, rarity: number, level: number): { [string]: number }
	local scale = (1 + (math.min(tier, 6) - 1) * 0.3 + (if bossTiers[tier] then 0.4 else 0)) * (1 + (rarity - 1) * 0.52) * (1 + level * Catalog.EvolutionScale)
	local stats = {}
	for key, amount in Catalog.Specialties[Catalog.specialty(tier)].buffs do stats[key] = math.floor(amount * scale * 100 + 0.5) / 100 end
	if stats.StorageCapacity then stats.StorageCapacity = math.floor(stats.StorageCapacity) end
	return stats
end

function Catalog.roll(random: Random): number
	local total = 0
	for _, rarity in Catalog.Rarities do total += rarity.weight end
	local value = random:NextNumber(0, total)
	for index, rarity in Catalog.Rarities do
		value -= rarity.weight
		if value < 0 then return index end
	end
	return #Catalog.Rarities
end

return table.freeze(Catalog)
