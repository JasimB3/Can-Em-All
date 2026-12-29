--!strict
local Config = require(script.Parent.Config.Survival)
local Kits = require(script.Parent.Config.CombatKits)
local Cast = require(script.Parent.CombatCast)
local Survival = require(script.Parent.SurvivalService)

type Strike = { source: Part, target: BasePart, cast: Cast.State, elite: string? }
local Attacks = {}
Attacks.__index = Attacks

function Attacks.new(survival: Survival.Service, parent: Instance)
	return setmetatable({ survival = survival, parent = parent, pending = {} :: { Strike }, nextStart = 0 }, Attacks)
end
export type Service = typeof(Attacks.new(nil :: any, nil :: any))

function Attacks.begin(self: Service, source: Part, variant: string, target: BasePart, now: number, elite: string?): number?
	local attack = Kits.Slimes[variant]
	if not attack or #self.pending >= Config.MaxSimultaneousAttacks or now < self.nextStart then return nil end
	local horizontal = Vector3.new(1, 0, 1)
	if ((target.Position - source.Position) * horizontal).Magnitude > attack.reach
		or not self.survival:clear(source.Position, target.Position) then return nil end
	local floor = Vector3.yAxis * (self.survival.center.Y + 0.10)
	local origin, point = source.Position * horizontal + floor, target.Position * horizontal + floor
	if variant == "giant" then
		local velocity = target.AssemblyLinearVelocity * horizontal
		if velocity.Magnitude > 13 then velocity = velocity.Unit * 13 end
		point += velocity * 0.28
	end
	local color = if attack.kind == "stars" or variant == "golden" then Color3.fromRGB(255, 208, 71)
		elseif variant:match("^frozen") then Color3.fromRGB(101, 222, 255)
		elseif variant:match("^mutant") then Color3.fromRGB(152, 238, 73)
		elseif variant:match("^orbital") then Color3.fromRGB(167, 116, 255) else Color3.fromRGB(255, 111, 65)
	source:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + attack.windup)
	source:SetAttribute("AttackStyle", attack.kind)
	table.insert(self.pending, { source = source, target = target, elite = elite,
		cast = Cast.start(self.parent, attack.name, attack.kind, origin, point, attack.radius, attack.windup, attack.damage, color, now, attack.effect) })
	if (elite == "Stormbound" or elite == "Juggernaut") and #self.pending < Config.MaxSimultaneousAttacks then
		table.insert(self.pending, { source = source, target = target, cast = Cast.start(self.parent, if elite == "Stormbound" then "Storm Front" else "Juggernaut Charge",
			if elite == "Stormbound" then "wall" else "charge", origin, point, 3, attack.windup + 0.65, 9, color, now) })
	end
	self.nextStart = now + Config.AttackSeparation
	return now + attack.windup + attack.recovery
end

function Attacks.update(self: Service, target: BasePart?, now: number)
	for index = #self.pending, 1, -1 do
		local strike = self.pending[index]
		if target ~= strike.target or not strike.source.CanQuery or not strike.source.Parent then
			Cast.clear(strike.cast)
			table.remove(self.pending, index)
		elseif Cast.update(strike.cast, now, { strike.target }, self.survival.center.Y, function(root, damage, origin, effect)
			if self.survival:clear(strike.source.Position, root.Position)
				and self.survival:damage(root, damage, origin + Vector3.yAxis, 8) then
				if effect == "slow" then self.survival:slow(1.6) end
				if strike.elite == "Vampiric" then strike.source:SetAttribute("EliteHeal", 5) end
			end
		end) then
			table.remove(self.pending, index)
		end
	end
end

return Attacks
