--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Plot = require(ReplicatedStorage.FactoryShared.PlotConfig)
local Arena = require(script.Parent.Config.Arena)
local Upgrades = require(script.Parent.UpgradeService)
local Config = require(script.Parent.Config.Survival)

local Survival = {}
Survival.__index = Survival

function Survival.new(owner: Player, center: Vector3)
	local sight = RaycastParams.new()
	sight.RespectCanCollide = true
	sight.CollisionGroup = Plot.QueryGroup
	return setmetatable({
		owner = owner, center = center, sight = sight, encounterCenter = nil :: Vector3?,
		character = nil :: Model?, humanoid = nil :: Humanoid?,
		shieldUntil = 0, shield = 0, repairUntil = 0, lastHit = -math.huge, protectedUntil = 0, nextDash = 0, slowUntil = 0,
	}, Survival)
end

export type Service = typeof(Survival.new(nil :: any, Vector3.zero))

function Survival.spawn(self: Service, character: Model, humanoid: Humanoid)
	self.character, self.humanoid = character, humanoid
	self.shield, self.shieldUntil, self.repairUntil = 0, 0, 0
	self.lastHit, self.nextDash, self.slowUntil = -math.huge, 0, 0
	self.owner:SetAttribute("DodgeReadyAt", 0)
	self.protectedUntil = os.clock() + Config.RespawnProtection
	local maximum = Upgrades.stat(self.owner, "MaxHealth")
	humanoid.MaxHealth, humanoid.Health = maximum, maximum
	humanoid.WalkSpeed = Upgrades.stat(self.owner, "WalkSpeed")
end

function Survival.inArena(self: Service, position: Vector3): boolean
	local offset = position - self.center
	return math.abs(offset.X) <= Arena.Size.X / 2 - Config.ArenaInset
		and math.abs(offset.Z) <= Arena.Size.Y / 2 - Config.ArenaInset
		and offset.Y >= 0 and offset.Y <= Config.ArenaHeight
end

function Survival.target(self: Service, encounterCenter: Vector3?): BasePart?
	local character, humanoid = self.character, self.humanoid
	if not character or character ~= self.owner.Character or not humanoid or humanoid.Health <= 0 then return nil end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return nil end
	if not encounterCenter then return if self:inArena(root.Position) then root else nil end
	local delta = root.Position - encounterCenter
	return if math.abs(delta.X) <= 32 and math.abs(delta.Z) <= 32 and delta.Y >= 0 and delta.Y <= 16 then root else nil
end

function Survival.clear(self: Service, from: Vector3, toward: Vector3): boolean
	return Workspace:Raycast(from, toward - from, self.sight) == nil
end

function Survival.damage(self: Service, root: BasePart, amount: number, origin: Vector3, knockback: number, encounterCenter: Vector3?): boolean
	if self.owner:GetAttribute("CombatTestInvulnerable") == true then return false end
	local now = os.clock()
	if now < self.protectedUntil or self:target(encounterCenter) ~= root or not self:clear(origin, root.Position) then return false end
	local humanoid = assert(self.humanoid)
	local before = humanoid.Health
	amount *= 1 - math.clamp(Upgrades.stat(self.owner, "Resistance"), 0, 75) / 100
	if now < self.shieldUntil and self.shield > 0 then
		local blocked = math.min(self.shield, amount)
		self.shield -= blocked
		amount -= blocked
	end
	if amount <= 0 then return false end
	humanoid:TakeDamage(amount)
	if humanoid.Health >= before then return false end
	self.lastHit = now
	self.protectedUntil = now + Config.HitProtection
	local away = (root.Position - origin) * Vector3.new(1, 0, 1)
	if knockback > 0 and away.Magnitude > 0.05 and humanoid.Health > 0 then
		root:ApplyImpulse((away.Unit * knockback + Vector3.yAxis * 3) * root.AssemblyMass)
	end
	return true
end

function Survival.slow(self: Service, duration: number)
	self.slowUntil = math.max(self.slowUntil, os.clock() + duration)
end

function Survival.update(self: Service, dt: number)
	local humanoid = self.humanoid
	if not humanoid or self.character ~= self.owner.Character or humanoid.Health <= 0 then return end
	local maximum = Upgrades.stat(self.owner, "MaxHealth")
	if os.clock() < self.repairUntil then humanoid.Health = math.min(maximum, humanoid.Health + dt * 3) end
	if humanoid.MaxHealth ~= maximum then
		local health = humanoid.Health + math.max(0, maximum - humanoid.MaxHealth)
		humanoid.MaxHealth = maximum
		humanoid.Health = math.min(maximum, health)
	end
	local speed = Upgrades.stat(self.owner, "WalkSpeed") * (if os.clock() < self.slowUntil then 0.72 else 1)
	if humanoid.WalkSpeed ~= speed then humanoid.WalkSpeed = speed end
	if humanoid.Health < maximum and os.clock() - self.lastHit >= Config.RegenDelay then
		humanoid.Health = math.min(maximum, humanoid.Health + Upgrades.stat(self.owner, "HealthRegen") * dt)
	end
end

function Survival.dash(self: Service, protection: number?, speedMultiplier: number?): boolean
	local now = os.clock()
	local root = self:target(self.encounterCenter)
	if not root or now < self.nextDash then return false end
	local direction = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if direction.Magnitude < 0.01 then return false end
	local cooldown = math.max(Config.MinimumDashCooldown, Upgrades.stat(self.owner, "DashCooldown"))
	self.nextDash = now + cooldown
	self.owner:SetAttribute("DodgeReadyAt", Workspace:GetServerTimeNow() + cooldown)
	self.protectedUntil = math.max(self.protectedUntil, now + (protection or Config.DashProtection))
	local speed = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = direction.Unit * Config.DashSpeed * (speedMultiplier or 1) + Vector3.yAxis * speed.Y
	return true
end

return Survival
