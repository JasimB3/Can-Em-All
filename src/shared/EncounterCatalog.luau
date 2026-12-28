--!strict

export type Ability = { kind: string, radius: number, damage: number, windup: number, duration: number? }
export type Boss = { name: string, color: Color3, variant: string, healthScale: number, reward: number, tokens: number, tier: number, crate: number, abilities: { Ability }, biome: string? }
export type Event = { name: string, description: string, mode: string, weight: number, duration: number, cooldown: number, announcement: number, minimumPlayers: number, biome: string?, variant: string?, waves: number?, perWave: number?, reward: number }

local bosses: { [string]: Boss } = {
	slimeking = { name = "Slime King", color = Color3.fromRGB(89, 218, 116), variant = "common", healthScale = 1, reward = 125, tokens = 3, tier = 1, crate = 7, abilities = {
		{ kind = "melee", radius = 9, damage = 10, windup = 1 },
		{ kind = "jump", radius = 10, damage = 17, windup = 1.3 },
		{ kind = "shockwave", radius = 16, damage = 14, windup = 1.5 },
		{ kind = "summon", radius = 4, damage = 9, windup = 1.35 },
	} },
	crystal = { name = "Crystal Behemoth", color = Color3.fromRGB(174, 115, 249), variant = "heavy", healthScale = 1.13, reward = 160, tokens = 4, tier = 3, crate = 8, abilities = {
		{ kind = "volley", radius = 5, damage = 15, windup = 1.2 },
		{ kind = "slam", radius = 13, damage = 19, windup = 1.45 },
		{ kind = "armor", radius = 0, damage = 0, windup = 1, duration = 5 },
	} },
	toxic = { name = "Toxic Mutant", color = Color3.fromRGB(183, 246, 64), variant = "fast", healthScale = 1.08, reward = 145, tokens = 4, tier = 2, crate = 9, abilities = {
		{ kind = "hazard", radius = 7, damage = 9, windup = 1.25, duration = 5 },
		{ kind = "volley", radius = 5, damage = 13, windup = 1.2 },
		{ kind = "shield", radius = 0, damage = 0, windup = 1, duration = 3 },
		{ kind = "summon", radius = 4, damage = 9, windup = 1.4 },
	} },
	golden = { name = "Golden Titan", color = Color3.fromRGB(255, 196, 66), variant = "golden", healthScale = 1.22, reward = 185, tokens = 6, tier = 6, crate = 10, abilities = {
		{ kind = "charge", radius = 4, damage = 18, windup = 1.35 },
		{ kind = "volley", radius = 5, damage = 16, windup = 1.2 },
		{ kind = "shockwave", radius = 20, damage = 20, windup = 1.55 },
		{ kind = "summon", radius = 4, damage = 12, windup = 1.4 },
	} },
}
bosses.frozen = { name = "Frozen Colossus", color = Color3.fromRGB(115, 209, 250), variant = "frozen_5", biome = "frozen", healthScale = 1.18, reward = 215, tokens = 6, tier = 3, crate = 15, abilities = {
	{ kind = "volley", radius = 6, damage = 15, windup = 1.15 }, { kind = "hazard", radius = 8, damage = 10, windup = 1.45, duration = 4 }, { kind = "jump", radius = 13, damage = 18, windup = 1.4 },
} }
bosses.magma = { name = "Magma Overlord", color = Color3.fromRGB(252, 137, 64), variant = "volcanic_5", biome = "volcanic", healthScale = 1.22, reward = 255, tokens = 7, tier = 4, crate = 16, abilities = {
	{ kind = "hazard", radius = 8, damage = 10, windup = 1.25, duration = 5 }, { kind = "charge", radius = 5, damage = 19, windup = 1.5 }, { kind = "shockwave", radius = 18, damage = 19, windup = 1.55 },
} }
bosses.mutant = { name = "Mutant Abomination", color = Color3.fromRGB(165, 239, 67), variant = "mutant_5", biome = "mutant", healthScale = 1.28, reward = 295, tokens = 8, tier = 5, crate = 17, abilities = {
	{ kind = "summon", radius = 4, damage = 12, windup = 1.25 }, { kind = "shield", radius = 0, damage = 0, windup = 1, duration = 3 }, { kind = "hazard", radius = 8, damage = 11, windup = 1.3, duration = 5 },
} }
bosses.cosmic = { name = "Cosmic Leviathan", color = Color3.fromRGB(133, 126, 249), variant = "orbital_5", biome = "orbital", healthScale = 1.34, reward = 340, tokens = 9, tier = 6, crate = 18, abilities = {
	{ kind = "charge", radius = 5, damage = 20, windup = 1.3 }, { kind = "volley", radius = 7, damage = 18, windup = 1.4 }, { kind = "shockwave", radius = 20, damage = 22, windup = 1.65 },
} }
local events: { [string]: Event } = {
	breach = { name = "Containment Breach", description = "Clear escalating waves in your own arena.", mode = "waves", weight = 20, duration = 150, cooldown = 600, announcement = 8, minimumPlayers = 1, waves = 3, perWave = 3, reward = 100 },
	golden = { name = "Golden Rush", description = "Golden slimes enter every arena. Defeat one to qualify.", mode = "golden", weight = 13, duration = 100, cooldown = 600, announcement = 8, minimumPlayers = 1, reward = 80 },
	shiny = { name = "Shiny Outbreak", description = "Extra shiny slimes appear. Defeat one to qualify.", mode = "shiny", weight = 15, duration = 110, cooldown = 600, announcement = 8, minimumPlayers = 1, reward = 85 },
	giant = { name = "Giant Invasion", description = "Defeat invading giants in your own arena.", mode = "waves", weight = 14, duration = 145, cooldown = 600, announcement = 8, minimumPlayers = 1, variant = "giant", waves = 2, perWave = 2, reward = 115 },
	factory = { name = "Factory Frenzy", description = "Produce cans together. Each factory contributes toward its own quota.", mode = "factory", weight = 17, duration = 105, cooldown = 600, announcement = 8, minimumPlayers = 1, reward = 110 },
	swarm = { name = "Slime Swarm", description = "Clear waves of small, fast slimes.", mode = "waves", weight = 18, duration = 130, cooldown = 600, announcement = 8, minimumPlayers = 1, variant = "fast", waves = 3, perWave = 4, reward = 95 },
	boss = { name = "Boss Invasion", description = "Register for a shared boss fight.", mode = "boss", weight = 3, duration = 0, cooldown = 1500, announcement = 0, minimumPlayers = 1, reward = 0 },
}
local regional = {
	{ "blizzard", "Blizzard", "frozen", "frozen_3" }, { "frozenbreach", "Frozen Containment Breach", "frozen", "frozen_4" },
	{ "eruption", "Volcanic Eruption", "volcanic", "volcanic_3" }, { "molten", "Molten Slime Invasion", "volcanic", "volcanic_4" },
	{ "mutation", "Mutation Outbreak", "mutant", "mutant_2" }, { "labfailure", "Experimental Containment Failure", "mutant", "mutant_4" },
	{ "meteor", "Meteor Shower", "orbital", "orbital_3" }, { "anomaly", "Cosmic Anomaly", "orbital", "orbital_4" },
}
local rotation = { "breach", "golden", "shiny", "giant", "factory", "swarm", "boss" }
for _, spec in regional do
	events[spec[1]] = { name = spec[2], biome = spec[3], variant = spec[4], mode = "waves", description = "Clear the regional containment waves.",
		weight = 8, duration = 140, cooldown = 600, announcement = 8, minimumPlayers = 1, waves = 3, perWave = 3, reward = 175 }
	table.insert(rotation, spec[1])
end
return table.freeze({
	Bosses = table.freeze(bosses), Events = table.freeze(events),
	BossOrder = table.freeze({ "slimeking", "crystal", "toxic", "golden", "frozen", "magma", "mutant", "cosmic" }),
	EventOrder = table.freeze(rotation),
	BossInterval = 1620, EventInterval = 720, Registration = 25, CombatTime = 150,
	ResultTime = 9, Cooldown = 20, GoldenWeight = 32, ShinyBonus = 24,
	FactoryQuota = 12, FactoryMaxQuota = 30, MaxWaveSize = 7,
	ArenaCenter = Vector3.new(0, 0, -180), ArenaHalf = 32,
	Exchange = table.freeze({ Money = 200, MoneyCost = 3, CrateTier = 3, CrateCost = 6 }),
})
