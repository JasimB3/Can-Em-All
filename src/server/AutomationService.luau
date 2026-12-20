--!strict

local Plot = require(game:GetService("ReplicatedStorage").FactoryShared.PlotConfig)
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local Arena = require(script.Parent.Config.Arena)
local Config = require(script.Parent.Config.Automation)
local Factory = require(script.Parent.Config.Factory)
local FactoryLine = require(script.Parent.FactoryLine)
local Creatures = require(script.Parent.CreatureService)
local Drops = require(script.Parent.ResourceDrops)
local Stats = require(script.Parent.ProductionStats)
local Upgrades = require(script.Parent.UpgradeService)
local SourcedVisuals = require(script.Parent.SourcedVisuals)
local Variants = require(script.Parent.ResourceVariants)
local Presentation = require(game:GetService("ReplicatedStorage").FactoryShared.PresentationAssets)
local FactoryPaint = require(script.Parent.Config.FactoryEnvironment)

type Flight = { part: Part, ground: Vector3, position: Vector3 }
type Lane = { line: FactoryLine.Service, destination: Vector3, reserved: number }
type Parcel = { part: Part, lane: Lane, position: Vector3, units: number, variants: Variants.Counts }
type Station = {
	model: Folder, plot: Vector3, slot: number, field: Vector3,
	turret: Part, flash: Part, flashUntil: number, nextShot: number,
	vacuum: Part?, hopper: Part?, stock: number, nextClaim: number, flights: { Flight },
	stockVariants: Variants.Counts,
	dispatch: Part?, lanes: { Lane }, parcels: { Parcel }, nextLane: number, nextDispatch: number,
}

local Automation = {}
Automation.__index = Automation

local function part(parent: Instance, name: string, size: Vector3, position: Vector3,
	color: Color3, solid: boolean): Part
	local item = Instance.new("Part")
	item.Name, item.Size, item.Position, item.Color = name, size, position, color
	item.TopSurface, item.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch, item.CastShadow = true, solid, solid, false, false
	item.Parent = parent
	return item
end

function Automation.new(root: Instance, creatures: Creatures.Service, drops: Drops.Service, owner: Player, center: Vector3, slot: number)
	assert(Config.FieldColumns > 0
		and Config.FieldColumns % 1 == 0 and Config.FieldRows > 0 and Config.FieldRows % 1 == 0, "Invalid station layout")
	assert(Config.TurretDamage > 0 and Config.TurretRate > 0 and Config.TurretRange > 0, "Invalid turret tuning")
	assert(Config.VacuumRange > 0 and Config.VacuumRate > 0 and Config.VacuumSpeed > 0 and Config.HopperCapacity >= 1 and Config.HopperCapacity % 1 == 0,
		"Invalid automatic vacuum tuning")
	assert(Config.TransportSpeed > 0 and Config.TransportRate > 0 and Config.TransportBatch > 0
		and Config.TransportBatch % 1 == 0, "Invalid transport tuning")
	assert(Config.ProcessorCapacity > 0 and Config.ProcessorCapacity % 1 == 0 and Config.ProcessorRate > 0
		and Config.BeltSpeed > 0 and Config.StatisticsInterval > 0, "Invalid automatic line tuning")
	local folder = Instance.new("Folder")
	folder.Name = "Automation"
	folder.Parent = root

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { creatures:queryFolder() }
	local sight = RaycastParams.new()
	sight.RespectCanCollide = true
	sight.IgnoreWater = true
	sight.CollisionGroup = Plot.QueryGroup

	local self = setmetatable({
		folder = folder, creatures = creatures, drops = drops, overlap = overlap, sight = sight,
		stations = {} :: { [Player]: Station }, owner = owner, center = center, slot = slot,
		moveParts = {} :: { BasePart }, moveFrames = {} :: { CFrame },
	}, Automation)

	return self
end

export type Service = typeof(Automation.new(nil :: any, nil :: any, nil :: any, nil :: any, Vector3.zero, 0))
local turquoise = Color3.fromRGB(91, 209, 238)

