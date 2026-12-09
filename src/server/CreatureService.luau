--!strict

local Workspace = game:GetService("Workspace")
local Arena = require(script.Parent.Config.Arena)
local Config = require(script.Parent.Config.Creatures)

type Creature = {
	part: Part,
	health: number,
	index: number,
	position: Vector3,
	destination: Vector3,
	idleRemaining: number,
}

local CreatureService = {}
CreatureService.__index = CreatureService

function CreatureService.new(folder: Folder)
	local halfX = (Arena.Size.X - Config.Size.X) / 2
	local halfZ = (Arena.Size.Y - Config.Size.Z) / 2
	assert(halfX > 0 and halfZ > 0, "Arena dimensions must exceed creature dimensions")
	assert(Config.SpawnInterval > 0 and Config.SimulationStep > 0, "Intervals must be positive")
	assert(Config.MaxSimulationDelta >= Config.SimulationStep, "Simulation delta must cover a step")
	assert(Config.MaxPopulation >= 0 and Config.MaxPopulation % 1 == 0, "Population must be a nonnegative integer")
	assert(Config.MaxHealth > 0 and Config.MoveSpeed >= 0, "Invalid creature health or speed")
	assert(Config.IdleTimeMin >= 0 and Config.IdleTimeMax >= Config.IdleTimeMin, "Invalid idle times")

	return setmetatable({
		folder = folder,
		halfX = halfX,
		halfZ = halfZ,
		random = Random.new(),
		live = {} :: { Creature },
		byPart = {} :: { [BasePart]: Creature },
		moveParts = {} :: { BasePart },
		moveFrames = {} :: { CFrame },
		movementElapsed = 0,
		spawnElapsed = 0,
	}, CreatureService)
end

export type Service = typeof(CreatureService.new(nil :: any))

local function randomPosition(self: Service): Vector3
	return Arena.Center + Vector3.new(self.random:NextNumber(-self.halfX, self.halfX),
		Config.Size.Y / 2, self.random:NextNumber(-self.halfZ, self.halfZ))
end

local function spawnCreature(self: Service)
	local position = randomPosition(self)
	local part = Instance.new("Part")
	part.Name = "Creature"
	part.Size = Config.Size
	part.Position = position
	part.Color = Config.Color
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = true
	part.CastShadow = false
	part:SetAttribute("Health", Config.MaxHealth)

	local creature = {
		part = part,
		health = Config.MaxHealth,
		index = #self.live + 1,
		position = position,
		destination = randomPosition(self),
		idleRemaining = 0,
	}
	self.live[creature.index] = creature
	self.byPart[part] = creature
	part.Parent = self.folder
end

function CreatureService.damage(self: Service, part: BasePart, amount: number)
	local creature = self.byPart[part]
	if not creature then
		return
	end

	creature.health -= amount
	if creature.health > 0 then
		part:SetAttribute("Health", creature.health)
		return
	end

	local lastIndex = #self.live
	local last = self.live[lastIndex]
	self.live[creature.index] = last
	last.index = creature.index
	self.live[lastIndex] = nil
	self.byPart[part] = nil
	part:Destroy()
end

function CreatureService.update(self: Service, dt: number)
	local openSlots = Config.MaxPopulation - #self.live
	if openSlots > 0 then
		self.spawnElapsed += dt
		local spawnCount = math.min(openSlots, math.floor(self.spawnElapsed / Config.SpawnInterval))
		self.spawnElapsed -= spawnCount * Config.SpawnInterval
		for _ = 1, spawnCount do
			spawnCreature(self)
		end
		if spawnCount == openSlots then
			self.spawnElapsed = 0
		end
	end

	self.movementElapsed += dt
	if self.movementElapsed < Config.SimulationStep or #self.live == 0 then
		return
	end

	local elapsed = math.min(self.movementElapsed, Config.MaxSimulationDelta)
	self.movementElapsed = 0
	local travel = Config.MoveSpeed * elapsed
	table.clear(self.moveParts)
	table.clear(self.moveFrames)
	for _, creature in self.live do
		if creature.idleRemaining > 0 then
			creature.idleRemaining -= elapsed
			continue
		end

		local offset = creature.destination - creature.position
		local distance = offset.Magnitude
		if distance <= travel then
			creature.position = creature.destination
			creature.destination = randomPosition(self)
			creature.idleRemaining = self.random:NextNumber(Config.IdleTimeMin, Config.IdleTimeMax)
		elseif travel > 0 then
			creature.position += offset * (travel / distance)
		else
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
