--!strict

local SourcedVisuals = require(script.Parent.SourcedVisuals)

local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Arena = require(script.Parent.Config.Arena)
local Config = require(script.Parent.Config.Creatures)
local Upgrades = require(script.Parent.UpgradeService)
local Definitions = require(ReplicatedStorage.FactoryShared.CreatureVariants)
local FactoryConfig = require(script.Parent.Config.Factory)
local Survival = require(script.Parent.SurvivalService)
local Elites: { [string]: { color: Color3, fragments: number } } = require(script.Parent.Config.EliteSlimes)
local Cast = require(script.Parent.CombatCast)
local Kits = require(script.Parent.Config.CombatKits)
local Attacks = require(script.Parent.SlimeAttacks)
local Combat = require(script.Parent.Config.Survival)
local Pets = require(script.Parent.PetService)
local PetCatalog = require(ReplicatedStorage.FactoryShared.PetCatalog)
local PetRemote = ReplicatedStorage:WaitForChild("FactoryPets") :: RemoteEvent
local Events = require(script.Parent.WorldEvents)
local Biomes = require(ReplicatedStorage.FactoryShared.BiomeCatalog)
local Product = require(ReplicatedStorage.FactoryShared.ProductVariants)
local Variants = {}

type Variant = {
	id: string, name: string, trait: string?, health: number, speed: number, fleeSpeed: number, fleeDuration: number,
	size: Vector3, color: Color3, yield: number, halfX: number, halfZ: number,
}

for id, definition in Definitions.ById do
	local size = definition.size or Config.Size
	local item: Variant = {
		id = id, name = definition.name, trait = definition.trait,
		health = definition.health or Config.MaxHealth,
		speed = definition.speed or Config.MoveSpeed,
		fleeSpeed = definition.fleeSpeed or Config.FleeSpeed,
		fleeDuration = definition.fleeDuration or Config.FleeDuration,
		size = size, color = definition.color or Config.Color, yield = definition.yield or FactoryConfig.UnitsPerCreature,
		halfX = (Arena.Size.X - size.X) / 2, halfZ = (Arena.Size.Y - size.Z) / 2,
	}
	assert(item.halfX > 0 and item.halfZ > 0 and size.Y > 0, "Creature must fit in the arena: " .. id)
	assert(item.health > 0 and item.speed >= 0 and item.fleeSpeed >= item.speed and item.fleeDuration >= 0,
		"Invalid creature variant: " .. id)
	assert(definition.weight > 0 and item.yield >= 0 and item.yield % 1 == 0, "Invalid spawn weight or yield: " .. id)
	Variants[id] = table.freeze(item)
end

type Creature = {
	elite: string?, secondaryElite: string?, armor: number, boss: boolean, slowUntil: number,
	part: Part,
	variant: Variant,
	productId: string,
	encounterTier: number?,
	health: number,
	index: number,
	position: Vector3,
	destination: Vector3,
	idleRemaining: number,
	fleeRemaining: number,
	fleeDirection: Vector3,
	nextAttack: number,
	windupUntil: number,
	lungeTarget: Vector3?,
}

local elitePools = {
	factory = { "Armored", "Berserker", "Volatile" },
	frozen = { "Armored", "Stormbound", "Shielding", "Juggernaut" },
	volcanic = { "Berserker", "Volatile", "Juggernaut", "Commanding" },
	mutant = { "Vampiric", "Linked", "Replicating", "Shielding" },
	orbital = { "Phasewalking", "Reflective", "Stormbound", "Commanding" },
}
local CreatureService = {}
CreatureService.__index = CreatureService

