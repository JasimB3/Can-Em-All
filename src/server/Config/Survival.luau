--!strict

export type Attack = {
	kind: string, damage: number, reach: number, radius: number, windup: number,
	cooldown: number, knockback: number, projectileSpeed: number?,
}
local attacks: { [string]: Attack } = {
	blast = { kind = "shockwave", damage = 24, reach = 8, radius = 7.5, windup = 1.15, cooldown = 3.8, knockback = 18 },
		common = { kind = "melee", damage = 9, reach = 4.3, radius = 2.3, windup = 0.65, cooldown = 2.1, knockback = 0 },
		fast = { kind = "lunge", damage = 12, reach = 8, radius = 2.5, windup = 0.72, cooldown = 2.5, knockback = 10 },
		heavy = { kind = "slam", damage = 20, reach = 5.6, radius = 5.2, windup = 1.05, cooldown = 3.3, knockback = 16 },
		rare = { kind = "shot", damage = 15, reach = 18, radius = 2.65, windup = 0.8, cooldown = 3, knockback = 0, projectileSpeed = 22 },
		giant = { kind = "shockwave", damage = 27, reach = 9, radius = 8.4, windup = 1.3, cooldown = 4.2, knockback = 19 },
}

return table.freeze({
	MaxHealth = 100,
	WalkSpeed = 16,
	MinimumDashCooldown = 0.65,
	RegenDelay = 5,
	RegenPerSecond = 6,
	RespawnProtection = 3,
	HitProtection = 0.45,
	MaxSimultaneousAttacks = 2,
	AttackSeparation = 0.32,
	AggroRange = 19,
	ArenaHeight = 9,
	ArenaInset = 0.65,
	EvadeRange = 13,
	LungeDuration = 0.20,
	LungeSpeed = 45,
	DashSpeed = 42,
	DashCooldown = 2.4,
	DashProtection = 0.18,
	Attacks = table.freeze(attacks),
})
