--!strict

export type Definition = {
	name: string, weight: number, health: number?, speed: number?, fleeSpeed: number?,
	fleeDuration: number?, size: Vector3?, color: Color3?, yield: number?,
}

local variants: { [string]: Definition } = {
	common = { name = "Common", weight = 100 },
	fast = {
		name = "Fast", weight = 30, health = 22, speed = 9, fleeSpeed = 18, fleeDuration = 2.5,
		size = Vector3.new(1.45, 1.45, 1.45), color = Color3.fromRGB(99, 205, 250), yield = 2,
	},
	heavy = {
		name = "Heavy", weight = 22, health = 65, speed = 3.4, fleeSpeed = 8.5, fleeDuration = 2,
		size = Vector3.new(2.8, 2.6, 2.8), color = Color3.fromRGB(172, 143, 219), yield = 3,
	},
	rare = {
		name = "Rare", weight = 10, health = 49, speed = 6.4, fleeSpeed = 15, fleeDuration = 3.2,
		size = Vector3.new(2.1, 2.5, 2.1), color = Color3.fromRGB(240, 145, 214), yield = 5,
	},
	giant = {
		name = "Giant", weight = 6, health = 130, speed = 2.8, fleeSpeed = 7.5, fleeDuration = 1.8,
		size = Vector3.new(4.7, 4.8, 4.7), color = Color3.fromRGB(231, 152, 94), yield = 8,
	},
	golden = {
		name = "Golden", weight = 3, health = 82, speed = 6, fleeSpeed = 15.5, fleeDuration = 3.5,
		size = Vector3.new(2.4, 2.8, 2.4), color = Color3.fromRGB(255, 216, 85), yield = 12,
	},
}
for _, variant in variants do
	table.freeze(variant)
end
return table.freeze({
	ById = table.freeze(variants),
	Order = table.freeze({ "common", "fast", "heavy", "rare", "giant", "golden" }),
})