function CreatureService.new(folder: Folder, center: Vector3, owner: Player, survival: Survival.Service, onDeath: ((Vector3, Player?, number, string, number?) -> ())?)
	assert(Config.SpawnInterval > 0 and Config.SimulationStep > 0, "Intervals must be positive")
	assert(Config.MaxSimulationDelta >= Config.SimulationStep, "Simulation delta must cover a step")
	assert(Config.MaxPopulation >= 0 and Config.MaxPopulation % 1 == 0, "Population must be a nonnegative integer")
	assert(Config.MaxHealth > 0 and Config.MoveSpeed >= 0, "Invalid creature health or speed")
	assert(Config.FleeSpeed >= Config.MoveSpeed and Config.FleeDuration >= 0, "Invalid flee speed or duration")
	assert(Config.IdleTimeMin >= 0 and Config.IdleTimeMax >= Config.IdleTimeMin, "Invalid idle times")

	return setmetatable({
		folder = folder, center = center, owner = owner,
		onDeath = onDeath, survival = survival, attacks = Attacks.new(survival, folder.Parent or folder),
		biome = "factory", expedition = false, expeditionAllies = {} :: { [Player]: boolean }, eliteCasts = {} :: { Cast.State },
		weights = nil :: { [string]: number }?,
		spawnTable = {} :: { { variant: Variant, threshold: number } },
		totalWeight = 0,
		random = Random.new(),
		live = {} :: { Creature },
		byPart = {} :: { [BasePart]: Creature },
		moveParts = {} :: { BasePart },
		moveFrames = {} :: { CFrame },
		encounter = nil :: Part?, movementElapsed = 0,
		spawnElapsed = 0,
	}, CreatureService)
end

export type Service = typeof(CreatureService.new(nil :: any, Vector3.zero, nil :: any, nil :: any, nil))

local function randomPosition(self: Service, variant: Variant): Vector3
	return self.center + Vector3.new(self.random:NextNumber(-variant.halfX, variant.halfX),
		variant.size.Y / 2, self.random:NextNumber(-variant.halfZ, variant.halfZ))
end