local function createStation(self: Service, player: Player): Station
	local slot = self.slot
	local plot = self.center + Vector3.new(0, 0, Arena.Size.Y / 2 + Config.PlotStart)

	local fieldColumn = slot % Config.FieldColumns
	local fieldRow = math.floor(slot / Config.FieldColumns) % Config.FieldRows
	local field = self.center + Vector3.new(
		((fieldColumn + 0.5) / Config.FieldColumns - 0.5) * Arena.Size.X * Config.FieldCoverage,
		0, ((fieldRow + 0.5) / Config.FieldRows - 0.5) * Arena.Size.Y * Config.FieldCoverage)

	local model = Instance.new("Folder")
	model.Name = "Workshop_" .. player.Name
	model:SetAttribute("OwnerUserId", player.UserId)
	model.Parent = self.folder

	local turret = part(model, "Turret", Vector3.new(1.8, 1.6, 1.8), field + Vector3.new(0, 0.8, 0),
		Color3.fromRGB(227, 159, 91), false)
	turret.Transparency = 1
	local base = part(model, "TurretBase", Vector3.new(1.9, 0.55, 1.9), turret.Position - Vector3.yAxis * 0.53,
		FactoryPaint.Structure, false)
	base.Shape = Enum.PartType.Cylinder
	base.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local head = part(turret, "TurretHead", Vector3.new(1.15, 0.75, 1.0), turret.Position + Vector3.yAxis * 0.16,
		FactoryPaint.UpperWall, false)
	part(head, "Barrel", Vector3.new(0.42, 0.4, 1.45), head.Position - Vector3.zAxis * 0.65, FactoryPaint.Structure, false)
	CollectionService:AddTag(head, "FactoryTurretHead")
	local flash = part(model, "TurretTracer", Vector3.one * 0.1, field, Color3.fromRGB(255, 205, 123), false)
	flash.Material, flash.Transparency = Enum.Material.Neon, 1

	return {
		model = model, plot = plot, slot = slot, field = field, turret = turret, flash = flash, flashUntil = 0, nextShot = 0,
		vacuum = nil, hopper = nil, stock = 0, stockVariants = {}, nextClaim = 0, flights = {},
		dispatch = nil, lanes = {}, parcels = {}, nextLane = 1, nextDispatch = 0,
	}
end

