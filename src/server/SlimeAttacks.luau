--!strict

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(script.Parent.Config.Survival)
local Survival = require(script.Parent.SurvivalService)

type Strike = {
	source: Part, target: BasePart, origin: Vector3, point: Vector3,
	attack: Config.Attack, ready: number, shot: boolean, cue: Part,
}

local Attacks = {}
Attacks.__index = Attacks

function Attacks.new(survival: Survival.Service, parent: Instance)
	return setmetatable({ survival = survival, parent = parent, pending = {} :: { Strike }, nextStart = 0 }, Attacks)
end

export type Service = typeof(Attacks.new(nil :: any, nil :: any))

local function cue(parent: Instance, position: Vector3, size: Vector3, shape: Enum.PartType, color: Color3): Part
	local part = Instance.new("Part")
	part.Name, part.Shape, part.Size, part.Color = "SlimeAttackCue", shape, size, color
	part.Material, part.Transparency = Enum.Material.Neon, 0.57
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.CFrame = CFrame.new(position)
	part.Parent = parent
	return part
end

function Attacks.begin(self: Service, source: Part, variant: string, target: BasePart, now: number): number?
	local attack: Config.Attack? = Config.Attacks[variant]
	if not attack or #self.pending >= Config.MaxSimultaneousAttacks or now < self.nextStart then return nil end
	local offset = target.Position - source.Position
	if (offset * Vector3.new(1, 0, 1)).Magnitude > attack.reach
		or not self.survival:clear(source.Position, target.Position) then return nil end
	local centered = attack.kind == "slam" or attack.kind == "shockwave"
	local destination = if centered then source.Position else target.Position
	local marker = cue(self.parent, Vector3.new(destination.X, self.survival.center.Y + 0.09, destination.Z),
		Vector3.new(0.035, attack.radius * 2, attack.radius * 2), Enum.PartType.Cylinder,
		if attack.kind == "shot" then Color3.fromRGB(249, 93, 190) else Color3.fromRGB(255, 158, 54))
	marker.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	source:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + attack.windup)
	table.insert(self.pending, { source = source, origin = source.Position, target = target, point = destination,
		attack = attack, ready = now + attack.windup, shot = false, cue = marker })
	self.nextStart = now + Config.AttackSeparation
	return now + attack.windup + attack.cooldown
end

function Attacks.update(self: Service, target: BasePart?, now: number)
	for index = #self.pending, 1, -1 do
		local strike = self.pending[index]
		local alive = strike.source.CanQuery and strike.source.Parent ~= nil
		if target ~= strike.target or (not strike.shot and not alive) then
			strike.cue:Destroy()
			table.remove(self.pending, index)
		elseif now >= strike.ready then
			local attack = strike.attack
			if attack.projectileSpeed and not strike.shot then
				local duration = math.max(0.2, (strike.point - strike.origin).Magnitude / attack.projectileSpeed)
				local projectile = cue(self.parent, strike.origin, Vector3.one * 0.68, Enum.PartType.Ball, Color3.fromRGB(249, 93, 190))
				projectile.Transparency = 0.1
				TweenService:Create(projectile, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Position = strike.point }):Play()
				Debris:AddItem(projectile, duration)
				strike.ready, strike.shot = now + duration, true
			else
				strike.cue:Destroy()
				table.remove(self.pending, index)
				local offset = strike.target.Position - strike.point
				if (offset * Vector3.new(1, 0, 1)).Magnitude <= attack.radius and math.abs(offset.Y) <= 4 then
					if not strike.shot or self.survival:clear(strike.origin, strike.point) then
						self.survival:damage(strike.target, attack.damage, strike.origin, attack.knockback)
					end
				end
			end
		end
	end
end

return Attacks
