--!strict

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage").FactoryShared
local Combat = require(Shared.CombatConfig)
local Plot = require(Shared.PlotConfig)
local Access = require(script.Parent.PlotAccess)
local Weapons = require(Shared.WeaponCatalog)
local Tuning = require(script.Parent.Config.Weapons)
local CreatureService = require(script.Parent.CreatureService)
local Journey = require(script.Parent.ProgressionService)
local Boss = require(script.Parent.SharedBoss)
local Upgrades = require(script.Parent.UpgradeService)

type State = {
	nextRequest: number, nextAttack: number, expires: number, direction: Vector3,
	heldTool: Tool?,
}
type Projectile = {
	owner: Player, id: string, weapon: Weapons.Weapon, serial: number, start: Vector3,
	position: Vector3, direction: Vector3, remaining: number, params: RaycastParams,
}

local Service = {}
Service.__index = Service
local nextProjectile = 0
local function equipped(player: Player, center: Vector3): (Tool?, string?, BasePart?, Model?)
	local character = player.Character
	if not character or not character:IsDescendantOf(Workspace) then
		return nil, nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	local tool = character:FindFirstChildOfClass("Tool")
	if not humanoid or humanoid.Health <= 0 or not head or not head:IsA("BasePart") or not tool or not tool.Enabled
		or (not Access.contains(center, head.Position) and not Boss.isFighting(player)) then
		return nil, nil, nil, nil
	end

	local id = tool:GetAttribute("WeaponId")
	if typeof(id) ~= "string" or not Upgrades.canUseWeapon(player, id) then
		return nil, nil, nil, nil
	end
	return tool, id, head, character
end

function Service.new(remote: RemoteEvent, creatures: CreatureService.Service, _root: Instance, owner: Player, center: Vector3)
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { creatures:queryFolder() }
	return setmetatable({
		remote = remote, owner = owner, center = center, creatures = creatures, overlap = overlap, random = Random.new(),
		states = {} :: { [Player]: State }, projectiles = {} :: { Projectile },
	}, Service)
end

export type Runtime = typeof(Service.new(nil :: any, nil :: any, nil :: any, nil :: any, Vector3.zero))

local function rayParams(character: Model): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true
	params.CollisionGroup = Plot.QueryGroup
	return params
end

local function reportHit(self: Runtime, owner: Player, target: BasePart?, health: number, maxHealth: number?)
	if owner.Parent == Players then
		self.remote:FireClient(owner, "hit", if health > 0 then target else nil, health, maxHealth)
	end
end

local function weaponDamage(self: Runtime, owner: Player, target: BasePart, amount: number, origin: Vector3, id: string): (number?, number?)
	local previous = target:GetAttribute("Health")
	local strength = amount * (1 + Upgrades.stat(owner, "WeaponPower") / 100)
	local critical = self.random:NextNumber() < Upgrades.stat(owner, "CriticalChance") / 100
	if critical then strength *= Upgrades.stat(owner, "CriticalPower") / 100 end
	local health, maxHealth
	if Boss.contains(target) then health, maxHealth = Boss.damage(owner, target, strength)
	else health, maxHealth = self.creatures:damage(target, strength, origin, owner) end
	if health ~= nil and typeof(previous) == "number" and owner.Parent == Players then
		if previous > health then Journey.recordWeaponHit(owner, id) end
		self.remote:FireClient(owner, "damageNumber", target.Position, previous - health, critical)
	end
	return health, maxHealth
end

local function feedback(self: Runtime, owner: Player, target: BasePart, amount: number, origin: Vector3, id: string)
	local health, maxHealth = weaponDamage(self, owner, target, amount, origin, id)
	if health ~= nil then reportHit(self, owner, target, health, maxHealth) end
end

local function emit(self: Runtime, owner: Player, id: string, kind: string, origin: Vector3,
	finish: Vector3, impacted: boolean, details: { Vector3 } | number?, muzzle: Vector3?)
	for _, player in Players:GetPlayers() do
		local head = player.Character and player.Character:FindFirstChild("Head")
		if player == owner or (head and head:IsA("BasePart")
			and math.min((head.Position - origin).Magnitude, (head.Position - finish).Magnitude) <= Tuning.EffectDistance) then
			self.remote:FireClient(player, "fx", owner.UserId, id, kind, origin, finish, impacted, details, muzzle)
		end
	end
end

