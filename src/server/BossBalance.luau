--!strict

local Balance = {}

function Balance.profile(tier: number, prestige: number, weaponPower: number, attackSpeed: number)
	local influence = math.clamp((tier - 1) * 0.12 + prestige * 0.12 + weaponPower / 240 + attackSpeed / 320, 0, 1.4)
	local cap = 37 + math.floor(influence * 48)
	return { cap = cap, required = cap * 4, budget = cap * 1.45, damage = 0, rewardScale = 1 + influence }
end

export type Contribution = typeof(Balance.profile(1, 0, 0, 0))

function Balance.health(players: { Contribution }, scale: number): number
	local sum = 0
	for _, member in players do sum += member.cap * 12 end
	return math.ceil(sum * scale)
end

function Balance.regenerate(member: Contribution, elapsed: number)
	member.budget = math.min(member.cap * 1.45, member.budget + member.cap * elapsed)
end

function Balance.apply(member: Contribution, hit: number, remaining: number, ceiling: number): number
	local allowed = math.min(hit, remaining, member.budget, math.max(0, ceiling - member.damage))
	if not (allowed > 0 and allowed < math.huge) then return 0 end
	member.budget -= allowed
	member.damage += allowed
	return allowed
end

return Balance
