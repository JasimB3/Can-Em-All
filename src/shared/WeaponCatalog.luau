--!strict

local Combat = require(script.Parent.CombatConfig)

export type Weapon = {
	name: string,
	mode: "Melee" | "Hitscan" | "Projectile" | "Area" | "Continuous",
	damage: number,
	interval: number,
	range: number,
	color: Color3,
	starter: boolean?,
	automatic: boolean?,
	aimRadius: number?,
	pellets: number?,
	spread: number?,
	projectileSpeed: number?,
	blastRadius: number?,
	barrel: Vector3?,
	sound: string?,
}

local weapons: { [string]: Weapon } = {
	sword = {
		name = "Sword", mode = "Melee", damage = Combat.Damage, interval = Combat.Cooldown,
		range = Combat.Range, aimRadius = Combat.AimAssistRadius, color = Color3.fromRGB(185, 221, 248), starter = true,
	},
	wood_bat = {
		name = "Wooden Bat", mode = "Melee", damage = 8, interval = 0.55, range = 10, aimRadius = 1,
		color = Color3.fromRGB(162, 102, 62), barrel = Vector3.new(0.54, 2.8, 0.54),
	},
	metal_bat = {
		name = "Metal Bat", mode = "Melee", damage = 17, interval = 0.58, range = 11, aimRadius = 1.15,
		color = Color3.fromRGB(170, 193, 209), barrel = Vector3.new(0.6, 3.0, 0.6),
	},
	pistol = {
		name = "Pistol", mode = "Projectile", damage = 14, interval = 0.34, range = 58, projectileSpeed = 125,
		color = Color3.fromRGB(255, 207, 108), barrel = Vector3.new(0.46, 0.45, 1.25),
	},
	shotgun = {
		name = "Shotgun", mode = "Hitscan", damage = 6, interval = 0.85, range = 32, pellets = 7, spread = 0.12,
		color = Color3.fromRGB(255, 154, 94), barrel = Vector3.new(0.62, 0.58, 2.2),
	},
	machine_gun = {
		name = "Machine Gun", mode = "Hitscan", damage = 5, interval = 0.115, range = 54, spread = 0.035, automatic = true,
		color = Color3.fromRGB(255, 225, 121), barrel = Vector3.new(0.68, 0.57, 2.4),
	},
	rocket_launcher = {
		name = "Rocket Launcher", mode = "Area", damage = 38, interval = 1.4, range = 64,
		projectileSpeed = 48, blastRadius = 7, color = Color3.fromRGB(245, 149, 102), barrel = Vector3.new(1.0, 0.92, 2.5),
	},
	laser_cannon = {
		name = "Laser Cannon", mode = "Continuous", damage = 26, interval = 0.15, range = 60, automatic = true,
		color = Color3.fromRGB(107, 236, 255), barrel = Vector3.new(0.82, 0.72, 2.65),
	},
}

for _, weapon in weapons do
	table.freeze(weapon)
end

return table.freeze({
	ById = table.freeze(weapons),
	Order = table.freeze({ "sword", "wood_bat", "metal_bat", "pistol", "shotgun", "machine_gun", "rocket_launcher", "laser_cannon" }),
	AimRefresh = 0.12,
})