local function melee(self: Runtime, owner: Player, id: string, weapon: Weapons.Weapon,
	origin: Vector3, direction: Vector3, params: RaycastParams)
	local range = weapon.range + Upgrades.stat(owner, "MeleeRange") - Combat.Range
	local amount = weapon.damage + Upgrades.stat(owner, "MeleeDamage") - Combat.Damage
	local reach = direction * range
	local hit = Workspace:Raycast(origin, reach, params)
	local target = hit and hit.Instance
	if not target or not (self.creatures:contains(target) or Boss.contains(target)) then
		target = nil
		local radius = weapon.aimRadius or 0
		local sweep = if radius > 0 then Workspace:Spherecast(origin, radius, reach, params) else nil
		if sweep and (self.creatures:contains(sweep.Instance) or Boss.contains(sweep.Instance)) and (sweep.Position - origin).Magnitude <= range then
			local sight = Workspace:Raycast(origin, sweep.Instance.Position - origin, params)
			if sight and sight.Instance == sweep.Instance then
				target, hit = sight.Instance, sight
			end
		end
	end
	local finish = if hit then hit.Position else origin + reach
	emit(self, owner, id, "swing", origin, finish, target ~= nil)
	if target then
		feedback(self, owner, target, amount, origin, id)
	end
end