local function selectVariant(self: Service): Variant
	local weights = Upgrades.spawnWeights(self.owner)
	if weights ~= self.weights then
		self.weights = weights
		self.totalWeight = 0
		table.clear(self.spawnTable)
		local pool = Definitions.Pools[self.biome]
		for _, id in pool or Definitions.Order do
			local weight = if pool then Variants[id] and Definitions.ById[id].weight else weights[id]
			if weight then
				self.totalWeight += weight
				table.insert(self.spawnTable, { variant = Variants[id], threshold = self.totalWeight })
			end
		end
	end

	local roll = self.random:NextNumber(0, self.totalWeight)
	for _, entry in self.spawnTable do
		if roll < entry.threshold then
			return entry.variant
		end
	end
	return self.spawnTable[#self.spawnTable].variant
end

function CreatureService.queryFolder(self: Service): Folder
	return self.folder
end

local function spawnCreature(self: Service, encounterTier: number, eventVariant: string?, eventId: number?, splitChild: boolean?, modifier: string?, boss: boolean?, second: string?)
	local golden, shinyBonus = Events.spawnBonuses()
	local variant = if encounterTier > 0 then Variants[PetCatalog.Tiers[encounterTier]]
		elseif eventVariant then Variants[eventVariant]
		elseif golden > 0 and self.random:NextNumber(0, 100) < golden then Variants.golden
		else selectVariant(self)
	if encounterTier > 0 then
		local enlarged = table.clone(variant)
		enlarged.size *= PetCatalog.EncounterSize
		enlarged.halfX = (Arena.Size.X - enlarged.size.X) / 2
		enlarged.halfZ = (Arena.Size.Y - enlarged.size.Z) / 2
		enlarged.health *= PetCatalog.EncounterHealth
		variant = enlarged
	end
	if splitChild then
		local small = table.clone(variant)
		small.trait, small.size, small.health, small.yield = nil, variant.size * 0.60, variant.health * 0.32, 0
		variant = small
	end
	local pool = elitePools[self.biome]
	if not modifier and not self.expedition and not splitChild and not eventId and encounterTier == 0 and pool
		and self.random:NextNumber() < 0.065 then modifier = pool[self.random:NextInteger(1, #pool)] end
	if not second and modifier and not self.expedition and not eventVariant and pool and self.biome ~= "factory"
		and (modifier == "Armored" or modifier == "Phasewalking") and self.random:NextNumber() < 0.22 then second = "Stormbound" end
	local elite = if modifier then Elites[modifier] else nil
	if elite then
		local stronger = table.clone(variant)
		stronger.health = math.floor(variant.health * (if boss then 4 else 1.55))
		stronger.yield = math.floor(variant.yield * (if boss then 3 else 1.6)) + 1
		variant = stronger
	end
	local position = randomPosition(self, variant)
	local shiny = self.random:NextNumber() < math.min(100, Upgrades.stat(self.owner, "ShinyChance") + shinyBonus) / 100
	local productId = if shiny then Product.shiny(variant.id) else variant.id
	local color = if shiny then variant.color:Lerp(Color3.fromRGB(255, 240, 181), 0.28) else variant.color
	local part = Instance.new("Part")
	part.Name = if variant.id == "common" then "Creature" else variant.name .. " Creature"
	part.Size = variant.size
	part.Position = position
	part.Color = color
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = true
	part.CastShadow = false
	part:SetAttribute("Health", variant.health)
	part:SetAttribute("Variant", variant.id)
	if elite and modifier then
		part.Name = (if boss then "Expedition Guardian · " else "") .. modifier .. " " .. variant.name
		part:SetAttribute("EliteModifier", modifier)
		if second then part.Name ..= " + " .. second; part:SetAttribute("EliteSecondary", second) end
		local outline = Instance.new("Highlight")
		outline.Name, outline.Adornee, outline.Parent = "EliteOutline", part, part
		outline.FillColor, outline.OutlineColor, outline.FillTransparency = elite.color, elite.color, 0.85
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
	end
	part:SetAttribute("BiomeTrait", variant.trait)
	part:SetAttribute("FactoryEventId", eventId)
	part:SetAttribute("Shiny", shiny or encounterTier > 0)
	CollectionService:AddTag(part, "FactorySlime")
	-- The source slime looks along +X. Turn its face toward Roblox forward.
	if SourcedVisuals.attach("SourcedCreature", part, variant.size, CFrame.Angles(0, math.pi / 2, 0),
		color, if shiny then Enum.Material.Metal else Enum.Material.SmoothPlastic) then
		part.Transparency = 1
	end

	local creature = {
		part = part,
		variant = variant, productId = productId, encounterTier = if encounterTier > 0 then encounterTier else nil,
		health = variant.health, slowUntil = 0, elite = modifier, secondaryElite = second, armor = if modifier == "Armored" then variant.health * 0.28 else 0, boss = boss == true,
		index = #self.live + 1,
		position = position,
		destination = randomPosition(self, variant),
		idleRemaining = 0,
		fleeRemaining = 0,
		fleeDirection = Vector3.zero, nextAttack = 0, windupUntil = 0, lungeTarget = nil,
	}
	self.live[creature.index] = creature
	self.byPart[part] = creature
	part.Parent = self.folder
	if encounterTier > 0 then
		self.encounter = part
		local billboard = Instance.new("BillboardGui")
		billboard.Size, billboard.StudsOffsetWorldSpace = UDim2.fromOffset(155, 37), Vector3.yAxis * (variant.size.Y / 2 + 1)
		billboard.MaxDistance, billboard.Parent = 95, part
		local label = Instance.new("TextLabel")
		label.Size, label.BackgroundColor3 = UDim2.fromScale(1, 0.72), Color3.fromRGB(28, 41, 61)
		label.Text, label.TextColor3 = "RARE " .. string.upper(variant.name), Color3.fromRGB(255, 221, 126)
		label.Font, label.TextScaled, label.Parent = Enum.Font.GothamBold, true, billboard
		local bar = Instance.new("Frame")
		bar.Size, bar.Position = UDim2.fromScale(1, 0.19), UDim2.fromScale(0, 0.78)
		bar.BackgroundColor3, bar.BorderSizePixel, bar.Parent = Color3.fromRGB(242, 166, 74), 0, billboard
		part:GetAttributeChangedSignal("Health"):Connect(function()
			bar.Size = UDim2.fromScale(math.clamp((part:GetAttribute("Health") :: number) / variant.health, 0, 1), 0.19)
		end)
		part.CanQuery = true
		PetRemote:FireClient(self.owner, "Rare " .. variant.name .. " slime appeared. Defeat it for a pet crate!")
	end
end

function CreatureService.contains(self: Service, part: BasePart): boolean
	return self.byPart[part] ~= nil
end

function CreatureService.damage(self: Service, part: BasePart, amount: number, origin: Vector3, killer: Player?): (number?, number?)
	if killer ~= self.owner and not (killer and self.expeditionAllies[killer]) then
		return nil, nil
	end
	local creature = self.byPart[part]
	if not creature then
		return nil, nil
	end

	if (creature.variant.trait == "shield" or Kits.Slimes[creature.variant.id].effect == "guard") and os.clock() < creature.windupUntil then amount *= 0.52 end
	if creature.armor > 0 then
		local absorbed = math.min(creature.armor, amount)
		creature.armor -= absorbed
		amount -= absorbed
		part:SetAttribute("EliteArmor", creature.armor)
	end
	do
		for _, other in self.live do
			if other ~= creature and (other.position - creature.position).Magnitude <= 9 then
				if creature.elite == "Linked" or (other.elite == "Shielding" and os.clock() < other.windupUntil) then amount *= 0.72; break end
			end
		end
		if creature.elite == "Reflective" and amount > 0 and os.clock() < creature.windupUntil then
			local target = self.survival:target()
			if target then self.survival:damage(target, math.min(8, amount * 0.24), creature.position, 0) end
			amount *= 0.6
		end
	end
	creature.health -= amount
	if creature.health > 0 then
		part:SetAttribute("Health", creature.health)
		if creature.boss and creature.health <= creature.variant.health * 0.5 and part:GetAttribute("GuardianPhase") ~= 2 then
			part:SetAttribute("GuardianPhase", 2)
			local origin = Vector3.new(creature.position.X, self.center.Y + 0.10, creature.position.Z)
			table.insert(self.eliteCasts, Cast.start(self.folder, "Guardian Shockwave", "ring", origin, origin, 12, 1.3, 16,
				Color3.fromRGB(255, 172, 70), os.clock()))
			creature.nextAttack = math.max(creature.nextAttack, os.clock() + 2.6)
		end
		if creature.variant.id == "golden" and creature.variant.fleeDuration > 0 then
			local away = creature.position - origin
			local heading = Vector3.new(away.X, 0, away.Z)
			if heading.Magnitude == 0 then
				local angle = self.random:NextNumber(0, 2 * math.pi)
				heading = Vector3.new(math.cos(angle), 0, math.sin(angle))
			end
			creature.fleeDirection = heading.Unit
			creature.fleeRemaining = creature.variant.fleeDuration
			creature.idleRemaining = 0
		end
		return creature.health, creature.variant.health
	end

	local lastIndex = #self.live
	local last = self.live[lastIndex]
	self.live[creature.index] = last
	last.index = creature.index
	self.live[lastIndex] = nil
	self.byPart[part] = nil
	-- The live registry and collision disappear now. Clients use the remaining
	-- replicated shell for a short death pose; drops still spawn this tick.
	part.CanQuery = false
	part:SetAttribute("Health", 0)
	Debris:AddItem(part, 0.30)
	if creature.encounterTier then
		self.encounter = nil
		Pets.award(self.owner, creature.encounterTier)
		PetRemote:FireClient(self.owner, "Pet crate earned.")
	end
	if creature.elite == "Volatile" then
		local position = Vector3.new(creature.position.X, self.center.Y + 0.1, creature.position.Z)
		table.insert(self.eliteCasts, Cast.start(self.folder, "Volatile Burst", "circle", position, position, 4, 0.9, 14,
			Color3.fromRGB(255, 120, 60), os.clock()))
	end
	if not self.expedition and (creature.variant.trait == "split" or creature.elite == "Replicating") and not part:GetAttribute("FactoryEventId") then
		for _ = 1, math.min(2, math.max(0, Upgrades.stat(self.owner, "Population") - #self.live)) do
			spawnCreature(self, 0, creature.variant.id, nil, true)
		end
	end
	if killer then Events.kill(killer, creature.productId, part:GetAttribute("FactoryEventId") :: number?) end
	if self.onDeath then
		self.onDeath(creature.position, killer, creature.variant.yield, creature.productId,
			if creature.elite then Elites[creature.elite].fragments + (if creature.secondaryElite then Elites[creature.secondaryElite].fragments else 0) else nil)
	end
	return 0, creature.variant.health
end

local function reflectAxis(position: number, direction: number, halfExtent: number): (number, number)
	if position >= -halfExtent and position <= halfExtent then
		return position, direction
	end

	local width = 2 * halfExtent
	local phase = (position + halfExtent) % (2 * width)
	if phase < width then
		return phase - halfExtent, direction
	end
	return 3 * halfExtent - phase, -direction
end

local function moveFleeing(self: Service, creature: Creature, dt: number)
	local time = math.min(creature.fleeRemaining, dt)
	local direction = creature.fleeDirection
	local projected = creature.position - self.center + direction * (creature.variant.fleeSpeed * time)
	local x, directionX = reflectAxis(projected.X, direction.X, creature.variant.halfX)
	local z, directionZ = reflectAxis(projected.Z, direction.Z, creature.variant.halfZ)
	creature.position = self.center + Vector3.new(x, projected.Y, z)
	creature.fleeDirection = Vector3.new(directionX, 0, directionZ)
	creature.fleeRemaining -= time
	if creature.fleeRemaining == 0 then
		creature.destination = randomPosition(self, creature.variant)
	end
end

local function moveWandering(self: Service, creature: Creature, dt: number): boolean
	if creature.idleRemaining > 0 then
		creature.idleRemaining -= dt
		return false
	end

	local travel = creature.variant.speed * dt
	local offset = creature.destination - creature.position
	local distance = offset.Magnitude
	if distance <= travel then
		creature.position = creature.destination
		creature.destination = randomPosition(self, creature.variant)
		creature.idleRemaining = self.random:NextNumber(Config.IdleTimeMin, Config.IdleTimeMax)
	elseif travel > 0 then
		creature.position += offset * (travel / distance)
	else
		return false
	end
	return true
end

local function moveCombat(self: Service, creature: Creature, target: BasePart, dt: number, now: number): boolean
	local variant = creature.variant
	local offset = (target.Position - creature.position) * Vector3.new(1, 0, 1)
	local distance = offset.Magnitude
	if distance > Combat.AggroRange then return false end
	if distance < 0.05 then offset, distance = Vector3.xAxis * 0.05, 0.05 end
	if variant.id == "golden" and now >= creature.windupUntil and now < creature.nextAttack then
		if distance > Combat.EvadeRange then return false end
		creature.fleeDirection = -offset.Unit
		creature.fleeRemaining = 0.25
		moveFleeing(self, creature, dt)
		return true
	end
	if now < creature.windupUntil then
		local landing = creature.lungeTarget
		if landing and creature.windupUntil - now <= Combat.LungeDuration then
			local delta = (landing - creature.position) * Vector3.new(1, 0, 1)
			local step = math.min(delta.Magnitude, Combat.LungeSpeed * dt)
			if step > 0.01 then
				local nextPosition = creature.position + delta.Unit * step - self.center
				creature.position = self.center + Vector3.new(math.clamp(nextPosition.X, -variant.halfX, variant.halfX),
					nextPosition.Y, math.clamp(nextPosition.Z, -variant.halfZ, variant.halfZ))
			end
		end
		return true
	end
	creature.lungeTarget = nil
	local attack = Kits.Slimes[variant.id]
	local elite = creature.elite
	local berserk = elite == "Berserker" and creature.health <= variant.health * 0.4
	if not attack then return false end
	if now >= creature.nextAttack then
		local nextAttack = self.attacks:begin(creature.part, variant.id, target, now, creature.secondaryElite or elite)
		if nextAttack and elite == "Commanding" then
			for _, nearby in self.live do
				if nearby ~= creature and (nearby.position - creature.position).Magnitude <= 11 then
					nearby.nextAttack = math.min(nearby.nextAttack, now + 0.9)
				end
			end
		end
		if nextAttack then
			creature.nextAttack, creature.windupUntil = nextAttack - (if berserk then 0.55 else 0), now + attack.windup
			if attack.kind == "charge" or attack.kind == "jump" then creature.lungeTarget = target.Position end
			if variant.trait == "blink" or elite == "Phasewalking" then
				creature.position = randomPosition(self, variant)
			elseif variant.trait == "heal" then
				local healed = 0
				for _, nearby in self.live do
					if nearby ~= creature and nearby.health < nearby.variant.health and (nearby.position - creature.position).Magnitude < 8 then
						nearby.health = math.min(nearby.variant.health, nearby.health + 9)
						nearby.part:SetAttribute("Health", nearby.health)
						healed += 1
						if healed == 2 then break end
					end
				end
			end
			return true
		end
	end
	if now < creature.nextAttack - attack.recovery * 0.5 or distance <= attack.reach * 0.72 then return true end

	-- The creature field has no interior obstacles. Clamp every chase step to
	-- its arena bounds and resume wandering when the owner leaves the field.
	local travel = math.min(distance, variant.speed * dt * (if berserk then 1.55 else 1) * (if now < creature.slowUntil then 0.42 else 1))
	local nextPosition = creature.position + offset.Unit * travel - self.center
	creature.position = self.center + Vector3.new(math.clamp(nextPosition.X, -variant.halfX, variant.halfX),
		nextPosition.Y, math.clamp(nextPosition.Z, -variant.halfZ, variant.halfZ))
	return true
end

function CreatureService.setBiome(self: Service, biome: string)
	if self.biome == biome or not Biomes.ById[biome] then return end
	for index = #self.live, 1, -1 do
		local creature = self.live[index]
		if creature.encounterTier or creature.part:GetAttribute("FactoryEventId") then continue end
		self.byPart[creature.part] = nil
		local last = self.live[#self.live]
		self.live[index], last.index = last, index
		self.live[#self.live] = nil
		creature.part:Destroy()
	end
	self.biome, self.weights = biome, nil
end

function CreatureService.spawnEventWave(self: Service, serial: number, variant: string, count: number): number
	for _ = 1, count do spawnCreature(self, 0, variant, serial) end
	return count
end

function CreatureService.clearEvent(self: Service, serial: number)
	for index = #self.live, 1, -1 do
		local creature = self.live[index]
		if creature.part:GetAttribute("FactoryEventId") == serial then
			local last = self.live[#self.live]
			self.live[index], last.index = last, index
			self.live[#self.live] = nil
			self.byPart[creature.part] = nil
			creature.part:Destroy()
		end
	end
end

function CreatureService.spawnForTesting(self: Service, variant: string, count: number, modifier: string?): boolean
	if not Variants[variant] or (modifier and not Elites[modifier]) or count < 1 or count > 12 or count % 1 ~= 0 then return false end
	if #self.live + count > Upgrades.stat(self.owner, "Population") + 12 then return false end
	for _ = 1, count do spawnCreature(self, 0, variant, nil, false, modifier) end
	return true
end

function CreatureService.spawnRareEncounter(self: Service): boolean
	if self.encounter then return false end
	local tier = PetCatalog.RegionalTiers[self.biome]
	if not tier then
		local weights = Upgrades.spawnWeights(self.owner)
		tier = 1
		for index, id in Definitions.Order do
			if weights[id] then tier = index end
		end
	end
	spawnCreature(self, tier)
	return true
end

function CreatureService.applyAbility(self: Service, id: string, center: Vector3, duration: number, rangeBonus: number?, pushBonus: number?, damageBonus: number?)
	for index = #self.live, 1, -1 do
		local creature = self.live[index]
		local delta = (creature.position - center) * Vector3.new(1, 0, 1)
		if creature.boss or delta.Magnitude > 13 + (rangeBonus or 0) or not self.survival:clear(center, creature.position) then continue end
		if duration > 0 then creature.slowUntil = math.max(creature.slowUntil, os.clock() + duration) end
		if id == "time_distortion" then
			creature.nextAttack = math.max(creature.nextAttack, os.clock() + 1.5 + (pushBonus or 0))
		elseif delta.Magnitude > 0.1 and creature.elite ~= "Juggernaut" then
			local offset = delta.Unit * (if id == "gravity_bomb" then -math.min(6 + (pushBonus or 0), delta.Magnitude) else 5 + (pushBonus or 0))
			local radius = creature.variant
			local p = creature.position + offset - self.center
			creature.position = self.center + Vector3.new(math.clamp(p.X, -radius.halfX, radius.halfX),
				p.Y, math.clamp(p.Z, -radius.halfZ, radius.halfZ))
		end
		local damage = (if id == "shockwave" then 22 else 0) + (damageBonus or 0)
		if damage > 0 then self:damage(creature.part, damage, center, self.owner) end
	end
end

function CreatureService.spawnExpedition(self: Service, variant: string, modifier: string?, boss: boolean?, second: string?)
	assert(self.expedition and Variants[variant])
	spawnCreature(self, 0, variant, nil, false, modifier, boss, second)
end

function CreatureService.clearExpedition(self: Service)
	assert(self.expedition)
	for _, creature in self.live do creature.part:Destroy() end
	table.clear(self.live)
	table.clear(self.byPart)
	for _, strike in self.attacks.pending do Cast.clear(strike.cast) end
	table.clear(self.attacks.pending)
	for _, cast in self.eliteCasts do Cast.clear(cast) end
	table.clear(self.eliteCasts)
end

function CreatureService.remaining(self: Service): number
	return #self.live
end

function CreatureService.update(self: Service, dt: number)
	local openSlots = Upgrades.stat(self.owner, "Population") - #self.live
	if openSlots > 0 and not self.expedition then
		local interval = 1 / Upgrades.stat(self.owner, "SpawnRate")
		self.spawnElapsed += dt
		local spawnCount = math.min(openSlots, math.floor(self.spawnElapsed / interval))
		self.spawnElapsed -= spawnCount * interval
		for _ = 1, spawnCount do
			spawnCreature(self, 0)
		end
		if spawnCount == openSlots then
			self.spawnElapsed = 0
		end
	end

	self.movementElapsed += dt
	if self.movementElapsed < Config.SimulationStep then
		return
	end

	local elapsed = math.min(self.movementElapsed, Config.MaxSimulationDelta)
	self.movementElapsed = 0
	table.clear(self.moveParts)
	table.clear(self.moveFrames)
	local target, now = self.survival:target(), os.clock()
	self.attacks:update(target, now)
	for index = #self.eliteCasts, 1, -1 do
		if Cast.update(self.eliteCasts[index], now, if target then { target } else {}, self.center.Y, function(root, damage, origin)
			self.survival:damage(root, damage, origin + Vector3.yAxis, 10)
		end) then table.remove(self.eliteCasts, index) end
	end
	if not self.expedition and target and not self.encounter and Pets.advance(self.owner, elapsed) then
		self:spawnRareEncounter()
	end
	for _, creature in self.live do
		local heal = creature.part:GetAttribute("EliteHeal")
		if typeof(heal) == "number" then
			creature.part:SetAttribute("EliteHeal", nil)
			creature.health = math.min(creature.variant.health, creature.health + heal)
			creature.part:SetAttribute("Health", creature.health)
		end
		if creature.fleeRemaining > 0 then
			moveFleeing(self, creature, elapsed)
		elseif not (target and moveCombat(self, creature, target, elapsed, now)) and not moveWandering(self, creature, elapsed) then
			continue
		end

		table.insert(self.moveParts, creature.part)
		table.insert(self.moveFrames, CFrame.new(creature.position))
	end

	if #self.moveParts > 0 then
		Workspace:BulkMoveTo(self.moveParts, self.moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return CreatureService
