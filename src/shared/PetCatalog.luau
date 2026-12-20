--!strict

local Slimes = require(script.Parent.CreatureVariants)

local Catalog = {}
Catalog.Slots = 3
Catalog.EvolutionCosts = table.freeze({3, 3, 3})
Catalog.EvolutionScale = 0.65
Catalog.EncounterSeconds = 1800
Catalog.EncounterHealth = 3
Catalog.EncounterSize = 1.35
Catalog.Tiers = Slimes.Order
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
	if typeof(key) ~= "string" or #key ~= 5 then return nil end
	local a, b, c = key:match("^(%d)_(%d)_(%d)$")
	local tier, rarity, level = tonumber(a), tonumber(b), tonumber(c)
	if not tier or not rarity or not level or not Catalog.Tiers[tier] or not Catalog.Rarities[rarity]
		or level > #Catalog.EvolutionCosts then return nil end
	return tier, rarity, level
end

function Catalog.name(tier: number, rarity: number): string
	return Slimes.ById[Catalog.Tiers[tier]].name .. " " .. ({ "Buddy", "Scout", "Sprite", "Warden", "Regent", "Nova" })[rarity]
end

function Catalog.crateName(tier: number): string
	return Slimes.ById[Catalog.Tiers[tier]].name .. " Slime Crate"
end

function Catalog.buffs(tier: number, rarity: number, level: number): { [string]: number }
	local scale = (1 + (tier - 1) * 0.3) * (1 + (rarity - 1) * 0.52) * (1 + level * Catalog.EvolutionScale)
	local stats = {}
	for key, amount in Catalog.Specialties[tier].buffs do stats[key] = math.floor(amount * scale * 100 + 0.5) / 100 end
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