local function hitscan(self: Runtime, owner: Player, id: string, weapon: Weapons.Weapon,
	origin: Vector3, aim: Vector3, params: RaycastParams, muzzle: Vector3?)
	local pellets = weapon.pellets or 1
	local spread = weapon.spread or 0
	local up = if math.abs(aim.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	local basis = if spread > 0 then CFrame.lookAt(Vector3.zero, aim, up) else nil
	local hits: { [BasePart]: number } = {}
	local finish = origin + aim * weapon.range
	local impacted = false
	local ends = table.create(pellets) :: { Vector3 }
	for i = 1, pellets do
		local direction = aim
		if basis and (i > 1 or pellets == 1) then
			direction = (aim + basis.RightVector * self.random:NextNumber(-spread, spread)
				+ basis.UpVector * self.random:NextNumber(-spread, spread)).Unit
		end
		local hit = Workspace:Raycast(origin, direction * weapon.range, params)
		ends[i] = if hit then hit.Position else origin + direction * weapon.range
		if i == 1 and hit then
			finish, impacted = hit.Position, true
		end
		if hit and (self.creatures:contains(hit.Instance) or Boss.contains(hit.Instance)) then
			local amount = if weapon.mode == "Continuous" then weapon.damage * weapon.interval else weapon.damage
			hits[hit.Instance] = (hits[hit.Instance] or 0) + amount
		end
	end
	emit(self, owner, id, if weapon.mode == "Continuous" then "beam" else "trace", origin, finish, impacted, ends, muzzle)
	for target, amount in hits do
		feedback(self, owner, target, amount, origin, id)
	end
end

local function launch(self: Runtime, owner: Player, id: string, weapon: Weapons.Weapon,
	origin: Vector3, direction: Vector3, params: RaycastParams, muzzle: Vector3?)
	if #self.projectiles >= Tuning.MaxProjectiles then
		return
	end
	nextProjectile += 1
	table.insert(self.projectiles, {
		owner = owner, id = id, weapon = weapon, serial = nextProjectile, start = origin, position = origin,
		direction = direction, remaining = weapon.range, params = params,
	})
	emit(self, owner, id, "launch", origin, origin + direction * weapon.range, false, nextProjectile, muzzle)
end

local function splash(self: Runtime, shot: Projectile, center: Vector3, radius: number, direct: BasePart?)
	local focus: BasePart? = nil
	local focusHealth, focusMaxHealth = 0, nil :: number?
	local nearest = math.huge
	local damaged = false
	if direct then
		local health, maxHealth = weaponDamage(self, shot.owner, direct, shot.weapon.damage, center, shot.id)
		damaged = health ~= nil
		if health and health > 0 then
			focus, focusHealth, focusMaxHealth = direct, health, maxHealth
			nearest = 0
		end
	end

	for _, target in Workspace:GetPartBoundsInRadius(center, radius, self.overlap) do
		if target == direct or not (self.creatures:contains(target) or Boss.contains(target)) then
			continue
		end
		local offset = target.Position - center
		local distance = offset.Magnitude
		if distance <= radius then
			local sight = if distance > 0 then Workspace:Raycast(center, offset, shot.params) else nil
			if not sight or sight.Instance == target then
				local health, maxHealth = weaponDamage(self, shot.owner, target, shot.weapon.damage, center, shot.id)
				damaged = damaged or health ~= nil
				if health and health > 0 and distance < nearest then
					focus, focusHealth, focusMaxHealth = target, health, maxHealth
					nearest = distance
				end
			end
		end
	end

	-- The client displays one bar. Send one result after all blast damage is applied.
	if damaged then
		reportHit(self, shot.owner, focus, focusHealth, focusMaxHealth)
	end
end

local function fire(self: Runtime, player: Player, tool: Tool, id: string, head: BasePart,
	character: Model, state: State, now: number)
	if now < state.nextAttack then
		return
	end
	local weapon = Weapons.ById[id]
	local interval = weapon.interval
	if weapon.mode == "Melee" then
		interval = math.max(Tuning.MinimumInterval, interval + Upgrades.stat(player, "MeleeCooldown") - Combat.Cooldown)
	end
	local arena = Boss.targets()
	self.overlap.FilterDescendantsInstances = if arena then { self.creatures:queryFolder(), arena } else { self.creatures:queryFolder() }
	state.nextAttack = now + math.max(Tuning.MinimumInterval, interval / (1 + Upgrades.stat(player, "AttackSpeed") / 100))

	local origin = head.Position
	local params = rayParams(character)
	local attachment = tool:FindFirstChild("Muzzle", true)
	local muzzle = if attachment and attachment:IsA("Attachment") then attachment.WorldPosition else nil
	if weapon.mode == "Melee" then
		melee(self, player, id, weapon, origin, state.direction, params)
	elseif weapon.mode == "Projectile" or weapon.mode == "Area" then
		launch(self, player, id, weapon, origin, state.direction, params, muzzle)
	else
		hitscan(self, player, id, weapon, origin, state.direction, params, muzzle)
	end
end

function Service.reset(self: Runtime)
	for _, shot in self.projectiles do
		emit(self, shot.owner, shot.id, "expire", shot.start, shot.position, false, shot.serial)
	end
	table.clear(self.projectiles)
	table.clear(self.states)
end

function Service.handle(self: Runtime, player: Player, action: unknown, direction: unknown)
	if player ~= self.owner then return end
	local state = self.states[player]
	if action == "stop" then
		if state then
			state.heldTool = nil
		end
		return
	end
	if (action ~= "press" and action ~= "hold") or typeof(direction) ~= "Vector3" then
		return
	end
	local magnitude = direction.Magnitude
	if not (magnitude > 0 and magnitude < math.huge) then
		return
	end
	local now = os.clock()
	if state and now < state.nextRequest then
		return
	end
	local tool, id, head, character = equipped(player, self.center)
	if not tool or not id or not head or not character then
		return
	end
	local weapon = Weapons.ById[id]
	if action == "hold" and not weapon.automatic then
		return
	end
	if not state then
		state = { nextRequest = 0, nextAttack = 0, expires = 0, direction = direction.Unit }
		self.states[player] = state
	end
	state.nextRequest = now + Tuning.MinRequestInterval
	state.direction = direction.Unit
	if weapon.automatic then
		state.heldTool = tool
		state.expires = now + Tuning.HoldTimeout
	else
		state.heldTool = nil
	end
	fire(self, player, tool, id, head, character, state, now)
end

function Service.update(self: Runtime, dt: number)
	local now = os.clock()
	for player, state in self.states do
		if state.heldTool then
			local tool, id, head, character = equipped(player, self.center)
			if tool ~= state.heldTool or now >= state.expires then
				state.heldTool = nil
			elseif tool and id and head and character then
				fire(self, player, tool, id, head, character, state, now)
			end
		end
	end

	local elapsed = math.min(dt, Tuning.MaxProjectileDelta)
	for i = #self.projectiles, 1, -1 do
		local shot = self.projectiles[i]
		local speed = assert(shot.weapon.projectileSpeed)
		local distance = math.min(shot.remaining, speed * elapsed)
		local offset = shot.direction * distance
		if shot.owner.Parent ~= Players then
			table.remove(self.projectiles, i)
			continue
		end

		local hit = Workspace:Raycast(shot.position, offset, shot.params)
		shot.remaining -= distance
		if hit or shot.remaining <= 0 then
			local center = if hit then hit.Position else shot.position + offset
			local radius = shot.weapon.blastRadius
			if radius then
				shot.params.RespectCanCollide = true
				local splashOrigin = if hit then center + hit.Normal * Tuning.ImpactOffset else center
				splash(self, shot, splashOrigin, radius, if hit then hit.Instance else nil)
			elseif hit and (self.creatures:contains(hit.Instance) or Boss.contains(hit.Instance)) then
				feedback(self, shot.owner, hit.Instance, shot.weapon.damage, shot.position, shot.id)
			end
			emit(self, shot.owner, shot.id, if radius then "blast" elseif hit then "impact" else "expire",
				shot.start, center, hit ~= nil or radius ~= nil, shot.serial)
			table.remove(self.projectiles, i)
		else
			shot.position += offset
		end
	end
end

return Service