local function addLane(station: Station, player: Player)
	local floor = station.plot + Config.ProcessorOffset + Vector3.new(0, 0, #station.lanes * Config.ProcessorSpacing)
	local destination = floor + Vector3.new(-Factory.MachineSize.X / 2 - 0.1, Config.HopperOffset.Y, 0)
	local line = FactoryLine.newAutomatic(station.model, floor, player)
	table.insert(station.lanes, { line = line, destination = destination, reserved = 0 })

	local dispatch = assert(station.dispatch)
	local start = dispatch.Position
	local offset = destination - start
	if offset.Magnitude > 0 then
		local rail = part(station.model, "TransportRail", Vector3.new(1, 0.2, offset.Magnitude),
			(start + destination) / 2 - Vector3.new(0, 0.45, 0), Color3.fromRGB(64, 101, 126), false)
		rail.CFrame = CFrame.lookAt(rail.Position, rail.Position + offset)
		SourcedVisuals.replace("SourcedTransportRail", rail, Enum.Material.Metal)
	end
end

function Automation.activate(self: Service, player: Player)
	if player ~= self.owner or not Upgrades.hasMachine(player, "turret") then
		return
	end
	local station = self.stations[player]
	if not station then
		station = createStation(self, player)
		self.stations[player] = station
	end
	if Upgrades.hasMachine(player, "vacuum") and not station.vacuum then
		local vacuumPosition = station.field + Vector3.new(Config.FieldSpacing, 0.9, 0)
		station.vacuum = part(station.model, "FieldVacuum", Vector3.new(1.7, 1.8, 1.7), vacuumPosition, turquoise, false)
		if SourcedVisuals.attach("SourcedFieldVacuum", station.vacuum, Vector3.new(1.7, 1, 1.7),
			CFrame.new(0, -0.4, 0), turquoise, Enum.Material.SmoothPlastic) then
			station.vacuum.Transparency = 1
		end
		station.hopper = part(station.model, "Hopper", Vector3.new(2.6, 1.6, 2.6),
			station.plot + Config.HopperOffset, Color3.fromRGB(70, 151, 178), false)
		station.hopper:SetAttribute("StoredResources", station.stock)
		station.hopper.Color = FactoryPaint.Structure
		for _, side in { -1, 1 } do
			part(station.hopper, "HopperBrace", Vector3.new(0.2, 1.65, 2.55),
				station.hopper.Position + Vector3.xAxis * side * 1.25, FactoryPaint.UpperWall, false)
		end
		CollectionService:AddTag(station.hopper, "FactoryStorageHopper")
		part(station.model, "WorkshopPad", Config.PlotSize,
			station.plot - Vector3.new(0, Config.PlotSize.Y / 2, 0), FactoryPaint.FactoryFloor, true)
	end
	if Upgrades.hasMachine(player, "transport") and not station.dispatch then
		local position = station.plot + Config.HopperOffset + Vector3.new(1.4, 0, 0)
		station.dispatch = part(station.model, "Dispatch", Vector3.new(1, 0.45, 1.15), position, turquoise, false)
		SourcedVisuals.replace("SourcedTransportRail", station.dispatch, Enum.Material.Metal)
		part(station.dispatch, "DispatchScanner", Vector3.new(1.0, 0.3, 0.25),
			position + Vector3.new(0, 0.85, -0.5), FactoryPaint.Structure, false)
		for _, side in { -1, 1 } do
			part(station.dispatch, "ScannerStand", Vector3.new(0.15, 0.8, 0.25),
				position + Vector3.new(side * 0.42, 0.48, -0.5), FactoryPaint.Structure, false)
		end
	end
	if station.dispatch and Upgrades.hasMachine(player, "processor") and #station.lanes == 0 then
		addLane(station, player)
	end
	if #station.lanes == 1 and Upgrades.hasMachine(player, "parallel") then
		addLane(station, player)
	end
end

function Automation.snapshot(self: Service): (number, { number }, Variants.Counts, { Variants.Counts })
	local station = self.stations[self.owner]
	if not station then
		return 0, {}, {}, {}
	end
	local work = {}
	local types = {}
	local inTransit: { [Lane]: Variants.Counts } = {}
	for _, parcel in station.parcels do
		local counts = inTransit[parcel.lane] or {}
		Variants.merge(counts, parcel.variants)
		inTransit[parcel.lane] = counts
	end
	for i, lane in station.lanes do
		work[i] = lane.line:work() + lane.reserved
		local counts = lane.line:workVariants()
		local transit = inTransit[lane]
		if transit then Variants.merge(counts, transit) end
		types[i] = counts
	end
	local stockVariants = table.clone(station.stockVariants)
	for _, flight in station.flights do
		Variants.credit(stockVariants, Variants.id(flight.part:GetAttribute("ResourceVariant")), 1)
	end
	return station.stock + #station.flights, work, stockVariants, types
end

function Automation.restore(self: Service, hopper: number, work: { number },
	hopperVariants: Variants.Counts?, workVariants: { Variants.Counts }?)
	local station = self.stations[self.owner]
	if not station then
		assert(hopper == 0 and #work == 0, "Saved automation work requires an unlocked station")
		return
	end
	station.stock = hopper
	station.stockVariants = Variants.legacy(hopper, hopperVariants)
	if station.hopper then
		station.hopper:SetAttribute("StoredResources", hopper)
	else
		assert(hopper == 0, "Saved hopper requires an unlocked vacuum")
	end
	for i, amount in work do
		local lane = assert(station.lanes[i], "Saved queue requires an unlocked processor")
		lane.line:restore(amount, if workVariants then workVariants[i] else nil)
	end
end

local function fireTurret(self: Service, player: Player, station: Station, now: number)
	if station.flashUntil > 0 and now >= station.flashUntil then
		station.flash.Transparency, station.flashUntil = 1, 0
	end
	if now < station.nextShot then
		return
	end
	station.nextShot = now + 1 / Upgrades.stat(player, "TurretRate")

	local origin = station.turret.Position + Vector3.new(0, station.turret.Size.Y / 2, 0)
	local range = Upgrades.stat(player, "TurretRange")
	local closest: BasePart? = nil
	local closestDistance = range
	for _, target in Workspace:GetPartBoundsInRadius(origin, range, self.overlap) do
		local offset = target.Position - origin
		local distance = offset.Magnitude
		if distance <= closestDistance and self.creatures:contains(target)
			and not Workspace:Raycast(origin, offset, self.sight) then
			closest, closestDistance = target, distance
		end
	end
	if closest then
		local finish = closest.Position
		local head = station.turret:FindFirstChild("TurretHead")
		if head then head:SetAttribute("TargetPosition", finish) end
		self.creatures:damage(closest, Upgrades.stat(player, "TurretDamage"), origin, player)
		local sound = Presentation.sound(station.turret, "Turret", 0.2)
		if sound then sound:Play() end
		if closestDistance > 0.05 then
			station.flash.CFrame = CFrame.lookAt((origin + finish) / 2, finish)
			station.flash.Size = Vector3.new(0.12, 0.12, closestDistance)
			station.flash.Transparency, station.flashUntil = 0.24, now + Config.FlashLifetime
		end
	end
end

local function addMove(self: Service, item: BasePart, position: Vector3)
	table.insert(self.moveParts, item)
	table.insert(self.moveFrames, CFrame.new(position))
end

local function updateVacuum(self: Service, player: Player, station: Station, dt: number, now: number)
	local vacuum = station.vacuum
	if not vacuum then
		return
	end
	local intake = vacuum.Position + Vector3.new(0, vacuum.Size.Y / 2, 0)
	if now >= station.nextClaim and station.stock + #station.flights < Upgrades.stat(player, "HopperCapacity") then
		station.nextClaim = now + 1 / Upgrades.stat(player, "AutoVacuumRate")
		local item, ground = self.drops:claim(intake, Upgrades.stat(player, "AutoVacuumRange"), self.sight)
		if item and ground then
			table.insert(station.flights, { part = item, ground = ground, position = ground })
		end
	end
	if #station.flights == 0 then
		return
	end

	local travel = Upgrades.stat(player, "AutoVacuumSpeed") * dt
	for i = #station.flights, 1, -1 do
		local flight = station.flights[i]
		local offset = intake - flight.position
		local distance = offset.Magnitude
		if distance <= travel then
			station.stock += 1
			Variants.credit(station.stockVariants, Variants.id(flight.part:GetAttribute("ResourceVariant")), 1)
			Stats.record(player, "CollectionRate", 1)
			Presentation.burst(vacuum, "CollectionSprite", turquoise)
			local hopper = assert(station.hopper)
			hopper:SetAttribute("StoredResources", station.stock)
			flight.part:Destroy()
			table.remove(station.flights, i)
		else
			flight.position += offset * (travel / distance)
			addMove(self, flight.part, flight.position)
		end
	end
end

local function dispatchParcel(player: Player, station: Station, now: number)
	local dispatch = station.dispatch
	local count = #station.lanes
	if not dispatch or count == 0 or station.stock <= 0 or now < station.nextDispatch then
		return
	end
	station.nextDispatch = now + 1 / Upgrades.stat(player, "TransportRate")
	for i = 0, count - 1 do
		local index = (station.nextLane + i - 1) % count + 1
		local lane = station.lanes[index]
		local units = math.min(station.stock, Config.TransportBatch, lane.line:space() - lane.reserved)
		if units > 0 then
			station.stock -= units
			local counts = Variants.take(station.stockVariants, units)
			lane.reserved += units
			local hopper = assert(station.hopper)
			hopper:SetAttribute("StoredResources", station.stock)
			local start = dispatch.Position
			local crate = part(station.model, "ResourceParcel", Vector3.new(0.76, 0.6, 0.76), start, turquoise, false)
			crate.Material = Enum.Material.Neon
			if SourcedVisuals.attach("SourcedParcel", crate, crate.Size, CFrame.identity,
				Color3.fromRGB(70, 151, 178), Enum.Material.SmoothPlastic) then
				crate.Transparency = 1
			end
			crate:SetAttribute("Units", units)
			table.insert(station.parcels, { part = crate, lane = lane, position = start, units = units, variants = counts })
			station.nextLane = index % count + 1
			return
		end
	end
end

local function updateTransport(self: Service, player: Player, station: Station, dt: number)
	if #station.parcels == 0 then
		return
	end
	local travel = Upgrades.stat(player, "TransportSpeed") * dt
	for i = #station.parcels, 1, -1 do
		local parcel = station.parcels[i]
		local offset = parcel.lane.destination - parcel.position
		local distance = offset.Magnitude
		if distance <= travel then
			parcel.lane.reserved -= parcel.units
			parcel.lane.line:enqueue(player, parcel.units, parcel.variants)
			parcel.part:Destroy()
			table.remove(station.parcels, i)
		else
			parcel.position += offset * (travel / distance)
			addMove(self, parcel.part, parcel.position)
		end
	end
end

function Automation.update(self: Service, dt: number)
	table.clear(self.moveParts)
	table.clear(self.moveFrames)
	if next(self.stations) == nil then
		return
	end
	local now = os.clock()
	for player, station in self.stations do
		fireTurret(self, player, station, now)
		updateVacuum(self, player, station, dt, now)
		if station.hopper then
			local capacity = Upgrades.stat(player, "HopperCapacity")
			if station.hopper:GetAttribute("Capacity") ~= capacity then station.hopper:SetAttribute("Capacity", capacity) end
		end
		for _, lane in station.lanes do
			lane.line:update(dt)
		end
		updateTransport(self, player, station, dt)
		dispatchParcel(player, station, now)
	end
	if #self.moveParts > 0 then
		Workspace:BulkMoveTo(self.moveParts, self.moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Automation
